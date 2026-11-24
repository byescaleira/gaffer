import FeatureCore
import Foundation
import GafferDomain

@MainActor
public struct CaptureSettingsText {
    let settings: CaptureSettings
    let mains: MainsFrequency
    let source: MainsSource

    public init(settings: CaptureSettings, mains: MainsFrequency, source: MainsSource) {
        self.settings = settings
        self.mains = mains
        self.source = source
    }

    private var effectiveMains: MainsFrequency { settings.manualMains ?? mains }

    private var profile: RecordingProfile { settings.profile(for: effectiveMains) }

    public var codec: String { Self.name(of: settings.codec) }

    public var colorSpace: String { String(appLocalized: "Apple Log 2") }

    public var frameRate: String { Self.name(of: profile.frameRate) }

    public var slowMotion: String {
        String(appLocalized: "\(profile.frameRate.slowMotionFramesPerSecond) fps")
    }

    public var mainsValue: String {
        guard settings.manualMains == nil else { return Self.name(of: effectiveMains) }
        return String(appLocalized: "Automatic · \(effectiveMains.hertz) Hz")
    }

    public var click: String { String(appLocalized: "Record and stop") }

    public var lightPress: String { String(appLocalized: "Focal length") }

    public var recordingFooter: String {
        String(
            appLocalized:
                "The original is always Apple Log 2. In 4K at 25 fps, ProRes HQ uses about 4.4 GB per minute."
        )
    }

    public var slowMotionNeedsSSD: String {
        String(appLocalized: "Slow motion in ProRes needs the SSD.")
    }

    public var mainsFooter: String {
        let base = ShutterRule.denominator(
            mains: effectiveMains, frameRate: profile.frameRate, slowMotion: false)
        let slow = ShutterRule.denominator(
            mains: effectiveMains, frameRate: profile.frameRate, slowMotion: true)
        let now = String(
            appLocalized:
                "Now: \(effectiveMains.hertz) Hz. Shutter 1/\(base) at \(profile.frameRate.framesPerSecond) fps, 1/\(slow) in slow motion."
        )
        guard settings.manualMains == nil, source == .timeZone else { return now }
        return now + " "
            + String(
                appLocalized: "Using your time zone. Allow location in Settings for the exact grid."
            )
    }

    public static func name(of codec: ProResCodec) -> String {
        switch codec {
        case .hq: String(appLocalized: "ProRes 422 HQ")
        case .standard: String(appLocalized: "ProRes 422")
        case .lt: String(appLocalized: "ProRes 422 LT")
        }
    }

    public static func name(of rate: FrameRate) -> String {
        String(appLocalized: "\(rate.framesPerSecond) fps")
    }

    public static func name(of frequency: MainsFrequency) -> String {
        String(appLocalized: "\(frequency.hertz) Hz")
    }

    public static func automaticFrameRate(for mains: MainsFrequency) -> String {
        String(appLocalized: "Automatic · \(FrameRate.standard(for: mains).framesPerSecond) fps")
    }
}
