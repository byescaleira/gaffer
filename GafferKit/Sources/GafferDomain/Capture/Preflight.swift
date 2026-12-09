import Foundation

public enum CameraAuthorization: Sendable {
    case notDetermined
    case authorized
    case denied
}

public enum ThermalLevel: Int, Comparable, Sendable {
    case nominal
    case fair
    case serious
    case critical

    public static func < (lhs: ThermalLevel, rhs: ThermalLevel) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

public struct PreflightInput: Equatable, Sendable {
    public var camera: CameraAuthorization
    public var microphoneAllowed: Bool
    public var externalStorageAllowed: Bool
    public var ssdConnected: Bool
    public var recordOnIPhoneAccepted: Bool
    public var storage: StorageStatus?
    public var profile: RecordingProfile
    public var thermal: ThermalLevel
    public var audioSignal: Bool

    public init(
        camera: CameraAuthorization, microphoneAllowed: Bool, externalStorageAllowed: Bool,
        ssdConnected: Bool, recordOnIPhoneAccepted: Bool, storage: StorageStatus?,
        profile: RecordingProfile, thermal: ThermalLevel, audioSignal: Bool
    ) {
        self.camera = camera
        self.microphoneAllowed = microphoneAllowed
        self.externalStorageAllowed = externalStorageAllowed
        self.ssdConnected = ssdConnected
        self.recordOnIPhoneAccepted = recordOnIPhoneAccepted
        self.storage = storage
        self.profile = profile
        self.thermal = thermal
        self.audioSignal = audioSignal
    }
}

public enum PreflightNotice: Equatable, Sendable {
    case cameraDenied
    case externalStorageDenied
    case noSSD(minutesOnIPhone: Int)
    case noSpace
    case lowSpace(minutes: Int)
    case hot
    case noAudio
    case ssdRemovedMidTake(seconds: Int)
    case tooHotStopped

    public var priority: Int {
        switch self {
        case .ssdRemovedMidTake, .tooHotStopped: 0
        case .cameraDenied: 1
        case .externalStorageDenied: 2
        case .noSSD: 3
        case .noSpace: 4
        case .lowSpace: 5
        case .hot: 6
        case .noAudio: 7
        }
    }

    public var blocksRecording: Bool {
        switch self {
        case .cameraDenied, .noSpace: true
        default: false
        }
    }

    public static func current(for input: PreflightInput, acknowledgedHot: Bool)
        -> PreflightNotice?
    {
        candidates(for: input, acknowledgedHot: acknowledgedHot)
            .min { $0.priority < $1.priority }
    }

    static func candidates(for input: PreflightInput, acknowledgedHot: Bool) -> [PreflightNotice] {
        var notices: [PreflightNotice] = []
        if input.camera == .denied { notices.append(.cameraDenied) }
        if input.ssdConnected, !input.externalStorageAllowed {
            notices.append(.externalStorageDenied)
        }
        if !input.ssdConnected, !input.recordOnIPhoneAccepted {
            notices.append(
                .noSSD(minutesOnIPhone: input.storage?.minutesLeft(profile: input.profile) ?? 0))
        }
        if let storage = input.storage {
            let minutes = storage.minutesLeft(profile: input.profile)
            if minutes < StorageStatus.noSpaceMinutes {
                notices.append(.noSpace)
            } else if minutes < StorageStatus.lowSpaceMinutes {
                notices.append(.lowSpace(minutes: minutes))
            }
        }
        if input.thermal == .critical || (input.thermal == .serious && !acknowledgedHot) {
            notices.append(.hot)
        }
        if input.microphoneAllowed, !input.audioSignal { notices.append(.noAudio) }
        return notices
    }
}
