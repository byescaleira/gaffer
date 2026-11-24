import Observation

@MainActor @Observable
public final class GafferNavigation {
    public var isShowingSettings = false
    public var guide: Guide?

    public init() {}

    public func openSettings() {
        guide = nil
        isShowingSettings = true
    }

    public func closeSettings() {
        isShowingSettings = false
    }
}
