import FeatureCore
import GafferDesignSystem
import SwiftUI

public struct RecordsOnIPhoneView: View {
    @Environment(\.showGuide) private var showGuide
    private let onSettings: () -> Void

    public init(onSettings: @escaping () -> Void = {}) {
        self.onSettings = onSettings
    }

    public var body: some View {
        EmptyStateView(
            title: "Gaffer records on iPhone",
            description:
                "The camera, Apple Log 2 and the SSD live on iPhone 17 Pro or later. Here you read the guides and change the app settings.",
            actionTitle: "Open Settings", action: onSettings,
            secondaryTitle: "See guides", secondaryAction: { showGuide?(.tour) }
        ) {
            UnavailableExample(symbol: "iphone.gen3", color: .enxameTint)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.groupedBackground)
    }
}
