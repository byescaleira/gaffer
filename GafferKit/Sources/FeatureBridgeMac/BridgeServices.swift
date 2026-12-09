#if os(macOS)
    import Foundation
    import GafferDomain

    public struct DiscoveredIPhone: Identifiable, Hashable, Sendable {
        public let id: String
        public let name: String

        public init(id: String, name: String) {
            self.id = id
            self.name = name
        }
    }

    public protocol BridgeLink: AnyObject, Sendable {
        var host: String { get }
        var messages: AsyncThrowingStream<ControlMessage, any Error> { get }
        func send(_ message: ControlMessage) async throws
        func close()
    }

    public protocol BridgeNetwork: Sendable {
        func browse() -> AsyncStream<[DiscoveredIPhone]>
        func connect(to iPhone: DiscoveredIPhone) async throws -> any BridgeLink
    }

    public struct CommandResult: Equatable, Sendable {
        public let status: Int32

        public init(status: Int32) {
            self.status = status
        }

        public var succeeded: Bool { status == 0 }
    }

    public protocol CommandRunner: Sendable {
        func run(_ command: ShellCommand) async -> CommandResult
    }

    public struct VolumeSpace: Equatable, Sendable {
        public let total: Int64
        public let available: Int64

        public init(total: Int64, available: Int64) {
            self.total = total
            self.available = available
        }

        public var usedFraction: Double {
            total > 0 ? Double(total - available) / Double(total) : 0
        }
    }

    public protocol VolumeInspector: Sendable {
        func space(at url: URL) async -> VolumeSpace?
        func importantAvailable(at url: URL) async -> Int64?
        func isMounted(at url: URL) async -> Bool
    }

    public protocol SpeedProbe: Sendable {
        func bytesPerSecond(reading file: URL) async -> Double?
    }

    @MainActor
    public protocol BridgeWorkspace {
        func open(_ url: URL)
        func copy(_ text: String)
        func quit()
    }
#endif
