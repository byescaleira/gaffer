import CoreGraphics
import Foundation
import GafferDomain
import SwiftUI

public enum TakeInterruption: Equatable, Sendable {
    case ssdRemoved
    case tooHot
    case diskFull
}

public struct TakeResult: Equatable, Sendable {
    public let name: TakeName
    public let movieURL: URL
    public let durationSeconds: Double
    public let bytes: Int64
    public let destination: RecordingDestination
    public let audio: Bool
    public let interruption: TakeInterruption?

    public init(
        name: TakeName, movieURL: URL, durationSeconds: Double, bytes: Int64,
        destination: RecordingDestination, audio: Bool, interruption: TakeInterruption? = nil
    ) {
        self.name = name
        self.movieURL = movieURL
        self.durationSeconds = durationSeconds
        self.bytes = bytes
        self.destination = destination
        self.audio = audio
        self.interruption = interruption
    }
}

public enum CameraEvent: Equatable, Sendable {
    case ssdConnected(identity: String)
    case ssdRemoved
    case thermal(ThermalLevel)
    case pressureCritical
    case audioSignal(Bool)
    case recordingFinished(TakeResult)
    case primaryAction
    case lensSelected(Lens)
}

public struct CameraPermissions: Equatable, Sendable {
    public var camera: CameraAuthorization
    public var microphone: Bool
    public var externalStorage: Bool

    public init(camera: CameraAuthorization, microphone: Bool, externalStorage: Bool) {
        self.camera = camera
        self.microphone = microphone
        self.externalStorage = externalStorage
    }
}

public struct CameraCapabilities: Equatable, Sendable {
    public var supportsAppleLog2: Bool
    public var lenses: [Lens]
    public var slowMotionNeedsSSD: Bool
    public var hasCameraControl: Bool

    public init(
        supportsAppleLog2: Bool, lenses: [Lens], slowMotionNeedsSSD: Bool, hasCameraControl: Bool
    ) {
        self.supportsAppleLog2 = supportsAppleLog2
        self.lenses = lenses
        self.slowMotionNeedsSSD = slowMotionNeedsSSD
        self.hasCameraControl = hasCameraControl
    }
}

public enum CameraError: Error, Equatable, Sendable {
    case notAuthorized
    case noAppleLog2
    case formatUnavailable
    case recordingFailed
    case noSpace
}

@MainActor
public protocol CameraEngine: AnyObject {
    func authorization() async -> CameraPermissions
    func requestCameraAccess() async -> CameraAuthorization
    func requestMicrophoneAccess() async -> Bool
    func prepare(profile: RecordingProfile, mains: MainsFrequency, lens: Lens) async throws
        -> CameraCapabilities
    func readings() -> AsyncStream<MeterReading>
    func events() -> AsyncStream<CameraEvent>
    func setExposurePoint(_ point: CGPoint) async
    func setExposureBias(_ bias: Float) async
    func select(lens: Lens) async throws
    func storage(destination: RecordingDestination) async -> StorageStatus?
    func ssdIdentity() -> String?
    func externalRootURL() -> URL?
    func startRecording(name: TakeName, destination: RecordingDestination) async throws
        -> LockedSettings
    func stopRecording() async throws -> TakeResult
    func writeSidecar(_ sidecar: TakeSidecar, beside movieURL: URL) async throws
    func stop() async
    func preview() -> AnyView
}
