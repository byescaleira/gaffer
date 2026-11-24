#if os(iOS)
    import FeatureCamera
    import FeatureCore
    import FeatureGuides
    import FeatureSettings
    import SwiftUI

    struct CameraRoot: View {
        @Environment(CameraModel.self) private var model
        @Environment(GafferNavigation.self) private var navigation

        var body: some View {
            @Bindable var navigation = navigation
            CameraScreen(onSettings: { navigation.openSettings() })
                .sheet(isPresented: $navigation.isShowingSettings, onDismiss: applyProfile) {
                    CameraSettingsSheet()
                }
                .onChange(of: navigation.isShowingSettings) {
                    if navigation.isShowingSettings, model.isLocked { navigation.closeSettings() }
                }
        }

        private func applyProfile() {
            Task { await model.applyProfile() }
        }
    }

    private struct CameraSettingsSheet: View {
        @Environment(CameraModel.self) private var model
        @Environment(\.dismiss) private var dismiss
        @State private var guide: Guide?

        var body: some View {
            NavigationStack {
                SettingsScreen {
                    CaptureSettingsSections(
                        mains: model.mains.frequency, source: model.mains.source,
                        slowMotionAvailable: model.isSlowMotionAvailable)
                    BridgeSettingsSection()
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done", systemImage: "checkmark") { dismiss() }
                    }
                }
            }
            .sheet(item: $guide) { GuideScreen($0) }
            .environment(\.showGuide, ShowGuideAction { guide = $0 })
        }
    }
#endif
