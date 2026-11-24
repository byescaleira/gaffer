#if os(macOS)
    import Foundation
    import GafferDomain

    @testable import FeatureBridgeMac

    final class FakeLink: BridgeLink {
        typealias Reply = @Sendable (ControlMessage) -> [ControlMessage]

        let host: String
        let messages: AsyncThrowingStream<ControlMessage, any Error>
        private let continuation: AsyncThrowingStream<ControlMessage, any Error>.Continuation
        private let reply: Reply
        private let state = Locked(LinkState())

        struct LinkState {
            var sent: [ControlMessage] = []
            var closed = false
        }

        init(host: String = "172.20.10.1", reply: @escaping Reply = { _ in [] }) {
            self.host = host
            self.reply = reply
            (messages, continuation) = AsyncThrowingStream.makeStream()
        }

        var sent: [ControlMessage] { state.withLock { $0.sent } }

        var isClosed: Bool { state.withLock { $0.closed } }

        var macHalf: String? {
            sent.compactMap {
                if case .hello(_, _, let half) = $0 { half } else { nil }
            }.first
        }

        func send(_ message: ControlMessage) async throws {
            state.withLock { $0.sent.append(message) }
            for answer in reply(message) { continuation.yield(answer) }
        }

        func push(_ message: ControlMessage) {
            continuation.yield(message)
        }

        func drop() {
            continuation.finish(throwing: BridgeNetworkError.unreachable)
        }

        func close() {
            state.withLock { $0.closed = true }
            continuation.finish()
        }
    }

    final class FakeNetwork: BridgeNetwork {
        typealias Factory = @Sendable (Int) -> FakeLink?

        private let discoveries: AsyncStream<[DiscoveredIPhone]>
        private let discovery: AsyncStream<[DiscoveredIPhone]>.Continuation
        private let factory: Factory
        private let state = Locked(NetworkState())

        struct NetworkState {
            var attempts = 0
            var links: [FakeLink] = []
        }

        init(factory: @escaping Factory) {
            self.factory = factory
            (discoveries, discovery) = AsyncStream.makeStream()
        }

        var attempts: Int { state.withLock { $0.attempts } }

        var links: [FakeLink] { state.withLock { $0.links } }

        func announce(_ iPhones: [DiscoveredIPhone]) {
            discovery.yield(iPhones)
        }

        func browse() -> AsyncStream<[DiscoveredIPhone]> {
            discoveries
        }

        func connect(to iPhone: DiscoveredIPhone) async throws -> any BridgeLink {
            let attempt = state.withLock {
                $0.attempts += 1
                return $0.attempts
            }
            guard let link = factory(attempt) else { throw BridgeNetworkError.unreachable }
            state.withLock { $0.links.append(link) }
            return link
        }
    }

    final class FakeVolume: CommandRunner, VolumeInspector, SpeedProbe {
        private let state = Locked(VolumeState())

        struct VolumeState {
            var commands: [ShellCommand] = []
            var mounted = false
            var mountStatus: Int32 = 0
            var systemAvailable: Int64 = 200_000_000_000
        }

        var commands: [ShellCommand] { state.withLock { $0.commands } }

        var mounted: Bool {
            get { state.withLock { $0.mounted } }
            set { state.withLock { $0.mounted = newValue } }
        }

        var mountStatus: Int32 {
            get { state.withLock { $0.mountStatus } }
            set { state.withLock { $0.mountStatus = newValue } }
        }

        var systemAvailable: Int64 {
            get { state.withLock { $0.systemAvailable } }
            set { state.withLock { $0.systemAvailable = newValue } }
        }

        func run(_ command: ShellCommand) async -> CommandResult {
            state.withLock { volume in
                volume.commands.append(command)
                if command.executable == ShellCommand.mountNFS {
                    volume.mounted = volume.mountStatus == 0
                    return CommandResult(status: volume.mountStatus)
                }
                volume.mounted = false
                return CommandResult(status: 0)
            }
        }

        func space(at url: URL) async -> VolumeSpace? {
            VolumeSpace(total: 1_000_000_000_000, available: 412_000_000_000)
        }

        func importantAvailable(at url: URL) async -> Int64? {
            systemAvailable
        }

        func isMounted(at url: URL) async -> Bool {
            mounted
        }

        func bytesPerSecond(reading file: URL) async -> Double? {
            83_000_000
        }
    }

    @MainActor
    final class FakeWorkspace: BridgeWorkspace {
        var opened: [URL] = []
        var copied: [String] = []
        var quitCount = 0

        func open(_ url: URL) { opened.append(url) }

        func copy(_ text: String) { copied.append(text) }

        func quit() { quitCount += 1 }
    }

    enum BridgeFixture {
        static let iPhone = DiscoveredIPhone(id: "iPhone 17 Pro", name: "iPhone 17 Pro")

        static let timing = MacBridgeTiming(
            pairingTimeout: .milliseconds(150), reconnectInterval: .milliseconds(10),
            reconnectWindow: .milliseconds(50), refreshInterval: .seconds(60))

        static func defaults() -> UserDefaults {
            UserDefaults(suiteName: "FeatureBridgeMacTests.\(UUID().uuidString)") ?? .standard
        }

        static func temporaryFolder() throws -> URL {
            let url = FileManager.default.temporaryDirectory
                .appending(path: "FeatureBridgeMacTests-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return url
        }

        static func sidecar(reel: Int, clip: Int, seconds: Double = 42) -> TakeSidecar {
            TakeSidecar(
                name: TakeName(reel: reel, clip: clip),
                startedAt: Date(timeIntervalSince1970: 1_795_500_000 + Double(reel * 100 + clip)),
                durationSeconds: seconds, device: "iPhone 17 Pro",
                profile: RecordingProfile(frameRate: .fps25),
                locked: LockedSettings(
                    iso: 800, shutterDenominator: 50, kelvin: 3200, tint: 0, exposureBias: 0,
                    lens: .mm24),
                mains: .hz50, mainsSource: .location, audio: true)
        }

        @MainActor
        static func waitUntil(
            _ timeout: Duration = .seconds(3), _ condition: @MainActor () -> Bool
        ) async -> Bool {
            let clock = ContinuousClock()
            let deadline = clock.now.advanced(by: timeout)
            while clock.now < deadline {
                if condition() { return true }
                try? await Task.sleep(for: .milliseconds(5))
            }
            return condition()
        }
    }
#endif
