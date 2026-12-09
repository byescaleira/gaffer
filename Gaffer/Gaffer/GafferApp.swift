import AppShell
import FeatureCore
import FeatureSettings
import GafferData
import Observation
import SwiftUI

#if os(macOS)
    import FeatureBridgeMac
#endif

@main
struct GafferApp: App {
    @State private var settings: SettingsModel
    @State private var bootstrap: GafferBootstrap
    #if os(macOS)
        @State private var bridge: MacBridgeModel
    #endif

    init() {
        #if DEBUG && !targetEnvironment(simulator)
            if CommandLine.arguments.contains("-GafferInitializeCloudSchema") {
                GafferDatabase.initializeCloudSchema()
            }
        #endif
        GafferAppearance.install()
        let settings = SettingsModel()
        _settings = State(initialValue: settings)
        _bootstrap = State(initialValue: GafferBootstrap())
        #if os(macOS)
            let bridge = MacBridgeModel.live()
            bridge.start()
            _bridge = State(initialValue: bridge)
        #endif
    }

    var body: some Scene {
        #if os(macOS)
            Window("Gaffer", id: MacBridgeModel.windowID) {
                root.environment(bridge)
            }
            .commands { MacBridgeCommands(model: bridge) }
            MenuBarExtra {
                MacBridgeMenu().environment(bridge)
            } label: {
                MacBridgeMenuLabel().environment(bridge)
            }
            Settings {
                GafferSettingsWindow()
                    .environment(bootstrap.update)
                    .featureFlags(bootstrap.flags)
                    .gafferSettings(settings)
            }
        #else
            WindowGroup { root }
        #endif
    }

    private var root: some View {
        GafferRootView()
            .environment(bootstrap)
            .environment(bootstrap.update)
            .featureFlags(bootstrap.flags)
            .gafferSettings(settings)
    }
}

@MainActor @Observable
private final class GafferBootstrap {
    private(set) var database: GafferDatabase?
    private(set) var error: String?
    let flags: FeatureFlags
    let update: AppUpdateModel
    let hold: UpdateHoldModel

    init() {
        #if targetEnvironment(simulator)
            flags = FeatureFlags()
            update = AppUpdateModel()
        #else
            flags = FeatureFlags(source: CloudKitFlagSource())
            update = AppUpdateModel(source: CloudKitAppReleaseSource())
        #endif
        hold = UpdateHoldModel(update: update)
    }

    func prepare() async {
        guard database == nil else { return }
        error = nil
        if update.isRequired {
            await update.refresh(force: true)
        } else {
            Task { await update.refresh() }
        }
        do {
            let database = try await GafferServices.shared.database(
                cloudSync: GafferServices.launchCloudSync && !update.isRequired)
            self.database = database
            Task { await flags.refresh() }
            await hold.attach([])
        } catch {
            self.error = error.localizedDescription
        }
    }
}

#if os(macOS)
    private struct GafferSettingsWindow: View {
        @Environment(AppUpdateModel.self) private var update

        var body: some View {
            if update.isRequired {
                UpdateRequiredScreen()
            } else {
                NavigationStack { SettingsScreen() }
            }
        }
    }
#endif

private struct GafferRootView: View {
    @Environment(GafferBootstrap.self) private var bootstrap
    @Environment(AppUpdateModel.self) private var update
    @Environment(\.scenePhase) private var scenePhase
    @State private var window: GafferWindow?
    @State private var launch = LaunchProgress()
    @State private var attempt = 0

    var body: some View {
        Group {
            if update.isRequired {
                UpdateRequiredScreen()
                    .transition(.opacity)
            } else if let window {
                MainScreen().gafferWindow(window).environment(launch)
            } else if let error = bootstrap.error {
                ContentUnavailableView {
                    Label(
                        "Couldn't open Gaffer",
                        systemImage: "externaldrive.badge.exclamationmark")
                } description: {
                    Text(error)
                } actions: {
                    Button("Try Again") { attempt += 1 }
                }
            } else {
                SplashScreen(progress: launch.fraction, status: launch.status)
            }
        }
        .animation(.easeOut(duration: 0.2), value: update.isRequired)
        .onChange(of: update.isRequired) {
            Task { await bootstrap.hold.apply() }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await update.refresh() } }
        }
        .task(id: attempt) {
            guard window == nil else { return }
            await bootstrap.prepare()
            guard !Task.isCancelled else { return }
            if let database = bootstrap.database {
                window = GafferWindow(provider: database)
                launch.finish(.database)
            }
        }
    }
}

#if os(iOS)
    import AppIntents
    import GafferDomain

    nonisolated struct GafferAppIntents: AppIntentsPackage {
        static var includedPackages: [any AppIntentsPackage.Type] { [GafferBridgeIntents.self] }
    }
#endif
