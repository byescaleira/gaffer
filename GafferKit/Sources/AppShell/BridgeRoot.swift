#if os(iOS)
    import FeatureBridge
    import FeatureCore
    import FeatureGuides
    import FeatureSettings
    import SwiftUI

    struct BridgeRoot: View {
        @Environment(GafferNavigation.self) private var navigation

        var body: some View {
            @Bindable var navigation = navigation
            NavigationStack {
                BridgeScreen()
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            Button("Settings", systemImage: "gearshape") {
                                navigation.openSettings()
                            }
                        }
                    }
                    .navigationDestination(isPresented: $navigation.isShowingSettings) {
                        SettingsScreen()
                    }
            }
        }
    }
#endif
