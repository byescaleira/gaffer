import FeatureCamera
import FeatureCore
import FeatureSettings
import SwiftUI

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
