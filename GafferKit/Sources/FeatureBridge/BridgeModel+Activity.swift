import Foundation
import GafferDomain

extension BridgeModel {
    var currentActivityState: BridgeActivityState {
        BridgeActivityState(
            macName: mac?.name, bytesPerSecond: meter.bytesPerSecond,
            bytesTransferred: meter.bytesTransferred, isStopped: false)
    }

    func startActivity() {
        let state = currentActivityState
        if environment.activity.start(state) { activityState = state }
    }

    func pushActivity(force: Bool) {
        guard let last = activityState else { return }
        let state = currentActivityState
        guard force || isActivityPending || state != last else { return }
        let now = environment.now()
        if let pushed = lastActivityPush, now.timeIntervalSince(pushed) < Self.activityInterval {
            isActivityPending = true
            return
        }
        environment.activity.update(state)
        activityState = state
        lastActivityPush = now
        isActivityPending = false
    }

    func finishActivity(_ state: BridgeActivityState, keepsShowing: Bool) {
        if keepsShowing { environment.activity.finish(state) } else { environment.activity.end() }
        activityState = nil
        lastActivityPush = nil
        isActivityPending = false
    }
}
