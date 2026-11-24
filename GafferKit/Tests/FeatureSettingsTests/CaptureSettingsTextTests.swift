import FeatureCore
import FeatureSettings
import Foundation
import GafferDomain
import Testing

@MainActor
struct CaptureSettingsTextTests {
    static func settings() throws -> CaptureSettings {
        CaptureSettings(
            defaults: try #require(UserDefaults(suiteName: "text-\(UUID().uuidString)")))
    }

    @Test func showsTheDefaultsForFiftyHertz() throws {
        let text = CaptureSettingsText(
            settings: try Self.settings(), mains: .hz50, source: .location)
        #expect(text.codec == "ProRes 422 HQ")
        #expect(text.frameRate == "25 fps")
        #expect(text.slowMotion == "50 fps")
        #expect(text.mainsValue == "Automatic · 50 Hz")
        #expect(text.mainsFooter == "Now: 50 Hz. Shutter 1/50 at 25 fps, 1/100 in slow motion.")
    }

    @Test func explainsTheTimeZoneFallback() throws {
        let text = CaptureSettingsText(
            settings: try Self.settings(), mains: .hz60, source: .timeZone)
        #expect(
            text.mainsFooter.hasPrefix("Now: 60 Hz. Shutter 1/60 at 30 fps, 1/120 in slow motion."))
        #expect(text.mainsFooter.hasSuffix("Allow location in Settings for the exact grid."))
    }

    @Test func manualChoiceWins() throws {
        let settings = try Self.settings()
        settings.manualMains = .hz60
        let text = CaptureSettingsText(settings: settings, mains: .hz50, source: .timeZone)
        #expect(text.mainsValue == "60 Hz")
        #expect(text.frameRate == "30 fps")
        #expect(!text.mainsFooter.contains("time zone"))
    }
}
