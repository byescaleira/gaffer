import Foundation
import GafferDomain
import Observation

@MainActor @Observable
public final class CaptureSettings {
    public enum Key {
        public static let codec = "capture.codec"
        public static let frameRate = "capture.frameRate"
        public static let slowMotion = "capture.slowMotion"
        public static let manualMains = "capture.manualMains"
    }

    @ObservationIgnored private let defaults: UserDefaults

    public var codec: ProResCodec {
        didSet { defaults.set(codec.rawValue, forKey: Key.codec) }
    }

    public var frameRate: FrameRate? {
        didSet { store(frameRate?.rawValue, forKey: Key.frameRate) }
    }

    public var slowMotion: Bool {
        didSet { defaults.set(slowMotion, forKey: Key.slowMotion) }
    }

    public var manualMains: MainsFrequency? {
        didSet { store(manualMains?.rawValue, forKey: Key.manualMains) }
    }

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        codec = defaults.string(forKey: Key.codec).flatMap(ProResCodec.init(rawValue:)) ?? .hq
        frameRate = (defaults.object(forKey: Key.frameRate) as? Int).flatMap(
            FrameRate.init(rawValue:))
        slowMotion = defaults.bool(forKey: Key.slowMotion)
        manualMains = (defaults.object(forKey: Key.manualMains) as? Int).flatMap(
            MainsFrequency.init(rawValue:))
    }

    public func profile(for mains: MainsFrequency) -> RecordingProfile {
        RecordingProfile(
            codec: codec, frameRate: frameRate ?? .standard(for: mains), slowMotion: slowMotion)
    }

    private func store(_ value: Int?, forKey key: String) {
        if let value {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}
