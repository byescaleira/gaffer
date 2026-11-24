import FeatureCamera
import FeatureCore
import FeatureSettings
import SwiftUI

#if os(macOS)
    struct SettingsWindowRoot: View {
        @Environment(GafferNavigation.self) private var navigation
        @Environment(\.openSettings) private var openSettings

        var body: some View {
            RecordsOnIPhoneView(onSettings: { openSettings() })
                .onChange(of: navigation.isShowingSettings, initial: true) {
                    guard navigation.isShowingSettings else { return }
                    navigation.closeSettings()
                    openSettings()
                }
        }
    }
#endif

struct SettingsStackRoot: View {
    @Environment(GafferNavigation.self) private var navigation

    var body: some View {
        @Bindable var navigation = navigation
        NavigationStack {
            RecordsOnIPhoneView(onSettings: { navigation.openSettings() })
                .navigationDestination(isPresented: $navigation.isShowingSettings) {
                    SettingsScreen()
                }
        }
    }
}
