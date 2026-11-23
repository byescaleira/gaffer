import FeatureCore
import GafferDomain
import SwiftUI

@MainActor
public struct GafferWindow {
    public let session: SessionModel
    public let navigation: GafferNavigation

    public init(provider: any RepositoryProvider) {
        session = SessionModel(repositories: provider.repositories)
        navigation = GafferNavigation()
    }
}

extension View {
    public func gafferWindow(_ window: GafferWindow) -> some View {
        environment(window.session)
            .environment(window.navigation)
    }
}
