import CoreGraphics
import Foundation
import GafferDomain
import SwiftUI

@MainActor
public final class FakeCameraEngine: CameraEngine {
    public var permissions: CameraPermissions
    public var capabilities: CameraCapabilities
    public var ssdFreeBytes: Int64?
    public var iPhoneFreeBytes: Int64
    public var reading: MeterReading
    public var locked: LockedSettings
    public var failure: CameraError?
    public private(set) var exposurePoint: CGPoint?
    public private(set) var exposureBias: Float = 0
    public private(set) var lens: Lens = .mm24
    public private(set) var recording: (name: TakeName, destination: RecordingDestination)?
    public private(set) var sidecars: [URL: TakeSidecar] = [:]
    public private(set) var isStopped = false
    private var readingContinuations: [AsyncStream<MeterReading>.Continuation] = []
    private var eventContinuations: [AsyncStream<CameraEvent>.Continuation] = []

    public static let sampleReading = MeterReading(
        shutterDenominator: 50, iso: 800, kelvin: 3200, targetOffset: 0,
        histogram: (0..<Histogram.binCount).map { index in
            let position = Float(index) / Float(Histogram.binCount - 1)
            return 0.15 + 0.85 * exp(-pow(position - 0.38, 2) / 0.03)
        })

    public init(
        permissions: CameraPermissions = CameraPermissions(
            camera: .authorized, microphone: true, externalStorage: true),
        capabilities: CameraCapabilities = CameraCapabilities(
            supportsAppleLog2: true, lenses: Lens.allCases, slowMotionNeedsSSD: true,
            hasCameraControl: true),
        ssdFreeBytes: Int64? = 412_000_000_000, iPhoneFreeBytes: Int64 = 170_000_000_000,
        reading: MeterReading = FakeCameraEngine.sampleReading,
        locked: LockedSettings = LockedSettings(
            iso: 800, shutterDenominator: 50, kelvin: 3200, tint: 0, exposureBias: 0, lens: .mm24)
    ) {
        self.permissions = permissions
        self.capabilities = capabilities
        self.ssdFreeBytes = ssdFreeBytes
        self.iPhoneFreeBytes = iPhoneFreeBytes
        self.reading = reading
        self.locked = locked
    }

    public func authorization() async -> CameraPermissions { permissions }

    public func requestCameraAccess() async -> CameraAuthorization { permissions.camera }

    public func requestMicrophoneAccess() async -> Bool { permissions.microphone }

    public func prepare(profile: RecordingProfile, mains: MainsFrequency, lens: Lens) async throws
        -> CameraCapabilities
    {
        if let failure { throw failure }
        guard capabilities.supportsAppleLog2 else { throw CameraError.noAppleLog2 }
        self.lens = lens
        isStopped = false
        return capabilities
    }

    public var playsSample = false

    public func readings() -> AsyncStream<MeterReading> {
        let (stream, continuation) = AsyncStream<MeterReading>.makeStream()
        readingContinuations.append(continuation)
        if playsSample { continuation.yield(reading) }
        return stream
    }

    public func events() -> AsyncStream<CameraEvent> {
        let (stream, continuation) = AsyncStream<CameraEvent>.makeStream()
        eventContinuations.append(continuation)
        return stream
    }

    public func send(reading: MeterReading) {
        self.reading = reading
        for continuation in readingContinuations { continuation.yield(reading) }
    }

    public func send(_ event: CameraEvent) {
        for continuation in eventContinuations { continuation.yield(event) }
    }

    public func setExposurePoint(_ point: CGPoint) async { exposurePoint = point }

    public func setExposureBias(_ bias: Float) async { exposureBias = bias }

    public func select(lens: Lens) async throws {
        guard recording == nil else { throw CameraError.recordingFailed }
        self.lens = lens
    }

    public func storage(destination: RecordingDestination) async -> StorageStatus? {
        switch destination {
        case .externalSSD:
            ssdFreeBytes.map { StorageStatus(destination: .externalSSD, freeBytes: $0) }
        case .iPhone: StorageStatus(destination: .iPhone, freeBytes: iPhoneFreeBytes)
        }
    }

    public func ssdIdentity() -> String? { ssdFreeBytes == nil ? nil : "fake-ssd" }

    public func externalRootURL() -> URL? {
        guard ssdFreeBytes != nil else { return nil }
        let root = FileManager.default.temporaryDirectory.appending(
            path: "GafferSSD", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return root
    }

    public func startRecording(name: TakeName, destination: RecordingDestination) async throws
        -> LockedSettings
    {
        if let failure { throw failure }
        guard recording == nil else { throw CameraError.recordingFailed }
        recording = (name, destination)
        return LockedSettings(
            iso: locked.iso, shutterDenominator: locked.shutterDenominator, kelvin: locked.kelvin,
            tint: locked.tint, exposureBias: exposureBias, lens: lens)
    }

    public func stopRecording() async throws -> TakeResult {
        guard let recording else { throw CameraError.recordingFailed }
        self.recording = nil
        return result(for: recording.name, destination: recording.destination, interruption: nil)
    }

    public func interrupt(_ interruption: TakeInterruption) {
        guard let recording else { return }
        self.recording = nil
        send(
            .recordingFinished(
                result(
                    for: recording.name, destination: recording.destination,
                    interruption: interruption)))
    }

    public func writeSidecar(_ sidecar: TakeSidecar, beside movieURL: URL) async throws {
        if let failure { throw failure }
        sidecars[movieURL] = sidecar
    }

    public func stop() async { isStopped = true }

    public func preview() -> AnyView { AnyView(SampleScene()) }

    private func result(
        for name: TakeName, destination: RecordingDestination, interruption: TakeInterruption?
    ) -> TakeResult {
        TakeResult(
            name: name,
            movieURL: URL(fileURLWithPath: "/Volumes/SSD/\(name.reelName)/\(name.fileStem).mov"),
            durationSeconds: 72, bytes: 4_100_000_000, destination: destination,
            audio: permissions.microphone, interruption: interruption)
    }
}

struct SampleScene: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.29, green: 0.18, blue: 0.10),
                    Color(red: 0.10, green: 0.06, blue: 0.03),
                ],
                startPoint: .top, endPoint: .bottom)
            RadialGradient(
                colors: [Color(red: 1, green: 0.84, blue: 0.59), .clear],
                center: UnitPoint(x: 0.76, y: 0.3),
                startRadius: 2, endRadius: 220)
        }
        .accessibilityHidden(true)
    }
}
