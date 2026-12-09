import FeatureCore
import GafferDomain
import SwiftUI

#if os(iOS)
    import FeatureBridge
#endif

@MainActor
public struct GafferWindow {
    public let session: SessionModel
    public let navigation: GafferNavigation
    #if os(iOS)
        let bridge: BridgeModel
    #endif

    public init(provider: any RepositoryProvider) {
        session = SessionModel(repositories: provider.repositories)
        navigation = GafferNavigation()
        #if os(iOS)
            bridge = BridgeDevice.model()
        #endif
    }
}

extension View {
    public func gafferWindow(_ window: GafferWindow) -> some View {
        environment(window.session)
            .environment(window.navigation)
            #if os(iOS)
                .environment(window.bridge)
            #endif
    }
}
