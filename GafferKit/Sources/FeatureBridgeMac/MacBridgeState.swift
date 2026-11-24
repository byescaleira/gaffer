#if os(macOS)
    import Foundation
    import GafferDomain

    public struct PairedIPhone: Codable, Equatable, Sendable {
        public let id: String
        public let name: String
        public let pairedAt: Date

        public init(id: String, name: String, pairedAt: Date) {
            self.id = id
            self.name = name
            self.pairedAt = pairedAt
        }
    }

    public struct PairingPrompt: Equatable, Sendable {
        public let code: String
        public let iPhoneName: String
        public let expiresAt: Date

        public init(code: String, iPhoneName: String, expiresAt: Date) {
            self.code = code
            self.iPhoneName = iPhoneName
            self.expiresAt = expiresAt
        }
    }

    public struct MountedShare: Equatable, Sendable {
        public let iPhoneName: String
        public let host: String
        public let since: Date

        public init(iPhoneName: String, host: String, since: Date) {
            self.iPhoneName = iPhoneName
            self.host = host
            self.since = since
        }
    }

    public enum MacBridgePhase: Equatable, Sendable {
        case idle
        case connecting(String)
        case pairing(PairingPrompt)
        case mounting(String)
        case mounted(MountedShare)
        case reconnecting(String)
    }

    public enum MacBridgeNotice: Equatable, Sendable {
        case declined(String)
        case expired
        case unreachable(String)
        case mountFailed(Int32)
        case iPhoneStopped(String)
        case lost(String)
        case resolveFailed
    }

    public enum BridgeSection: String, Hashable, Sendable, CaseIterable {
        case iPhone, drive, takes, resolve
    }

    public struct MacBridgeTiming: Sendable {
        public static let standard = MacBridgeTiming(
            pairingTimeout: .seconds(PairingRequest.lifetime), reconnectInterval: .seconds(5),
            reconnectWindow: .seconds(120), refreshInterval: .seconds(10))

        public let pairingTimeout: Duration
        public let reconnectInterval: Duration
        public let reconnectWindow: Duration
        public let refreshInterval: Duration

        public init(
            pairingTimeout: Duration, reconnectInterval: Duration, reconnectWindow: Duration,
            refreshInterval: Duration
        ) {
            self.pairingTimeout = pairingTimeout
            self.reconnectInterval = reconnectInterval
            self.reconnectWindow = reconnectWindow
            self.refreshInterval = refreshInterval
        }

        public var reconnectAttempts: Int {
            max(1, Int(reconnectWindow / reconnectInterval))
        }
    }

    enum SessionEnd: Equatable {
        case closedByMac
        case declined
        case expired
        case stoppedByIPhone
        case unreachable
        case dropped
        case lost
        case mountFailed(Int32)

        var isRetryable: Bool {
            switch self {
            case .unreachable, .expired, .mountFailed: true
            default: false
            }
        }
    }
#endif
