import Foundation
import GafferDomain

#if os(iOS) && !targetEnvironment(simulator)
    @preconcurrency import AVFoundation
#else
    import AVFoundation
#endif

extension CameraAuthorization {
    init(_ status: AVAuthorizationStatus) {
        switch status {
        case .authorized: self = .authorized
        case .notDetermined: self = .notDetermined
        default: self = .denied
        }
    }
}

#if os(iOS) && !targetEnvironment(simulator)
    import SwiftUI

    @MainActor
    public final class AVCameraEngine: NSObject, CameraEngine {
        let session = AVCaptureSession()
        let movieOutput = AVCaptureMovieFileOutput()
        let frameOutput = AVCaptureVideoDataOutput()
        let sessionQueue = DispatchQueue(label: "gaffer.capture.session")
        let frameQueue = DispatchQueue(label: "gaffer.capture.frames", qos: .utility)
        let sampler = LumaSampler()
        let previewView = CameraPreviewUIView()
        var device: AVCaptureDevice?
        var profile = RecordingProfile(frameRate: .fps25)
        var mains = MainsFrequency.hz50
        var lens = Lens.mm24
        var exposureBias: Float = 0
        var smoothedISO: Float?
        var microphoneAllowed = false
        var hasAudio = false
        var isConfiguring = false
        var isStarting = false
        var take: ActiveTake?
        var startContinuation: CheckedContinuation<Void, any Error>?
        var stopContinuation: CheckedContinuation<TakeResult, any Error>?
        var sidecarTargets: [URL: TakeTarget] = [:]
        var lensPicker: AVCaptureIndexPicker?
        var meterTask: Task<Void, Never>?
        var observers: [any NSObjectProtocol] = []
        var storageObservation: NSKeyValueObservation?
        var pressureObservation: NSKeyValueObservation?
        var knownSSD: String?
        var rootScope: URL?
        var thermal: ThermalLevel?
        var audioSignal: Bool?
        var audioHeardAt: TimeInterval?
        private var readingContinuations: [UUID: AsyncStream<MeterReading>.Continuation] = [:]
        private var eventContinuations: [UUID: AsyncStream<CameraEvent>.Continuation] = [:]

        override public init() {
            super.init()
            previewView.previewLayer.session = session
            previewView.onPrimaryAction = { [weak self] in self?.yield(.primaryAction) }
        }

        var parts: CaptureParts {
            CaptureParts(session: session, movieOutput: movieOutput, frameOutput: frameOutput)
        }

        public func authorization() async -> CameraPermissions {
            CameraPermissions(
                camera: CameraAuthorization(AVCaptureDevice.authorizationStatus(for: .video)),
                microphone: AVCaptureDevice.authorizationStatus(for: .audio) == .authorized,
                externalStorage: ssdAllowed)
        }

        public func requestCameraAccess() async -> CameraAuthorization {
            await AVCaptureDevice.requestAccess(for: .video) ? .authorized : .denied
        }

        public func requestMicrophoneAccess() async -> Bool {
            let allowed = await AVCaptureDevice.requestAccess(for: .audio)
            guard allowed != microphoneAllowed else { return allowed }
            microphoneAllowed = allowed
            guard device != nil, take == nil, !isConfiguring else { return allowed }
            let parts = parts
            let codec = profile.codec
            hasAudio =
                (try? await onSessionQueue {
                    parts.session.beginConfiguration()
                    let audio = Self.attachMicrophone(allowed, to: parts.session)
                    parts.session.commitConfiguration()
                    try Self.applyOutputSettings(parts.movieOutput, codec: codec)
                    return audio
                }) ?? false
            return allowed
        }

        public func prepare(profile: RecordingProfile, mains: MainsFrequency, lens: Lens)
            async throws -> CameraCapabilities
        {
            guard take == nil, !isStarting else { throw CameraError.recordingFailed }
            self.profile = profile
            self.mains = mains
            microphoneAllowed = AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
            configureFrameOutput()
            try await configureSession(lens: lens)
            self.lens = lens
            configureControls()
            syncPicker()
            observeSystem()
            let session = parts.session
            let framesPerSecond = profile.framesPerSecond
            let lenses = try await onSessionQueue {
                if !session.isRunning { session.startRunning() }
                return Self.lenses(framesPerSecond: framesPerSecond)
            }
            await applyBias()
            startMeter()
            if connectedSSD != nil { _ = await requestExternalStorageAccess() }
            return CameraCapabilities(
                supportsAppleLog2: true, lenses: lenses,
                slowMotionNeedsSSD: CaptureFormatRules.needsSSD(
                    framesPerSecond: profile.frameRate.slowMotionFramesPerSecond),
                hasCameraControl: session.supportsControls)
        }

        func configureSession(lens: Lens) async throws {
            isConfiguring = true
            defer { isConfiguring = false }
            let parts = parts
            let request = CaptureRequest(
                lens: lens, profile: profile, microphone: microphoneAllowed)
            let setup = try await onSessionQueue { try Self.configure(parts, request: request) }
            device = setup.device
            hasAudio = setup.audio
            smoothedISO = nil
            observePressure(of: setup.device)
            previewView.follow(setup.device)
        }

        func onSessionQueue<Value: Sendable>(_ work: @escaping @Sendable () throws -> Value)
            async throws -> Value
        {
            try await withCheckedThrowingContinuation { continuation in
                sessionQueue.async {
                    continuation.resume(with: Result { try work() })
                }
            }
        }

        public func readings() -> AsyncStream<MeterReading> {
            let (stream, continuation) = AsyncStream.makeStream(
                of: MeterReading.self, bufferingPolicy: .bufferingNewest(1))
            let id = UUID()
            readingContinuations[id] = continuation
            continuation.onTermination = { [weak self] _ in
                Task { @MainActor in self?.readingContinuations[id] = nil }
            }
            return stream
        }

        public func events() -> AsyncStream<CameraEvent> {
            let (stream, continuation) = AsyncStream.makeStream(of: CameraEvent.self)
            let id = UUID()
            eventContinuations[id] = continuation
            continuation.onTermination = { [weak self] _ in
                Task { @MainActor in self?.eventContinuations[id] = nil }
            }
            return stream
        }

        func yield(_ reading: MeterReading) {
            for continuation in readingContinuations.values { continuation.yield(reading) }
        }

        func yield(_ event: CameraEvent) {
            for continuation in eventContinuations.values { continuation.yield(event) }
        }

        public func setExposurePoint(_ point: CGPoint) async {
            guard take == nil, let device, device.isExposurePointOfInterestSupported,
                (try? device.lockForConfiguration()) != nil
            else { return }
            device.exposurePointOfInterest = previewView.previewLayer
                .captureDevicePointConverted(fromLayerPoint: point)
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            device.unlockForConfiguration()
            smoothedISO = nil
        }

        public func setExposureBias(_ bias: Float) async {
            exposureBias = bias
            guard take == nil else { return }
            await applyBias()
        }

        func applyBias() async {
            guard let device, (try? device.lockForConfiguration()) != nil else { return }
            let bias = min(
                max(exposureBias, device.minExposureTargetBias), device.maxExposureTargetBias)
            device.setExposureTargetBias(bias, completionHandler: nil)
            device.unlockForConfiguration()
            smoothedISO = nil
        }

        public func stop() async {
            stopMeter()
            stopObserving()
            let session = parts.session
            _ = try? await onSessionQueue {
                if session.isRunning { session.stopRunning() }
            }
        }

        public func preview() -> AnyView {
            AnyView(CameraPreviewView(view: previewView))
        }
    }
#endif
