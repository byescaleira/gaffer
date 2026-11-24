import CryptoKit
import Foundation

public struct PairedMac: Equatable, Hashable, Codable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public var address: String
    public let pairedAt: Date

    public init(id: String, name: String, address: String, pairedAt: Date) {
        self.id = id
        self.name = name
        self.address = address
        self.pairedAt = pairedAt
    }
}

public struct PairingRequest: Equatable, Sendable {
    public static let lifetime: TimeInterval = 120

    public let macID: String
    public let macName: String
    public let address: String
    public let code: String
    public let expiresAt: Date

    public init(macID: String, macName: String, address: String, code: String, expiresAt: Date) {
        self.macID = macID
        self.macName = macName
        self.address = address
        self.code = code
        self.expiresAt = expiresAt
    }

    public func isExpired(at date: Date) -> Bool { date >= expiresAt }
}

public enum BridgeStopReason: Equatable, Sendable {
    case user
    case ssdRemoved
    case systemEnded
}

public enum BridgeState: Equatable, Sendable {
    case off
    case looking
    case pairing(PairingRequest)
    case serving(PairedMac)
    case pausedForTake(PairedMac)
    case stopped(BridgeStopReason)

    public var isRunning: Bool {
        switch self {
        case .looking, .pairing, .serving, .pausedForTake: true
        case .off, .stopped: false
        }
    }

    public var mac: PairedMac? {
        switch self {
        case .serving(let mac), .pausedForTake(let mac): mac
        default: nil
        }
    }
}

public enum PairingCode {
    public static let length = 6

    public static func randomHalf() -> String {
        let bytes = (0..<16).map { _ in UInt8.random(in: .min ... .max) }
        return Data(bytes).base64EncodedString()
    }

    public static func code(iPhoneHalf: String, macHalf: String) -> String {
        let digest = SHA256.hash(data: Data((iPhoneHalf + "|" + macHalf).utf8))
        let value = digest.prefix(8).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
        let modulus = UInt64(pow(10, Double(length)))
        return String(format: "%06llu", value % modulus)
    }
}

public enum ControlMessage: Equatable, Codable, Sendable {
    case hello(macID: String, macName: String, macHalf: String)
    case code(iPhoneName: String, iPhoneHalf: String)
    case allowed(sharePort: Int, exportPath: String)
    case declined
    case bye

    public func encoded() throws -> Data {
        var data = try JSONEncoder().encode(self)
        data.append(0x0A)
        return data
    }

    public static func decode(line: Data) throws -> ControlMessage {
        try JSONDecoder().decode(ControlMessage.self, from: line)
    }
}

public enum BridgeConstants {
    public static let bonjourType = "_gaffer-bridge._tcp"
    public static let sharePort = 2049
    public static let exportPath = "/gaffer"
    public static let mountFolderName = "GafferSSD"
    public static let mountOptions = "vers=3,tcp,nolocks,locallocks,rsize=1048576,wsize=1048576"
    public static let proResHQ4K25BytesPerSecond = 74_000_000.0
}

public enum ResolveLayout {
    public static let root = "Resolve"
    public static let folders = ["Cache", "Gallery", "Proxies", "Renders", "Backups"]
    public static let readmeName = "README.txt"

    public static func paths(in mount: URL) -> [URL] {
        folders.map { mount.appending(path: root).appending(path: $0) }
    }

    public static func settingsText(mount: URL) -> String {
        let base = mount.appending(path: root).path(percentEncoded: false)
        return [
            "DaVinci Resolve settings for this SSD",
            "",
            "Project Settings > Master Settings > Working Folders",
            "  Cache files location: \(base)/Cache",
            "  Gallery stills location: \(base)/Gallery",
            "  Proxy generation location: \(base)/Proxies",
            "",
            "Deliver > Render Settings > Location: \(base)/Renders",
            "Preferences > User > Project Save and Load > Project backup location: \(base)/Backups",
            "",
            "Media: import the takes straight from \(mount.path(percentEncoded: false)) (A001, A002…).",
            "Nothing needs to be copied to the Mac.",
        ].joined(separator: "\n")
    }
}
