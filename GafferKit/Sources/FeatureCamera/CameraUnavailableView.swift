import FeatureCore
import GafferDesignSystem
import SwiftUI

struct CameraUnavailableView: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.showGuide) private var showGuide
    let reason: CameraUnavailableReason

    var body: some View {
        Group {
            switch reason {
            case .cameraDenied:
                EmptyStateView(
                    title: "No camera access",
                    description: "Allow the camera for Gaffer in iPhone Settings.",
                    actionTitle: "Open iPhone Settings",
                    action: { Task { await model.perform(noticeAction: .openSettings) } },
                    secondaryTitle: "See guides", secondaryAction: { showGuide?(.tour) }
                ) {
                    UnavailableExample(symbol: "video.slash")
                }
            case .needsAppleLog2:
                EmptyStateView(
                    title: "Needs iPhone 17 Pro",
                    description:
                        "Gaffer records in Apple Log 2, available on iPhone 17 Pro or later.",
                    actionTitle: "See guides", action: { showGuide?(.tour) }
                ) {
                    UnavailableExample(symbol: "camera.aperture")
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.groupedBackground)
    }
}

struct UnavailableExample: View {
    let symbol: String
    var color: Color = .warning

    var body: some View {
        SymbolBadge(symbol, color: color, size: .badgeXL)
            .frame(maxWidth: .infinity)
    }
}
