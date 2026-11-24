import Observation

@MainActor @Observable
public final class TakeActivity {
    public internal(set) var isRecording = false

    public init() {}

    public func update(isRecording: Bool) {
        guard self.isRecording != isRecording else { return }
        self.isRecording = isRecording
    }
}
