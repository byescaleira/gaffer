import Foundation
import GafferDomain

extension ThermalLevel {
    init(_ state: ProcessInfo.ThermalState) {
        switch state {
        case .nominal: self = .nominal
        case .fair: self = .fair
        case .serious: self = .serious
        case .critical: self = .critical
        @unknown default: self = .critical
        }
    }
}

enum MeterRules {
    static let interval: Duration = .milliseconds(100)
    static let storageTicks = 10
    static let histogramInterval: TimeInterval = 0.1
    static let histogramStride = 16
    static let audioSignalDecibels: Float = -60

    static let audioSilenceHold: TimeInterval = 3

    static func hasSignal(decibels: [Float]) -> Bool {
        decibels.contains { $0 > audioSignalDecibels }
    }

    static func heldSignal(lastHeard: TimeInterval?, now: TimeInterval) -> Bool {
        guard let lastHeard else { return false }
        return now - lastHeard < audioSilenceHold
    }

    static func shutterDenominator(seconds: Double) -> Int {
        guard seconds.isFinite, seconds > 0 else { return 1 }
        return max(1, Int((1 / seconds).rounded()))
    }
}

#if os(iOS) && !targetEnvironment(simulator)
    @preconcurrency import AVFoundation
    import Synchronization

    final class LumaSampler: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate,
        @unchecked Sendable
    {
        private struct State {
            var paused = false
            var lastSample: TimeInterval = 0
            var bins: [Float] = []
        }

        private let state = Mutex(State())

        var bins: [Float] { state.withLock { $0.bins } }

        func setPaused(_ paused: Bool) {
            state.withLock { $0.paused = paused }
        }

        func captureOutput(
            _ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer,
            from connection: AVCaptureConnection
        ) {
            let now = ProcessInfo.processInfo.systemUptime
            let due = state.withLock { current in
                guard !current.paused,
                    now - current.lastSample >= MeterRules.histogramInterval
                else { return false }
                current.lastSample = now
                return true
            }
            guard due, let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
            let luma = Self.luma(of: buffer)
            guard !luma.isEmpty else { return }
            let bins = Histogram.bins(luma: luma)
            state.withLock { $0.bins = bins }
        }

        static func luma(of buffer: CVPixelBuffer) -> [UInt8] {
            guard CVPixelBufferIsPlanar(buffer) else { return [] }
            let wide = Self.isTenBit(CVPixelBufferGetPixelFormatType(buffer))
            CVPixelBufferLockBaseAddress(buffer, .readOnly)
            defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
            guard let base = CVPixelBufferGetBaseAddressOfPlane(buffer, 0) else { return [] }
            let width = CVPixelBufferGetWidthOfPlane(buffer, 0)
            let height = CVPixelBufferGetHeightOfPlane(buffer, 0)
            let rowBytes = CVPixelBufferGetBytesPerRowOfPlane(buffer, 0)
            let step = MeterRules.histogramStride
            var luma: [UInt8] = []
            luma.reserveCapacity((width / step + 1) * (height / step + 1))
            for row in stride(from: 0, to: height, by: step) {
                let line = base.advanced(by: row * rowBytes)
                for column in stride(from: 0, to: width, by: step) {
                    if wide {
                        let value = line.load(fromByteOffset: column * 2, as: UInt16.self)
                        luma.append(UInt8(truncatingIfNeeded: value >> 8))
                    } else {
                        luma.append(line.load(fromByteOffset: column, as: UInt8.self))
                    }
                }
            }
            return luma
        }

        static func isTenBit(_ format: OSType) -> Bool {
            [
                kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange,
                kCVPixelFormatType_420YpCbCr10BiPlanarFullRange,
                kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange,
                kCVPixelFormatType_422YpCbCr10BiPlanarFullRange,
            ].contains(format)
        }
    }

    extension AVCameraEngine {
        func configureFrameOutput() {
            let preferred = kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
            if frameOutput.availableVideoPixelFormatTypes.contains(preferred) {
                frameOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: preferred]
            }
            frameOutput.alwaysDiscardsLateVideoFrames = true
            frameOutput.setSampleBufferDelegate(sampler, queue: frameQueue)
        }

        func startMeter() {
            guard meterTask == nil else { return }
            meterTask = Task { [weak self] in
                var tick = 0
                while !Task.isCancelled {
                    guard let engine = self else { return }
                    engine.meterTick()
                    tick += 1
                    if tick.isMultiple(of: MeterRules.storageTicks) {
                        await engine.storageChanged()
                    }
                    try? await Task.sleep(for: MeterRules.interval)
                }
            }
        }

        func stopMeter() {
            meterTask?.cancel()
            meterTask = nil
        }

        func meterTick() {
            guard let device else { return }
            let kelvin = whiteBalance(of: device).kelvin
            let reading: MeterReading
            if let take {
                reading = MeterReading(
                    shutterDenominator: take.locked.shutterDenominator, iso: device.iso,
                    kelvin: take.locked.kelvin, targetOffset: device.exposureTargetOffset,
                    histogram: sampler.bins)
            } else {
                let decision = exposureDecision(for: device)
                reading = MeterReading(
                    shutterDenominator: decision.shutterDenominator, iso: decision.iso,
                    kelvin: kelvin, targetOffset: device.exposureTargetOffset,
                    histogram: sampler.bins)
            }
            yield(reading)
            checkAudio()
        }

        func exposureDecision(for device: AVCaptureDevice) -> ExposureDecision {
            let base = ShutterRule.denominator(
                mains: mains, frameRate: profile.frameRate, slowMotion: profile.slowMotion)
            let current = MeterRules.shutterDenominator(seconds: device.exposureDuration.seconds)
            let reading = ExposureDecision.requiredISO(
                currentISO: device.iso, targetOffset: device.exposureTargetOffset,
                shutterRatio: Float(base) / Float(current))
            let required = ExposureDecision.smoothed(previous: smoothedISO, reading: reading)
            smoothedISO = required
            let format = device.activeFormat
            let fastest = MeterRules.shutterDenominator(seconds: format.minExposureDuration.seconds)
            return ExposureDecision.decide(
                requiredISO: required, minimumISO: format.minISO, maximumISO: format.maxISO,
                baseShutterDenominator: base,
                fastestShutterDenominator: min(fastest, ExposureDecision.fastestShutterDenominator))
        }

        func whiteBalance(of device: AVCaptureDevice)
            -> (gains: AVCaptureDevice.WhiteBalanceGains, kelvin: Int, tint: Float)
        {
            let gains = device.deviceWhiteBalanceGains
            let limit = device.maxWhiteBalanceGain
            let clamped = AVCaptureDevice.WhiteBalanceGains(
                redGain: min(max(gains.redGain, 1), limit),
                greenGain: min(max(gains.greenGain, 1), limit),
                blueGain: min(max(gains.blueGain, 1), limit))
            let values = device.temperatureAndTintValues(for: clamped)
            return (clamped, Int(values.temperature.rounded()), values.tint)
        }

        func checkAudio() {
            guard let connection = movieOutput.connection(with: .audio) else { return }
            let now = ProcessInfo.processInfo.systemUptime
            if MeterRules.hasSignal(decibels: connection.audioChannels.map(\.averagePowerLevel)) {
                audioHeardAt = now
            }
            let signal = MeterRules.heldSignal(lastHeard: audioHeardAt, now: now)
            guard signal != audioSignal else { return }
            audioSignal = signal
            yield(.audioSignal(signal))
        }

        func observeSystem() {
            guard observers.isEmpty else { return }
            let center = NotificationCenter.default
            observers.append(
                center.addObserver(
                    forName: ProcessInfo.thermalStateDidChangeNotification, object: nil,
                    queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated { self?.thermalChanged() }
                })
            observers.append(
                center.addObserver(
                    forName: AVCaptureSession.runtimeErrorNotification, object: session,
                    queue: .main
                ) { [weak self] _ in
                    MainActor.assumeIsolated { self?.interrupt(nil) }
                })
            if let discovery = AVExternalStorageDeviceDiscoverySession.shared {
                storageObservation = discovery.observe(\.externalStorageDevices) {
                    [weak self] _, _ in
                    Task { @MainActor in await self?.storageChanged() }
                }
            }
            knownSSD = ssdIdentity()
            thermalChanged()
        }

        func stopObserving() {
            for observer in observers { NotificationCenter.default.removeObserver(observer) }
            observers = []
            storageObservation = nil
            pressureObservation = nil
        }

        func observePressure(of device: AVCaptureDevice) {
            pressureObservation = device.observe(\.systemPressureState) { [weak self] device, _ in
                let critical =
                    device.systemPressureState.level == .critical
                    || device.systemPressureState.level == .shutdown
                Task { @MainActor in self?.pressureChanged(critical: critical) }
            }
        }

        func thermalChanged() {
            let level = ThermalLevel(ProcessInfo.processInfo.thermalState)
            guard level != thermal else { return }
            thermal = level
            yield(.thermal(level))
            if level == .critical { interrupt(.tooHot) }
        }

        func pressureChanged(critical: Bool) {
            guard critical else { return }
            yield(.pressureCritical)
            interrupt(.tooHot)
        }

        func storageChanged() async {
            let identity = ssdIdentity()
            guard identity != knownSSD else { return }
            knownSSD = identity
            guard let identity else {
                yield(.ssdRemoved)
                if take?.destination == .externalSSD { interrupt(.ssdRemoved) }
                return
            }
            _ = await requestExternalStorageAccess()
            yield(.ssdConnected(identity: identity))
        }
    }
#endif
