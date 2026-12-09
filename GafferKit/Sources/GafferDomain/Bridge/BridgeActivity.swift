import Foundation

public struct BridgeActivityState: Codable, Hashable, Sendable {
    public let macName: String?
    public let bytesPerSecond: Double
    public let bytesTransferred: Int64
    public let isStopped: Bool

    public init(macName: String?, bytesPerSecond: Double, bytesTransferred: Int64, isStopped: Bool)
    {
        self.macName = macName
        self.bytesPerSecond = bytesPerSecond
        self.bytesTransferred = bytesTransferred
        self.isStopped = isStopped
    }
}

public enum BridgeActivityText {
    public static let bytesPerMegabyte = 1_000_000.0

    public static func megabytesPerSecond(_ bytesPerSecond: Double) -> Int {
        guard bytesPerSecond.isFinite, bytesPerSecond > 0 else { return 0 }
        return Int((bytesPerSecond / bytesPerMegabyte).rounded())
    }

    public static func speed(_ bytesPerSecond: Double) -> String {
        "\(megabytesPerSecond(bytesPerSecond)) MB/s"
    }

    public static func total(_ bytes: Int64) -> String {
        max(bytes, 0).formatted(.byteCount(style: .file))
    }
}

@MainActor
public enum BridgeStopping {
    public static var stop: (@MainActor () async -> Void)?
}

#if canImport(ActivityKit) && os(iOS)
    import ActivityKit

    public struct BridgeActivityAttributes: ActivityAttributes {
        public typealias ContentState = BridgeActivityState

        public init() {}
    }
#endif

#if canImport(AppIntents) && os(iOS)
    import AppIntents

    public struct GafferBridgeIntents: AppIntentsPackage {}

    public struct StopBridgeIntent: LiveActivityIntent {
        public static let title: LocalizedStringResource = "Stop the Mac bridge"
        public static let description = IntentDescription("Stops serving the SSD to the Mac.")
        public static let isDiscoverable = false

        public init() {}

        @MainActor
        public func perform() async throws -> some IntentResult {
            await BridgeStopping.stop?()
            return .result()
        }
    }
#endif
