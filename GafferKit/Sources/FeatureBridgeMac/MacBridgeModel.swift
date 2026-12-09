#if os(macOS)
    import Foundation
    import GafferDomain
    import Observation

    @MainActor @Observable
    public final class MacBridgeModel {
        public static let windowID = "bridge"

        enum Key {
            static let macID = "bridge.macID"
            static let pairedIPhone = "bridge.pairedIPhone"
        }

        public private(set) var iPhones: [DiscoveredIPhone] = []
        public internal(set) var phase: MacBridgePhase = .idle
        public internal(set) var notice: MacBridgeNotice?
        public internal(set) var paired: PairedIPhone?
        public internal(set) var space: VolumeSpace?
        public internal(set) var readSpeed: Double?
        public internal(set) var isMeasuringSpeed = false
        public internal(set) var reels: [ReelGroup] = []
        public internal(set) var macDiskChange: Int64 = 0
        public internal(set) var resolvePrepared = false
        public var section: BridgeSection? = .iPhone
        public let mountPoint: URL
        public let macID: String

        @ObservationIgnored let network: any BridgeNetwork
        @ObservationIgnored let runner: any CommandRunner
        @ObservationIgnored let inspector: any VolumeInspector
        @ObservationIgnored let probe: any SpeedProbe
        @ObservationIgnored let workspace: any BridgeWorkspace
        @ObservationIgnored let defaults: UserDefaults
        @ObservationIgnored let timing: MacBridgeTiming
        @ObservationIgnored let macName: String
        @ObservationIgnored let now: @Sendable () -> Date
        @ObservationIgnored var browsing: Task<Void, Never>?
        @ObservationIgnored var session: Task<Void, Never>?
        @ObservationIgnored var refreshing: Task<Void, Never>?
        @ObservationIgnored var link: (any BridgeLink)?
        @ObservationIgnored var closingByMac = false
        @ObservationIgnored var pairingExpired = false
        @ObservationIgnored var heldBack = false
        @ObservationIgnored var hasMount = false
        @ObservationIgnored var baseline: Int64?

        public init(
            network: any BridgeNetwork, runner: any CommandRunner, inspector: any VolumeInspector,
            probe: any SpeedProbe, workspace: any BridgeWorkspace,
            defaults: UserDefaults = .standard,
            mountPoint: URL = MacBridgeModel.defaultMountPoint, macName: String,
            timing: MacBridgeTiming = .standard, now: @escaping @Sendable () -> Date = { .now }
        ) {
            self.network = network
            self.runner = runner
            self.inspector = inspector
            self.probe = probe
            self.workspace = workspace
            self.defaults = defaults
            self.mountPoint = mountPoint
            self.macName = macName
            self.timing = timing
            self.now = now
            macID = Self.storedMacID(in: defaults)
            paired = defaults.data(forKey: Key.pairedIPhone).flatMap {
                try? JSONDecoder().decode(PairedIPhone.self, from: $0)
            }
        }

        public static func live() -> MacBridgeModel {
            MacBridgeModel(
                network: BonjourBridgeNetwork(), runner: ProcessCommandRunner(),
                inspector: FileVolumeInspector(), probe: FileSpeedProbe(),
                workspace: SystemWorkspace(), macName: Host.current().localizedName ?? "Mac")
        }

        nonisolated public static var defaultMountPoint: URL {
            FileManager.default.homeDirectoryForCurrentUser
                .appending(path: BridgeConstants.mountFolderName, directoryHint: .isDirectory)
        }

        public var isMounted: Bool {
            if case .mounted = phase { true } else { false }
        }

        public var isConnected: Bool {
            switch phase {
            case .mounted, .reconnecting, .pairing, .connecting, .mounting: true
            case .idle: false
            }
        }

        public func start() {
            guard browsing == nil else { return }
            let stream = network.browse()
            browsing = Task { [weak self] in
                for await found in stream { self?.discovered(found) }
            }
        }

        public func isPaired(_ iPhone: DiscoveredIPhone) -> Bool {
            paired?.id == iPhone.id
        }

        public func pair(_ iPhone: DiscoveredIPhone) {
            heldBack = false
            notice = nil
            let previous = session
            previous?.cancel()
            session = Task {
                await previous?.value
                await run(iPhone)
            }
        }

        public func disconnect() async {
            heldBack = true
            closingByMac = true
            if let link {
                try? await link.send(.bye)
                link.close()
            } else {
                session?.cancel()
            }
            if let session {
                await session.value
            } else {
                await finish(.closedByMac, name: "")
            }
        }

        public func dismissNotice() {
            notice = nil
        }

        public func openInFinder() {
            guard isMounted else { return }
            workspace.open(mountPoint)
        }

        public func quit() async {
            if isConnected { await disconnect() }
            workspace.quit()
        }

        func discovered(_ found: [DiscoveredIPhone]) {
            let previous = Set(iPhones.map(\.id))
            iPhones = found
            guard phase == .idle, !heldBack, let paired,
                let match = found.first(where: { $0.id == paired.id }),
                !previous.contains(match.id)
            else { return }
            pair(match)
        }

        func remember(_ iPhone: DiscoveredIPhone, name: String) {
            let record = PairedIPhone(id: iPhone.id, name: name, pairedAt: now())
            paired = record
            if let data = try? JSONEncoder().encode(record) {
                defaults.set(data, forKey: Key.pairedIPhone)
            }
        }

        private static func storedMacID(in defaults: UserDefaults) -> String {
            if let stored = defaults.string(forKey: Key.macID) { return stored }
            let created = UUID().uuidString
            defaults.set(created, forKey: Key.macID)
            return created
        }
    }
#endif
