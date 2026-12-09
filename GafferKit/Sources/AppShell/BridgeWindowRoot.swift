#if os(macOS)
    import FeatureBridgeMac
    import FeatureCore
    import SwiftUI

    struct BridgeWindowRoot: View {
        @Environment(GafferNavigation.self) private var navigation
        @Environment(\.openSettings) private var openSettings

        var body: some View {
            MacBridgeWindow()
                .onChange(of: navigation.isShowingSettings, initial: true) {
                    guard navigation.isShowingSettings else { return }
                    navigation.closeSettings()
                    openSettings()
                }
        }
    }
#endif
