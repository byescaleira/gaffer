import FeatureCore
import GafferDomain
import SwiftUI

#if os(iOS)
    import FeatureBridge
    import FeatureCamera
#endif

@MainActor
public struct GafferWindow {
    public let session: SessionModel
    public let navigation: GafferNavigation
    public let capture: CaptureSettings
    #if os(iOS)
        let camera: CameraModel
        let takeActivity: TakeActivity
        let bridge: BridgeModel
    #endif

    public init(provider: any RepositoryProvider, capture: CaptureSettings = CaptureSettings()) {
        session = SessionModel(repositories: provider.repositories)
        navigation = GafferNavigation()
        self.capture = capture
        #if os(iOS)
            let engine = CameraDevice.engine()
            let takeActivity = TakeActivity()
            self.takeActivity = takeActivity
            camera = CameraModel(
                engine: engine, settings: capture,
                context: CameraDevice.context(takeActivity: takeActivity))
            bridge = BridgeDevice.model(engine: engine, takeActivity: takeActivity)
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
                .environment(window.takeActivity)
                .environment(window.bridge)
            #endif
    }
}
