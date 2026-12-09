import Synchronization

public struct ShareMeter: Sendable, Equatable {
    public static let zero = ShareMeter(bytesRead: 0, bytesWritten: 0, bytesPerSecond: 0)

    public let bytesRead: Int64
    public let bytesWritten: Int64
    public let bytesPerSecond: Double

    public init(bytesRead: Int64, bytesWritten: Int64, bytesPerSecond: Double) {
        self.bytesRead = bytesRead
        self.bytesWritten = bytesWritten
        self.bytesPerSecond = bytesPerSecond
    }

    public var bytesTransferred: Int64 { bytesRead + bytesWritten }
}

public final class TransferMeter: Sendable {
    private struct Totals {
        var read: Int64 = 0
        var written: Int64 = 0
        var sampled: Int64 = 0
        var sampledAt: ContinuousClock.Instant
    }

    private let totals: Mutex<Totals>

    public init(now: ContinuousClock.Instant = .now) {
        totals = Mutex(Totals(sampledAt: now))
    }

    public var bytesRead: Int64 { totals.withLock { $0.read } }

    public var bytesWritten: Int64 { totals.withLock { $0.written } }

    public func addRead(_ count: Int) {
        guard count > 0 else { return }
        totals.withLock { $0.read += Int64(count) }
    }

    public func addWritten(_ count: Int) {
        guard count > 0 else { return }
        totals.withLock { $0.written += Int64(count) }
    }

    public func sample(at now: ContinuousClock.Instant = .now) -> ShareMeter {
        totals.withLock { totals in
            let transferred = totals.read + totals.written
            let elapsed = totals.sampledAt.duration(to: now).components
            let seconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
            let rate = seconds > 0 ? Double(transferred - totals.sampled) / seconds : 0
            totals.sampled = transferred
            totals.sampledAt = now
            return ShareMeter(
                bytesRead: totals.read, bytesWritten: totals.written, bytesPerSecond: rate)
        }
    }

    public func reset(at now: ContinuousClock.Instant = .now) {
        totals.withLock { $0 = Totals(sampledAt: now) }
    }
}
