import FeatureCore
import GafferDesignSystem
import SwiftUI

struct PermissionGuides: ViewModifier {
    @Environment(CameraModel.self) private var model

    func body(content: Content) -> some View {
        content.sheet(item: Binding(get: { model.pendingGuide }, set: { _ in })) { guide in
            PermissionGuideSheet(guide: guide)
                .environment(model)
        }
    }
}

private struct PermissionGuideSheet: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTint) private var tint
    let guide: PermissionGuide

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Continue") {
                Task { await model.continueGuide() }
            }
        ) {
            GuidePage(verbatim: guide.title, message: guide.message) {
                SymbolBadge(
                    guide.symbol, color: guide == .location ? .info : tint, size: .medallion
                )
                .symbolEffect(.breathe, isActive: !reduceMotion)
            }
        }
        .interactiveDismissDisabled()
    }
}

extension View {
    func permissionGuides() -> some View {
        modifier(PermissionGuides())
    }
}
