import Foundation
import GafferDomain

public enum CameraPhase: Equatable, Sendable {
    case reading
    case ready
    case adjusting
    case recording
    case unavailable(CameraUnavailableReason)

    public var isUnavailable: Bool {
        if case .unavailable = self { return true }
        return false
    }
}

public enum CameraUnavailableReason: Equatable, Sendable {
    case cameraDenied
    case needsAppleLog2
}

public enum PermissionGuide: String, Identifiable, Sendable {
    case camera
    case location
    case microphone

    public var id: String { rawValue }
}

public struct LastTake: Equatable, Sendable {
    public let name: TakeName
    public let movieURL: URL

    public init(name: TakeName, movieURL: URL) {
        self.name = name
        self.movieURL = movieURL
    }
}

struct ActiveTake: Equatable {
    let name: TakeName
    let startedAt: Date
    let locked: LockedSettings
    let profile: RecordingProfile
    let mains: MainsResolution
    let destination: RecordingDestination
}

extension PermissionGuide {
    public var title: String {
        switch self {
        case .camera: String(appLocalized: "Gaffer needs the camera")
        case .location: String(appLocalized: "Where you are")
        case .microphone: String(appLocalized: "Gaffer records sound")
        }
    }

    public var message: String {
        switch self {
        case .camera:
            String(
                appLocalized:
                    "It reads the light in the scene and records in Apple Log 2. Nothing leaves your iPhone."
            )
        case .location:
            String(
                appLocalized:
                    "Only to know the mains frequency (50 or 60 Hz) and pick a shutter without flicker. Your location never goes into the takes."
            )
        case .microphone:
            String(
                appLocalized:
                    "The microphone records the sound of each take with the image. Nothing leaves your iPhone."
            )
        }
    }

    public var symbol: String {
        switch self {
        case .camera: "camera.aperture"
        case .location: "location"
        case .microphone: "mic"
        }
    }
}
