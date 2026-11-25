import FeatureCore
import Foundation
import GafferDomain
import GafferShare
import Observation

#if os(iOS)
    import UIKit
#endif

@MainActor @Observable
public final class BridgeModel {
    static let networkPatience = Duration.seconds(30)
    static let tickInterval = Duration.seconds(1)
    static let activityInterval: TimeInterval = 2

    public private(set) var isOn = false
    public private(set) var stopReason: BridgeStopReason?
    public internal(set) var mac: PairedMac?
    public internal(set) var pairing: PairingRequest?
    public internal(set) var isRecording = false
    public internal(set) var meter: ShareMeter = .zero
    public private(set) var isSSDConnected = false
    public internal(set) var stranger: String?
    public internal(set) var isNetworkIsolated = false
    public internal(set) var network: BridgeNetwork = .none
    public internal(set) var address: String?
    public private(set) var speed: SpeedTestResult?
    public private(set) var isTestingSpeed = false
    public private(set) var runsInBackground = false
    public private(set) var folderName: String?

    let environment: BridgeEnvironment
    let takeActivity: TakeActivity?
    let paired: BridgePairedStore
    var server: (any BridgeServing)?
    var listener: (any BridgeControlListening)?
    var root: URL?
    var peers: [ObjectIdentifier: any BridgeControlConnection] = [:]
    var hellos: [ObjectIdentifier: ControlHello] = [:]
    var macPeer: ObjectIdentifier?
    var pairingPeer: ObjectIdentifier?
    var lookingSince: Date?
    var macSeen = false
    var activityState: BridgeActivityState?
    var lastActivityPush: Date?
    var isActivityPending = false
    private var tasks: [Task<Void, Never>] = []

    init(environment: BridgeEnvironment, takeActivity: TakeActivity?) {
        self.environment = environment
        self.takeActivity = takeActivity
        paired = BridgePairedStore(defaults: environment.defaults)
    }

    public convenience init(drive: BridgeDrive, deviceName: String, takeActivity: TakeActivity?) {
        var environment = BridgeEnvironment(drive: drive, deviceName: deviceName)
        #if os(iOS)
            environment.keepAwake = { UIApplication.shared.isIdleTimerDisabled = $0 }
            environment.background = ContinuedBridgeSession()
            environment.activity = SystemBridgeActivityTracker()
        #endif
        self.init(environment: environment, takeActivity: takeActivity)
    }

    public var state: BridgeState {
        guard isOn else { return stopReason.map(BridgeState.stopped) ?? .off }
        if let pairing { return .pairing(pairing) }
        if let mac { return isRecording ? .pausedForTake(mac) : .serving(mac) }
        return .looking
    }

    public var deviceName: String { environment.deviceName }

    public var canTurnOn: Bool { isOn || (isSSDConnected && folderName != nil) }

    public func chooseFolder(_ url: URL) {
        environment.drive.remember(url)
        refreshDrive()
    }

    public func refreshDrive() {
        isSSDConnected = environment.drive.isConnected()
        folderName = environment.drive.folderName()
        let current = environment.currentNetwork()
        address = current.address
        if mac == nil { network = current.network }
    }

    public func watchDrive() async {
        while !Task.isCancelled {
            refreshDrive()
            try? await environment.sleep(.seconds(2))
        }
    }

    public func setOn(_ on: Bool) async {
        if on { await turnOn() } else { await turnOff() }
    }

    public func turnOn() async {
        guard !isOn else { return }
        refreshDrive()
        guard isSSDConnected, let root = environment.drive.root() else { return }
        begin(root: root)
        let server = environment.makeServer()
        self.server = server
        tasks.append(
            Task { [weak self] in
                for await event in server.events { self?.handle(event) }
            })
        await server.start(root: root, allowed: [])
        guard self.server === server else { return }
        startListening()
        startWatching()
        runsInBackground = environment.background.begin { [weak self] in
            Task { await self?.stop(reason: .systemEnded) }
        }
        environment.keepAwake(true)
        startActivity()
    }

    public func turnOff() async {
        await stop(reason: nil)
    }

    public func testSpeed() async {
        guard isOn, let root, !isTestingSpeed else { return }
        isTestingSpeed = true
        let result = try? await environment.speedTest(root)
        isTestingSpeed = false
        guard isOn else { return }
        speed = result
    }

    func stop(reason: BridgeStopReason?) async {
        guard isOn else { return }
        isOn = false
        stopReason = reason
        for task in tasks { task.cancel() }
        tasks = []
        for peer in peers.values {
            peer.send(.bye)
            peer.close()
        }
        peers = [:]
        hellos = [:]
        macPeer = nil
        pairingPeer = nil
        listener?.stop()
        listener = nil
        let running = server
        server = nil
        mac = nil
        pairing = nil
        stranger = nil
        isNetworkIsolated = false
        speed = nil
        isTestingSpeed = false
        let final = BridgeActivityState(
            macName: nil, bytesPerSecond: 0, bytesTransferred: meter.bytesTransferred,
            isStopped: true)
        meter = .zero
        root = nil
        if reason != .systemEnded { environment.background.end() }
        runsInBackground = false
        environment.keepAwake(false)
        finishActivity(final, keepsShowing: reason == .systemEnded)
        await running?.stop()
    }

    func handle(_ event: ShareEvent) {
        switch event {
        case .rejected(let address):
            guard address != mac?.address else { return }
            stranger = address
        case .failed:
            Task { await stop(reason: .systemEnded) }
        case .ready, .connected, .stopped:
            break
        }
    }

    func setRecording(_ recording: Bool) {
        isRecording = recording
        if recording { server?.pause() } else { server?.resume() }
        pushActivity(force: true)
    }

    func tick() {
        guard isOn, let server else { return }
        meter = server.sample()
        environment.background.report(bytes: meter.bytesTransferred, mac: mac?.name)
        if let root, !environment.drive.isReachable(root) {
            Task { await stop(reason: .ssdRemoved) }
            return
        }
        if let pairing, pairing.isExpired(at: environment.now()) { declinePairing() }
        pushActivity(force: false)
    }

    func evaluateNetwork() {
        guard isOn, !macSeen, let since = lookingSince else { return }
        let waited = environment.now().timeIntervalSince(since)
        guard waited >= Double(Self.networkPatience.components.seconds) else { return }
        isNetworkIsolated = true
    }

    private func begin(root: URL) {
        self.root = root
        isOn = true
        stopReason = nil
        stranger = nil
        isNetworkIsolated = false
        speed = nil
        meter = .zero
        macSeen = false
        isRecording = false
        lookingSince = environment.now()
    }

    private func startWatching() {
        let sleep = environment.sleep
        tasks.append(
            Task { [weak self] in
                while !Task.isCancelled {
                    do { try await sleep(Self.tickInterval) } catch { return }
                    self?.tick()
                }
            })
        tasks.append(
            Task { [weak self] in
                do { try await sleep(Self.networkPatience) } catch { return }
                self?.evaluateNetwork()
            })
        guard let takeActivity else { return }
        tasks.append(
            Task { [weak self] in
                let changes = Observations { takeActivity.isRecording }
                for await recording in changes {
                    guard let self, self.isOn else { return }
                    if recording != self.isRecording { self.setRecording(recording) }
                }
            })
    }
}
