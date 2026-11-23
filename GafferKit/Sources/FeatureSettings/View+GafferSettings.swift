import FeatureCore
import GafferDesignSystem
import SwiftUI

extension View {
    public func gafferSettings(_ settings: SettingsModel) -> some View {
        modifier(AppearanceModifier()).environment(settings)
    }
}

private struct AppearanceModifier: ViewModifier {
    @Environment(SettingsModel.self) private var settings

    func body(content: Content) -> some View {
        content
            .appTint(RetroColor.color(for: settings.tint))
            .environment(\.locale, settings.locale)
            .onChange(of: settings.appearance, initial: true) { settings.appearance.apply() }
            .onChange(of: settings.tint, initial: true) {
                Appearance.applyTint(RetroColor.color(for: settings.tint))
            }
    }
}
