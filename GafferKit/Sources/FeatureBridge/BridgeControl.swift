import Foundation
import GafferDomain
import Network

@MainActor
public protocol BridgeControlConnection: AnyObject {
    var address: String { get }
    var network: BridgeNetwork { get }
    func start(
        receive: @escaping @MainActor (ControlMessage) -> Void,
        closed: @escaping @MainActor () -> Void)
    func send(_ message: ControlMessage)
    func close()
}

@MainActor
public protocol BridgeControlListening: AnyObject {
    func start(
        name: String, accept: @escaping @MainActor (any BridgeControlConnection) -> Void,
        failed: @escaping @MainActor () -> Void)
    func stop()
}

enum ControlLines {
    static let limit = 64 * 1024

    static func split(_ buffer: inout Data) -> [Data] {
        var lines: [Data] = []
        while let end = buffer.firstIndex(of: 0x0A) {
            let line = buffer[buffer.startIndex..<end]
            if !line.isEmpty { lines.append(Data(line)) }
            buffer = Data(buffer[buffer.index(after: end)...])
        }
        return lines
    }

    static func host(of endpoint: NWEndpoint) -> String {
        guard case .hostPort(let host, _) = endpoint else { return "\(endpoint)" }
        let text = "\(host)"
        return text.split(separator: "%").first.map(String.init) ?? text
    }
}

@MainActor
final class NetworkControlListener: BridgeControlListening {
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "gaffer.bridge.control")

    func start(
        name: String, accept: @escaping @MainActor (any BridgeControlConnection) -> Void,
        failed: @escaping @MainActor () -> Void
    ) {
        stop()
        let parameters = NWParameters.tcp
        parameters.prohibitedInterfaceTypes = [.cellular]
        guard let listener = try? NWListener(using: parameters) else {
            failed()
            return
        }
        listener.service = NWListener.Service(name: name, type: BridgeConstants.bonjourType)
        let queue = queue
        listener.newConnectionHandler = { connection in
            Task { @MainActor in accept(NetworkControlConnection(connection, queue: queue)) }
        }
        listener.stateUpdateHandler = { state in
            guard case .failed = state else { return }
            Task { @MainActor in failed() }
        }
        self.listener = listener
        listener.start(queue: queue)
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }
}

@MainActor
final class NetworkControlConnection: BridgeControlConnection {
    let address: String
    private let connection: NWConnection
    private let queue: DispatchQueue
    private var buffer = Data()
    private var receive: (@MainActor (ControlMessage) -> Void)?
    private var closed: (@MainActor () -> Void)?

    init(_ connection: NWConnection, queue: DispatchQueue) {
        self.connection = connection
        self.queue = queue
        address = ControlLines.host(of: connection.endpoint)
    }

    var network: BridgeNetwork {
        guard let path = connection.currentPath else { return .none }
        let local = path.localEndpoint.map(ControlLines.host(of:))
        return BridgeNetwork.classify(
            localAddress: local, isWired: path.usesInterfaceType(.wiredEthernet))
    }

    func start(
        receive: @escaping @MainActor (ControlMessage) -> Void,
        closed: @escaping @MainActor () -> Void
    ) {
        self.receive = receive
        self.closed = closed
        connection.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed, .cancelled: Task { @MainActor in self?.finish() }
            default: break
            }
        }
        connection.start(queue: queue)
        read()
    }

    func send(_ message: ControlMessage) {
        guard let data = try? message.encoded() else { return }
        connection.send(content: data, completion: .contentProcessed { _ in })
    }

    func close() {
        connection.cancel()
    }

    private func read() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 16 * 1024) {
            [weak self] data, _, isComplete, error in
            Task { @MainActor in
                self?.received(data, ended: isComplete || error != nil)
            }
        }
    }

    private func received(_ data: Data?, ended: Bool) {
        if let data { buffer.append(data) }
        for line in ControlLines.split(&buffer) {
            guard let message = try? ControlMessage.decode(line: line) else { continue }
            receive?(message)
        }
        guard !ended, buffer.count <= ControlLines.limit else {
            close()
            finish()
            return
        }
        read()
    }

    private func finish() {
        let closed = closed
        self.closed = nil
        receive = nil
        closed?()
    }
}
