import Foundation

public enum RecordingDestination: String, Codable, Sendable {
    case externalSSD
    case iPhone
}

public struct StorageStatus: Equatable, Sendable {
    public static let lowSpaceMinutes = 10
    public static let noSpaceMinutes = 1
    public static let reserveBytes: Int64 = 1_000_000_000

    public let destination: RecordingDestination
    public let freeBytes: Int64

    public init(destination: RecordingDestination, freeBytes: Int64) {
        self.destination = destination
        self.freeBytes = freeBytes
    }

    public func minutesLeft(profile: RecordingProfile) -> Int {
        guard freeBytes > 0, profile.bytesPerSecond > 0 else { return 0 }
        return Int((Double(freeBytes) / profile.bytesPerSecond / 60).rounded(.down))
    }

    public var maximumFileSize: Int64 { max(0, freeBytes - Self.reserveBytes) }
}
