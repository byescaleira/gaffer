import Foundation
import GafferDomain
import Network
import Synchronization

public enum ShareEvent: Sendable, Equatable {
    case ready(port: UInt16)
    case connected(host: String, name: String?)
    case rejected(host: String)
    case stopped
    case failed
}

public final class ShareServer: Sendable {
    public static let defaultPort = UInt16(BridgeConstants.sharePort)

    public let events: AsyncStream<ShareEvent>
    public let meter: TransferMeter
    private let continuation: AsyncStream<ShareEvent>.Continuation
    private let core: ShareServerCore

    public init(
        root: URL, readOnly: Bool, port: UInt16 = defaultPort, pinnedHost: String? = nil,
        handleStorage: URL? = ShareHandles.defaultStorage, admitsLoopback: Bool = false
    ) {
        (events, continuation) = AsyncStream.makeStream()
        let meter = TransferMeter()
        self.meter = meter
        core = ShareServerCore(
            router: ShareRouter(root: root, readOnly: readOnly, handleStorage: handleStorage),
            port: port,
            gate: SharePeerGate(pinnedHost: pinnedHost, admitsLoopback: admitsLoopback),
            meter: meter, emit: continuation)
    }

    public func start() async {
        await core.start()
    }

    public func stop() async {
        await core.stop()
        await core.router.saveHandles()
    }

    public var pinnedHost: String? {
        get async { await core.gate.pinnedHost }
    }

    public func allowAnotherMac() async {
        await core.forgetPinnedHost()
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
    let router: ShareRouter
    let port: UInt16
    let meter: TransferMeter
    var gate: SharePeerGate
    private let emit: AsyncStream<ShareEvent>.Continuation
    private let queue = DispatchQueue(label: "gaffer.share")
    private var listener: NWListener?
    private var connections: [ObjectIdentifier: RecordConnection] = [:]

    init(
        router: ShareRouter, port: UInt16, gate: SharePeerGate, meter: TransferMeter,
        emit: AsyncStream<ShareEvent>.Continuation
    ) {
        self.router = router
        self.port = port
        self.meter = meter
        self.gate = gate
        self.emit = emit
    }

    func start() {
        stop()
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = false
        parameters.prohibitedInterfaceTypes = [.cellular]
        guard let endpointPort = NWEndpoint.Port(rawValue: port),
            let listener = try? NWListener(using: parameters, on: endpointPort)
        else {
            emit.yield(.failed)
            return
        }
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

    func stop() {
        listener?.cancel()
        listener = nil
        for connection in connections.values { connection.connection.cancel() }
        connections = [:]
    }

    func forgetPinnedHost() {
        gate = SharePeerGate(admitsLoopback: gate.admitsLoopback)
    }

    private func listenerEnded(_ state: NWListener.State) {
        if case .failed = state { emit.yield(.failed) } else { emit.yield(.stopped) }
    }

    private func accept(_ connection: RecordConnection) {
        connection.connection.start(queue: queue)
        guard
            gate.admits(
                host: connection.host, isLoopback: connection.isLoopback,
                isLocal: connection.isLocal)
        else {
            emit.yield(.rejected(host: connection.host))
            connection.connection.cancel()
            return
        }
        connections[ObjectIdentifier(connection)] = connection
        let router = router
        let meter = meter
        let emit = emit
        Task.detached { [weak self] in
            await Self.serve(connection, router: router, meter: meter, emit: emit)
            await self?.drop(connection)
        }
    }

    private func drop(_ connection: RecordConnection) {
        connections[ObjectIdentifier(connection)] = nil
        connection.connection.cancel()
    }

    private static func serve(
        _ connection: RecordConnection, router: ShareRouter, meter: TransferMeter,
        emit: AsyncStream<ShareEvent>.Continuation
    ) async {
        var assembler = RecordAssembler()
        let inFlight = InFlightCalls()
        var isAnnounced = false
        var isNamed = false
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
            let name = (try? RPCCall(record))?.machineName
            if !isAnnounced || (!isNamed && name != nil) {
                isAnnounced = true
                isNamed = name != nil
                emit.yield(.connected(host: connection.host, name: name))
            }
            meter.add(record.count)
            guard inFlight.begin() else { return }
            Task {
                defer { inFlight.end() }
                guard let reply = await router.reply(to: record) else { return }
                meter.add(reply.count)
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
