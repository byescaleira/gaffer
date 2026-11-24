#if os(macOS)
    import Foundation
    import GafferDomain
    import Network

    final class NetworkBridgeLink: BridgeLink {
        typealias Stream = AsyncThrowingStream<ControlMessage, any Error>

        let host: String
        let messages: Stream
        private let connection: NWConnection
        private let continuation: Stream.Continuation

        private init(
            host: String, connection: NWConnection, messages: Stream,
            continuation: Stream.Continuation
        ) {
            self.host = host
            self.connection = connection
            self.messages = messages
            self.continuation = continuation
        }

        static func open(_ endpoint: NWEndpoint, queue: DispatchQueue) async throws
            -> NetworkBridgeLink
        {
            let parameters = NWParameters.tcp
            if let internet = parameters.defaultProtocolStack.internetProtocol
                as? NWProtocolIP.Options
            {
                internet.version = .v4
            }
            let connection = NWConnection(to: endpoint, using: parameters)
            let (messages, continuation) = Stream.makeStream()
            let host = try await withTaskCancellationHandler {
                try await ready(connection, queue: queue, continuation: continuation)
            } onCancel: {
                connection.cancel()
            }
            guard BridgeHost.isAcceptable(host) else {
                connection.cancel()
                throw BridgeNetworkError.noIPv4Address
            }
            let link = NetworkBridgeLink(
                host: host, connection: connection, messages: messages,
                continuation: continuation)
            link.receive(ControlLineBuffer())
            return link
        }

        func send(_ message: ControlMessage) async throws {
            let data = try message.encoded()
            try await withCheckedThrowingContinuation {
                (sent: CheckedContinuation<Void, any Error>) in
                connection.send(
                    content: data,
                    completion: .contentProcessed { error in
                        if let error { sent.resume(throwing: error) } else { sent.resume() }
                    })
            }
        }

        func close() {
            continuation.finish()
            connection.cancel()
        }

        private func receive(_ buffer: ControlLineBuffer) {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
                [weak self] data, _, isComplete, error in
                guard let self else { return }
                var buffer = buffer
                if let data, !data.isEmpty {
                    do {
                        for message in try buffer.append(data) { continuation.yield(message) }
                    } catch {
                        continuation.finish(throwing: error)
                        connection.cancel()
                        return
                    }
                }
                if let error {
                    continuation.finish(throwing: error)
                } else if isComplete {
                    continuation.finish()
                } else {
                    receive(buffer)
                }
            }
        }

        private static func ready(
            _ connection: NWConnection, queue: DispatchQueue, continuation: Stream.Continuation
        ) async throws -> String {
            try await withCheckedThrowingContinuation {
                (opened: CheckedContinuation<String, any Error>) in
                let pending = Locked<CheckedContinuation<String, any Error>?>(opened)
                connection.stateUpdateHandler = { state in
                    switch state {
                    case .ready:
                        pending.withLock { $0.take() }?.resume(returning: host(of: connection))
                    case .failed(let error):
                        pending.withLock { $0.take() }?.resume(throwing: error)
                        continuation.finish(throwing: error)
                    case .waiting:
                        pending.withLock { $0.take() }?
                            .resume(throwing: BridgeNetworkError.unreachable)
                        connection.cancel()
                    case .cancelled:
                        pending.withLock { $0.take() }?.resume(throwing: CancellationError())
                        continuation.finish()
                    default:
                        break
                    }
                }
                connection.start(queue: queue)
            }
        }

        private static func host(of connection: NWConnection) -> String {
            guard case .hostPort(let host, _) = connection.currentPath?.remoteEndpoint else {
                return ""
            }
            switch host {
            case .ipv4(let address): return BridgeHost.sanitized("\(address)")
            case .name(let name, _): return BridgeHost.sanitized(name)
            default: return ""
            }
        }
    }
#endif
