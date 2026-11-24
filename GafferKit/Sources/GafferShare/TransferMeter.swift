import Synchronization

public final class TransferMeter: Sendable {
    private let total = Mutex<UInt64>(0)

    public init() {}

    public var bytes: UInt64 {
        total.withLock { $0 }
    }

    public func add(_ count: Int) {
        guard count > 0 else { return }
        total.withLock { $0 += UInt64(count) }
    }
}
