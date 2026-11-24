import FeatureCore
import GafferDomain
import SwiftUI

#if os(iOS)
    import FeatureCamera
#endif

@MainActor
public struct GafferWindow {
    public let session: SessionModel
    public let navigation: GafferNavigation
    public let capture: CaptureSettings
    #if os(iOS)
        let camera: CameraModel
    #endif

    public init(provider: any RepositoryProvider, capture: CaptureSettings = CaptureSettings()) {
        session = SessionModel(repositories: provider.repositories)
        navigation = GafferNavigation()
        self.capture = capture
        #if os(iOS)
            camera = CameraModel(
                engine: CameraDevice.engine(), settings: capture, context: CameraDevice.context())
        #endif
    }
}

extension View {
    public func gafferWindow(_ window: GafferWindow) -> some View {
        environment(window.session)
            .environment(window.navigation)
            .environment(window.capture)
            #if os(iOS)
                .environment(window.camera)
            #endif
    }
}
