import FeatureCore
import Foundation
import GafferDomain
import Testing

@MainActor
struct CaptureSettingsTests {
    @Test func startsWithTheDefaultsOfTheGrid() throws {
        let defaults = try #require(UserDefaults(suiteName: "capture-\(UUID().uuidString)"))
        let settings = CaptureSettings(defaults: defaults)
        #expect(settings.codec == .hq)
        #expect(settings.profile(for: .hz50).frameRate == .fps25)
        #expect(settings.profile(for: .hz60).frameRate == .fps30)
        #expect(settings.manualMains == nil)
    }

    @Test func keepsTheChoicesAcrossLaunches() throws {
        let suite = "capture-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let settings = CaptureSettings(defaults: defaults)
        settings.codec = .standard
        settings.frameRate = .fps24
        settings.slowMotion = true
        settings.manualMains = .hz60
        let reopened = CaptureSettings(defaults: defaults)
        #expect(reopened.codec == .standard)
        #expect(reopened.profile(for: .hz50).framesPerSecond == 48)
        #expect(reopened.manualMains == .hz60)
        reopened.frameRate = nil
        #expect(CaptureSettings(defaults: defaults).frameRate == nil)
    }
}
