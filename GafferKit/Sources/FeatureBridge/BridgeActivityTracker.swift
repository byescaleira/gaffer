import Foundation
import GafferDomain

#if canImport(ActivityKit) && os(iOS)
    import ActivityKit
#endif

@MainActor
public protocol BridgeActivityTracking: AnyObject {
    func start(_ state: BridgeActivityState) -> Bool
    func update(_ state: BridgeActivityState)
    func finish(_ state: BridgeActivityState)
    func end()
}

@MainActor
public final class NoBridgeActivity: BridgeActivityTracking {
    public init() {}
    public func start(_ state: BridgeActivityState) -> Bool { false }
    public func update(_ state: BridgeActivityState) {}
    public func finish(_ state: BridgeActivityState) {}
    public func end() {}
}

#if canImport(ActivityKit) && os(iOS)
    @MainActor
    public final class SystemBridgeActivityTracker: BridgeActivityTracking {
        private var activity: Activity<BridgeActivityAttributes>?

        public init() {}

        public func start(_ state: BridgeActivityState) -> Bool {
            endAll()
            guard ActivityAuthorizationInfo().areActivitiesEnabled else { return false }
            activity = try? Activity.request(
                attributes: BridgeActivityAttributes(),
                content: ActivityContent(state: state, staleDate: nil), pushType: nil)
            return activity != nil
        }

        public func update(_ state: BridgeActivityState) {
            guard let activity else { return }
            nonisolated(unsafe) let running = activity
            Task { await running.update(ActivityContent(state: state, staleDate: nil)) }
        }

        public func finish(_ state: BridgeActivityState) {
            guard let activity else { return }
            self.activity = nil
            nonisolated(unsafe) let ending = activity
            Task {
                await ending.end(
                    ActivityContent(state: state, staleDate: nil), dismissalPolicy: .default)
            }
        }

        public func end() {
            activity = nil
            endAll()
        }

        private func endAll() {
            for running in Activity<BridgeActivityAttributes>.activities {
                nonisolated(unsafe) let ending = running
                Task { await ending.end(nil, dismissalPolicy: .immediate) }
            }
        }
    }
#endif
