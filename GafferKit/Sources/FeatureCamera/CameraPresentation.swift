import Foundation
import GafferDomain

public enum CameraTone: Equatable, Sendable {
    case neutral
    case positive
    case cyan
    case warning
    case negative
    case tint
}

public struct CameraChip: Equatable, Identifiable, Sendable {
    public enum Kind: String, Sendable {
        case exposure, log, status, heat, audio
    }

    public let kind: Kind
    public let text: String
    public let tone: CameraTone
    public let pulses: Bool

    public var id: String { kind.rawValue }
}

public struct Readout: Equatable, Identifiable, Sendable {
    public enum Kind: String, Sendable {
        case shutter, iso, color
    }

    public let kind: Kind
    public let label: String
    public let value: String
    public let accessibilityLabel: String
    public let accessibilityValue: String
    public let isLocked: Bool
    public let isHighlighted: Bool

    public var id: String { kind.rawValue }
}

public enum NoticeAction: Equatable, Sendable {
    case recordOnIPhone
    case useProRes422
    case acknowledge
    case openSettings
}

public struct NoticeContent: Equatable, Sendable {
    public let title: String
    public let message: String
    public let symbol: String
    public let tone: CameraTone
    public let action: NoticeAction?
    public let actionTitle: String?
}

public struct PreflightRow: Equatable, Identifiable, Sendable {
    public enum Kind: String, Sendable {
        case ssd, audio, temperature, battery, mains, profile, file, elapsed, space
    }

    public let kind: Kind
    public let title: String
    public let detail: String
    public let value: String
    public let tone: CameraTone
    public let action: NoticeAction?

    public var id: String { kind.rawValue }
}

public struct FocalChoice: Equatable, Identifiable, Sendable {
    public let millimeters: String
    public let accessibilityLabel: String
    public let isSelected: Bool
    public let lens: Lens

    public var id: Int { lens.rawValue }
}
