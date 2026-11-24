import Testing

@testable import FeatureCore

@MainActor
struct NavigationTests {
    @Test func opensAndClosesSettings() {
        let navigation = GafferNavigation()
        navigation.openSettings()
        #expect(navigation.isShowingSettings)
        navigation.closeSettings()
        #expect(!navigation.isShowingSettings)
    }

    @Test func openingSettingsClosesTheGuide() {
        let navigation = GafferNavigation()
        navigation.guide = .tour
        navigation.openSettings()
        #expect(navigation.guide == nil)
        #expect(navigation.isShowingSettings)
    }
}
