import AppIntents
import GafferDomain
import SwiftUI
import WidgetKit

struct GafferWidgetIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] { [GafferBridgeIntents.self] }
}

@main
struct GafferWidgetsBundle: WidgetBundle {
    var body: some Widget {
        BridgeActivityWidget()
    }
}
