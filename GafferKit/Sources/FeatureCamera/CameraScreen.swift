import FeatureCore
import GafferDesignSystem
import QuickLook
import SwiftUI

#if os(iOS)
    import UIKit
#endif

public struct CameraScreen: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.openURL) private var openURL
    private let onSettings: () -> Void

    public init(onSettings: @escaping () -> Void = {}) {
        self.onSettings = onSettings
    }

    public var body: some View {
        @Bindable var model = model
        Group {
            switch model.phase {
            case .unavailable(let reason):
                CameraUnavailableView(reason: reason)
            default:
                CameraStage(onSettings: onSettings)
            }
        }
        .task { await model.start() }
        .task(id: model.configuration) { await model.applyProfile() }
        .onDisappear { Task { await model.stop() } }
        .onChange(of: model.settingsRequests) { openSystemSettings() }
        .permissionGuides()
        .quickLookPreview($model.previewedTake)
    }

    private func openSystemSettings() {
        #if os(iOS)
            guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
            openURL(url)
        #endif
    }
}
