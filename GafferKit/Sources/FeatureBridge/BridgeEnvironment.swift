import Foundation
import GafferDomain
import GafferShare

public protocol BridgeServing: AnyObject, Sendable {
    var events: AsyncStream<ShareEvent> { get }
    func start(root: URL, allowed: Set<String>) async
    func stop() async
    func pause()
    func resume()
    func setAllowed(_ addresses: Set<String>)
    func sample() -> ShareMeter
}

extension ShareServer: BridgeServing {
    public func sample() -> ShareMeter { meter.sample() }
}

@MainActor
public struct BridgeDrive {
    public var isConnected: @MainActor () -> Bool
    public var root: @MainActor () -> URL?
    public var isReachable: @MainActor (URL) -> Bool
    public var folderName: @MainActor () -> String?
    public var remember: @MainActor (URL) -> Void
    public var prepare: @MainActor () async -> Void

    public init(
        isConnected: @escaping @MainActor () -> Bool, root: @escaping @MainActor () -> URL?,
        isReachable: @escaping @MainActor (URL) -> Bool = {
            FileManager.default.fileExists(atPath: $0.path(percentEncoded: false))
        },
        folderName: @escaping @MainActor () -> String? = { "SSD" },
        remember: @escaping @MainActor (URL) -> Void = { _ in },
        prepare: @escaping @MainActor () async -> Void = {}
    ) {
        self.isConnected = isConnected
        self.root = root
        self.isReachable = isReachable
        self.folderName = folderName
        self.remember = remember
        self.prepare = prepare
    }
}

public enum BridgeNetwork: Equatable, Sendable {
    case wifi
    case hotspot
    case cable
    case none

    public static func classify(localAddress: String?, isWired: Bool) -> BridgeNetwork {
        guard let localAddress, !localAddress.isEmpty else { return .none }
        if localAddress.hasPrefix(ShareAddresses.hotspotPrefix) { return .hotspot }
        return isWired ? .cable : .wifi
    }

    public static func current(addresses: [String]) -> (network: BridgeNetwork, address: String?) {
        let address = ShareAddresses.hotspotFirst(addresses).first
        return (classify(localAddress: address, isWired: false), address)
    }
}

public struct SpeedTestResult: Equatable, Sendable {
    public let readBytesPerSecond: Double
    public let writeBytesPerSecond: Double

    public init(readBytesPerSecond: Double, writeBytesPerSecond: Double) {
        self.readBytesPerSecond = readBytesPerSecond
        self.writeBytesPerSecond = writeBytesPerSecond
    }
}

@MainActor
struct BridgePairedStore {
    static let key = "bridge.pairedMacs"
    let defaults: UserDefaults

    func load() -> [PairedMac] {
        guard let data = defaults.data(forKey: Self.key) else { return [] }
        return (try? JSONDecoder().decode([PairedMac].self, from: data)) ?? []
    }

    func mac(id: String) -> PairedMac? {
        load().first { $0.id == id }
    }

    func save(_ mac: PairedMac) {
        let macs = load().filter { $0.id != mac.id } + [mac]
        guard let data = try? JSONEncoder().encode(macs) else { return }
        defaults.set(data, forKey: Self.key)
    }
}

@MainActor
struct BridgeEnvironment {
    var drive: BridgeDrive
    var deviceName: String
    var defaults: UserDefaults = .standard
    var makeServer: @MainActor () -> any BridgeServing = { ShareServer() }
    var makeListener: @MainActor () -> any BridgeControlListening = {
        NetworkControlListener()
    }
    var now: @MainActor () -> Date = { .now }
    var sleep: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    var randomHalf: @MainActor () -> String = { PairingCode.randomHalf() }
    var keepAwake: @MainActor (Bool) -> Void = { _ in }
    var background: any BridgeBackgroundRunning = ForegroundOnlyBridge()
    var activity: any BridgeActivityTracking = NoBridgeActivity()
    var speedTest: @Sendable (URL) async throws -> SpeedTestResult = {
        try await SpeedTest.run(in: $0)
    }
    var currentNetwork: @MainActor () -> (network: BridgeNetwork, address: String?) = {
        BridgeNetwork.current(addresses: ShareAddresses.current())
    }
}
