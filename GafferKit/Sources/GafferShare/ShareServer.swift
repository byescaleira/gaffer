import Foundation
import GafferDomain
import Network
import Synchronization

public enum ShareEvent: Sendable, Equatable {
    case ready(port: UInt16)
    case connected(address: String, name: String?)
    case rejected(address: String)
    case stopped
    case failed
}

public final class ShareServer: Sendable {
    public static let defaultPort = UInt16(BridgeConstants.sharePort)

    public let events: AsyncStream<ShareEvent>
    public let meter: TransferMeter
    private let continuation: AsyncStream<ShareEvent>.Continuation
    private let control: ShareControl
    private let core: ShareServerCore

    public init(
        port: UInt16 = defaultPort, readOnly: Bool = false,
        handleStorage: URL? = ShareHandles.defaultStorage, admitsLoopback: Bool = false
    ) {
        (events, continuation) = AsyncStream.makeStream()
        let meter = TransferMeter()
        let control = ShareControl(admitsLoopback: admitsLoopback)
        self.meter = meter
        self.control = control
        core = ShareServerCore(
            port: port, readOnly: readOnly, handleStorage: handleStorage, control: control,
            meter: meter, emit: continuation)
    }

    public func start(root: URL, allowed: Set<String>) async {
        control.update {
            $0.allowed = allowed
            $0.isPaused = false
        }
        meter.reset()
        await core.start(root: root)
    }

    public func stop() async {
        await core.stop()
    }

    public func pause() {
        control.update { $0.isPaused = true }
    }

    public func resume() {
        control.update { $0.isPaused = false }
    }

    public var isPaused: Bool {
        control.gate.isPaused
    }

    public func setAllowed(_ addresses: Set<String>) {
        control.update { $0.allowed = addresses }
    }

    public var allowed: Set<String> {
        control.gate.allowed
    }
}

final class ShareControl: Sendable {
    private let state: Mutex<SharePeerGate>

    init(admitsLoopback: Bool) {
        state = Mutex(SharePeerGate(admitsLoopback: admitsLoopback))
    }

    var gate: SharePeerGate {
        state.withLock { $0 }
    }

    func update(_ change: (inout SharePeerGate) -> Void) {
        state.withLock { change(&$0) }
    }
}

private final class RecordConnection: Sendable {
    let connection: NWConnection

    init(_ connection: NWConnection) {
        self.connection = connection
    }

    var host: String {
        if case .hostPort(let host, _) = connection.endpoint {
            return "\(host)".split(separator: "%").first.map(String.init) ?? "\(host)"
        }
        return "\(connection.endpoint)"
    }

    var isLoopback: Bool {
        guard case .hostPort(let host, _) = connection.endpoint else { return false }
        switch host {
        case .ipv4(let address): return address == .loopback
        case .ipv6(let address): return address.isLoopback || address.asIPv4 == .loopback
        default: return false
        }
    }

    var isLocal: Bool {
        ShareAddresses.isLocal(
            peer: connection.endpoint, local: connection.currentPath?.localEndpoint)
    }

    func read(exactly count: Int) async -> Data? {
        guard count > 0 else { return Data() }
        return await withCheckedContinuation { continuation in
            connection.receive(minimumIncompleteLength: count, maximumLength: count) {
                data, _, _, _ in
                continuation.resume(returning: data?.count == count ? data : nil)
            }
        }
    }

    func send(_ record: Data) {
        connection.send(
            content: RecordMarking.frame(record), completion: .contentProcessed { _ in })
    }
}

private actor ShareServerCore {
    let port: UInt16
    let readOnly: Bool
    let handleStorage: URL?
    let control: ShareControl
    let meter: TransferMeter
    private let emit: AsyncStream<ShareEvent>.Continuation
    private let queue = DispatchQueue(label: "gaffer.share")
    private var router: ShareRouter?
    private var scopedRoot: URL?
    private var listener: NWListener?
    private var connections: [ObjectIdentifier: RecordConnection] = [:]

    init(
        port: UInt16, readOnly: Bool, handleStorage: URL?, control: ShareControl,
        meter: TransferMeter, emit: AsyncStream<ShareEvent>.Continuation
    ) {
        self.port = port
        self.readOnly = readOnly
        self.handleStorage = handleStorage
        self.control = control
        self.meter = meter
        self.emit = emit
    }

    func start(root: URL) async {
        await stop()
        if root.startAccessingSecurityScopedResource() { scopedRoot = root }
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = false
        parameters.prohibitedInterfaceTypes = [.cellular]
        guard let endpointPort = port == 0 ? .any : NWEndpoint.Port(rawValue: port),
            let listener = try? NWListener(using: parameters, on: endpointPort)
        else {
            releaseScope()
            emit.yield(.failed)
            return
        }
        router = ShareRouter(
            root: root, readOnly: readOnly, handleStorage: handleStorage, meter: meter)
        listener.stateUpdateHandler = { [weak self, emit] state in
            switch state {
            case .ready: emit.yield(.ready(port: listener.port?.rawValue ?? 0))
            case .failed, .cancelled: Task { await self?.listenerEnded(state) }
            default: break
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            Task { await self?.accept(RecordConnection(connection)) }
        }
        self.listener = listener
        listener.start(queue: queue)
    }

    func stop() async {
        listener?.cancel()
        listener = nil
        for connection in connections.values { connection.connection.cancel() }
        connections = [:]
        await router?.saveHandles()
        router = nil
        releaseScope()
    }

    private func releaseScope() {
        scopedRoot?.stopAccessingSecurityScopedResource()
        scopedRoot = nil
    }

    private func listenerEnded(_ state: NWListener.State) {
        if case .failed = state { emit.yield(.failed) } else { emit.yield(.stopped) }
    }

    private func accept(_ connection: RecordConnection) {
        connection.connection.start(queue: queue)
        guard let router,
            control.gate.connects(isLoopback: connection.isLoopback, isLocal: connection.isLocal)
        else {
            emit.yield(.rejected(address: connection.host))
            connection.connection.cancel()
            return
        }
        connections[ObjectIdentifier(connection)] = connection
        let control = control
        let emit = emit
        Task.detached { [weak self] in
            await Self.serve(connection, router: router, control: control, emit: emit)
            await self?.drop(connection)
        }
    }

    private func drop(_ connection: RecordConnection) {
        connections[ObjectIdentifier(connection)] = nil
        connection.connection.cancel()
    }

    private static func serve(
        _ connection: RecordConnection, router: ShareRouter, control: ShareControl,
        emit: AsyncStream<ShareEvent>.Continuation
    ) async {
        var assembler = RecordAssembler()
        let inFlight = InFlightCalls()
        let host = connection.host
        let isLoopback = connection.isLoopback
        let isLocal = connection.isLocal
        var isAnnounced = false
        var isNamed = false
        var isRefused = false
        while let header = await connection.read(exactly: 4),
            let marking = try? RecordMarking.header(header),
            marking.length <= RecordAssembler.defaultLimit,
            let fragment = await connection.read(exactly: marking.length)
        {
            let added: Data?
            do {
                added = try assembler.add(fragment: fragment, isLast: marking.isLast)
            } catch {
                return
            }
            guard let record = added else { continue }
            let access = control.gate.access(host: host, isLoopback: isLoopback, isLocal: isLocal)
            if access == .refused {
                if !isRefused { emit.yield(.rejected(address: host)) }
                isRefused = true
            } else {
                let name = (try? RPCCall(record))?.machineName
                if isRefused || !isAnnounced || (!isNamed && name != nil) {
                    isAnnounced = true
                    isNamed = name != nil
                    emit.yield(.connected(address: host, name: name))
                }
                isRefused = false
            }
            guard inFlight.begin() else { return }
            Task {
                defer { inFlight.end() }
                guard let reply = await router.reply(to: record, access: access) else { return }
                connection.send(reply)
            }
        }
    }
}

final class InFlightCalls: Sendable {
    static let limit = 64
    private let count = Mutex(0)

    func begin() -> Bool {
        count.withLock { value in
            guard value < Self.limit else { return false }
            value += 1
            return true
        }
    }

    func end() {
        count.withLock { $0 -= 1 }
    }
}
