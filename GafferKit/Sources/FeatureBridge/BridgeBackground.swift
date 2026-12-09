import Foundation
import GafferDomain

#if os(iOS)
    import BackgroundTasks
#endif

@MainActor
public protocol BridgeBackgroundRunning: AnyObject {
    func begin(onExpire: @escaping @MainActor () -> Void) -> Bool
    func report(bytes: Int64, mac: String?)
    func end()
}

@MainActor
public final class ForegroundOnlyBridge: BridgeBackgroundRunning {
    public init() {}

    public func begin(onExpire: @escaping @MainActor () -> Void) -> Bool { false }
    public func report(bytes: Int64, mac: String?) {}
    public func end() {}
}

enum BridgeBackgroundText {
    static let megabyte: Int64 = 1 << 20

    static func subtitle(bytes: Int64, mac: String?) -> String {
        let total = BridgeActivityText.total(bytes)
        guard let mac else { return String(appLocalized: "Looking for your Mac. \(total) so far.") }
        return String(appLocalized: "\(total) with \(mac).")
    }

    static func units(bytes: Int64) -> (completed: Int64, total: Int64) {
        let completed = max(bytes, 0) / megabyte
        return (completed, completed + 1024)
    }
}

#if os(iOS)
    @MainActor
    public final class ContinuedBridgeSession: BridgeBackgroundRunning {
        public static let prefix = "com.byescaleira.gaffer.bridge"
        private var identifier: String?
        private var task: BGContinuedProcessingTask?
        private var lastBytes: Int64 = 0

        public init() {}

        public func begin(onExpire: @escaping @MainActor () -> Void) -> Bool {
            let identifier = "\(Self.prefix).\(UUID().uuidString.prefix(8))"
            let registered = BGTaskScheduler.shared.register(
                forTaskWithIdentifier: identifier, using: .main
            ) { [weak self] launched in
                guard let continued = launched as? BGContinuedProcessingTask else {
                    launched.setTaskCompleted(success: false)
                    return
                }
                MainActor.assumeIsolated { self?.started(continued, onExpire: onExpire) }
            }
            guard registered else { return false }
            let request = BGContinuedProcessingTaskRequest(
                identifier: identifier, title: String(appLocalized: "Serving the SSD to the Mac"),
                subtitle: BridgeBackgroundText.subtitle(bytes: 0, mac: nil))
            request.strategy = .fail
            do {
                try BGTaskScheduler.shared.submit(request)
            } catch {
                return false
            }
            self.identifier = identifier
            return true
        }

        public func report(bytes: Int64, mac: String?) {
            guard let task else { return }
            let units = BridgeBackgroundText.units(bytes: bytes)
            task.progress.totalUnitCount = units.total
            task.progress.completedUnitCount = units.completed
            guard bytes != lastBytes || lastBytes == 0 else { return }
            lastBytes = bytes
            task.updateTitle(
                task.title, subtitle: BridgeBackgroundText.subtitle(bytes: bytes, mac: mac))
        }

        public func end() {
            if let task {
                task.setTaskCompleted(success: true)
            } else if let identifier {
                BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
            }
            task = nil
            identifier = nil
            lastBytes = 0
        }

        private func started(
            _ continued: BGContinuedProcessingTask, onExpire: @escaping @MainActor () -> Void
        ) {
            task = continued
            continued.progress.totalUnitCount = BridgeBackgroundText.units(bytes: 0).total
            continued.expirationHandler = { [weak self] in
                Task { @MainActor in
                    self?.task = nil
                    self?.identifier = nil
                    continued.setTaskCompleted(success: false)
                    onExpire()
                }
            }
        }
    }
#endif
