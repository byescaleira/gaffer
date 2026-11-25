import FeatureCore
import Foundation
import GafferDomain
import GafferShare
import Synchronization
import Testing

@testable import FeatureBridge

final class FakeServer: BridgeServing {
    struct Record {
        var root: URL?
        var allowed: Set<String> = []
        var isPaused = false
        var stops = 0
    }

    let events: AsyncStream<ShareEvent>
    private let continuation: AsyncStream<ShareEvent>.Continuation
    private let record = Mutex(Record())

    init() {
        (events, continuation) = AsyncStream.makeStream()
    }

    var root: URL? { record.withLock { $0.root } }
    var allowed: Set<String> { record.withLock { $0.allowed } }
    var isPaused: Bool { record.withLock { $0.isPaused } }
    var stops: Int { record.withLock { $0.stops } }

    func emit(_ event: ShareEvent) { continuation.yield(event) }

    func start(root: URL, allowed: Set<String>) async {
        record.withLock {
            $0.root = root
            $0.allowed = allowed
        }
    }

    func stop() async { record.withLock { $0.stops += 1 } }
    func pause() { record.withLock { $0.isPaused = true } }
    func resume() { record.withLock { $0.isPaused = false } }
    func setAllowed(_ addresses: Set<String>) { record.withLock { $0.allowed = addresses } }

    func sample() -> ShareMeter {
        ShareMeter(bytesRead: 3_000_000, bytesWritten: 1_000_000, bytesPerSecond: 83_000_000)
    }
}

@MainActor
final class FakeConnection: BridgeControlConnection {
    let address: String
    let network: BridgeNetwork
    private(set) var sent: [ControlMessage] = []
    private(set) var isClosed = false
    private var receive: (@MainActor (ControlMessage) -> Void)?
    private var closed: (@MainActor () -> Void)?

    init(address: String, network: BridgeNetwork = .hotspot) {
        self.address = address
        self.network = network
    }

    func start(
        receive: @escaping @MainActor (ControlMessage) -> Void,
        closed: @escaping @MainActor () -> Void
    ) {
        self.receive = receive
        self.closed = closed
    }

    func send(_ message: ControlMessage) { sent.append(message) }
    func close() { isClosed = true }
    func deliver(_ message: ControlMessage) { receive?(message) }
    func drop() { closed?() }

    var iPhoneHalf: String? {
        sent.lazy.compactMap { message -> String? in
            if case .code(_, let half) = message { return half }
            return nil
        }.last
    }
}

@MainActor
final class FakeListener: BridgeControlListening {
    private(set) var name: String?
    private var accept: (@MainActor (any BridgeControlConnection) -> Void)?

    func start(
        name: String, accept: @escaping @MainActor (any BridgeControlConnection) -> Void,
        failed: @escaping @MainActor () -> Void
    ) {
        self.name = name
        self.accept = accept
    }

    func stop() { accept = nil }

    func connect(_ connection: FakeConnection) { accept?(connection) }
}

@MainActor
final class BridgeHarness {
    var now = Date(timeIntervalSince1970: 1_800_000_000)
    var isConnected = true
    var isReachable = true
    var folder: String? = "SSD"
    var chosen: URL?
    let root = FileManager.default.temporaryDirectory.appending(path: "bridge-\(UUID().uuidString)")
    let server = FakeServer()
    let listener = FakeListener()
    let take = TakeActivity()
    let defaults: UserDefaults
    var halves = 0

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "bridge-\(UUID().uuidString)"))
    }

    func model(activity: any BridgeActivityTracking = NoBridgeActivity()) -> BridgeModel {
        let drive = BridgeDrive(
            isConnected: { [unowned self] in self.isConnected },
            root: { [unowned self] in self.isConnected ? self.root : nil },
            isReachable: { [unowned self] _ in self.isReachable },
            folderName: { [unowned self] in self.folder },
            remember: { [unowned self] url in
                self.chosen = url
                self.folder = url.lastPathComponent
            })
        var environment = BridgeEnvironment(drive: drive, deviceName: "Rafa's iPhone")
        environment.defaults = defaults
        environment.makeServer = { [server] in server }
        environment.makeListener = { [listener] in listener }
        environment.now = { [unowned self] in self.now }
        environment.sleep = { _ in try await Task.sleep(for: .seconds(3600)) }
        environment.randomHalf = { [unowned self] in
            self.halves += 1
            return "half-\(self.halves)"
        }
        environment.speedTest = { _ in
            SpeedTestResult(readBytesPerSecond: 83_000_000, writeBytesPerSecond: 67_000_000)
        }
        environment.currentNetwork = { (.hotspot, "172.20.10.1") }
        environment.activity = activity
        return BridgeModel(environment: environment, takeActivity: take)
    }

    func advance(_ seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
    }
}
