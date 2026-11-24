#if os(macOS)
    import Foundation
    import GafferDomain
    import Network
    import Synchronization

    public enum BridgeNetworkError: Error, Equatable {
        case notFound
        case unreachable
        case noIPv4Address
    }

    final class Locked<Value: Sendable>: Sendable {
        private let mutex: Mutex<Value>

        init(_ value: Value) {
            mutex = Mutex(value)
        }

        func withLock<Result: Sendable>(_ body: (inout sending Value) -> sending Result)
            -> Result
        {
            mutex.withLock(body)
        }
    }

    public final class BonjourBridgeNetwork: BridgeNetwork {
        private let queue = DispatchQueue(label: "com.byescaleira.gaffer.bridge")
        private let endpoints = Locked<[String: NWEndpoint]>([:])

        public init() {}

        public func browse() -> AsyncStream<[DiscoveredIPhone]> {
            let (stream, continuation) = AsyncStream<[DiscoveredIPhone]>.makeStream()
            let browser = NWBrowser(
                for: .bonjour(type: BridgeConstants.bonjourType, domain: nil), using: .tcp)
            browser.browseResultsChangedHandler = { [endpoints] results, _ in
                let found = Self.services(in: results)
                endpoints.withLock { $0 = found }
                continuation.yield(
                    found.keys.sorted().map { DiscoveredIPhone(id: $0, name: $0) })
            }
            browser.stateUpdateHandler = { state in
                if case .failed = state { continuation.yield([]) }
            }
            continuation.onTermination = { _ in browser.cancel() }
            browser.start(queue: queue)
            return stream
        }

        public func connect(to iPhone: DiscoveredIPhone) async throws -> any BridgeLink {
            guard let endpoint = endpoints.withLock({ $0[iPhone.id] }) else {
                throw BridgeNetworkError.notFound
            }
            return try await NetworkBridgeLink.open(endpoint, queue: queue)
        }

        private static func services(in results: Set<NWBrowser.Result>) -> [String: NWEndpoint] {
            var found: [String: NWEndpoint] = [:]
            for result in results {
                if case .service(let name, _, _, _) = result.endpoint {
                    found[name] = result.endpoint
                }
            }
            return found
        }
    }
#endif
