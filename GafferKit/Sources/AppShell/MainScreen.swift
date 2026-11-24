import FeatureCore
import FeatureGuides
import SwiftUI

public struct MainScreen: View {
    @Environment(SessionModel.self) private var session
    @Environment(GafferNavigation.self) private var navigation
    @Environment(LaunchProgress.self) private var launch
    public init() {}

    public var body: some View {
        @Bindable var navigation = navigation
        RootScreen()
            .overlay {
                if !launch.isDismissed {
                    SplashScreen(progress: launch.fraction, status: launch.status)
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.4), value: launch.isDismissed)
            .sheet(item: $navigation.guide) { GuideScreen($0) }
            .environment(\.showGuide, ShowGuideAction { navigation.guide = $0 })
            .onChange(of: session.generation, initial: true) { launch.finish(.content) }
            .task(id: launch.isComplete) {
                try? await Task.sleep(for: launch.isComplete ? .milliseconds(600) : .seconds(8))
                launch.dismiss()
            }
            .modifier(DeepLinks())
            .modifier(UpdateRecommendation())
    }
}

private struct RootScreen: View {
    var body: some View {
        #if os(iOS)
            CameraRoot()
        #elseif os(macOS)
            SettingsWindowRoot()
        #else
            SettingsStackRoot()
        #endif
    }
}
