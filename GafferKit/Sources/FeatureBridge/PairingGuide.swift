import FeatureCore
import GafferDesignSystem
import GafferDomain
import SwiftUI

struct PairingGuide: View {
    @Environment(BridgeModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GuideSheet(
            index: 0, count: 1,
            primary: GuideAction("Allow") { model.allowPairing() },
            secondary: GuideAction("Decline") { model.declinePairing() }
        ) {
            GuidePage(
                verbatim: String(appLocalized: "Allow this Mac?"), message: model.pairingMessage
            ) {
                SymbolBadge("desktopcomputer", color: .info, size: .badgeXL)
                    .symbolEffect(.breathe, isActive: !reduceMotion)
            } content: {
                VStack(spacing: .spaceS) {
                    Text(verbatim: BridgeModel.spacedCode(model.pairing?.code ?? ""))
                        .font(.emphasis(.largeTitle, weight: .bold))
                        .monospacedDigit()
                        .accessibilityLabel(Text(verbatim: model.pairingCodeSpoken))
                    Text(
                        "Only this Mac gets in. Any other Mac that tries is refused, and you see it here."
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                }
            }
        }
        .interactiveDismissDisabled()
    }
}

struct HotspotGuide: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GuideSheet(index: 0, count: 1, primary: GuideAction("Done") { dismiss() }) {
            GuidePage(
                title: "Use Personal Hotspot",
                message:
                    "Some networks keep devices apart. This iPhone's own hotspot always works, and it is the fastest path."
            ) {
                SymbolBadge("personalhotspot", color: .info, size: .badgeXL)
                    .symbolEffect(.breathe, isActive: !reduceMotion)
            } content: {
                GuideSteps([
                    GuideStep(
                        "personalhotspot", color: .info, title: "Turn on Personal Hotspot",
                        detail:
                            "On this iPhone, open Settings › Personal Hotspot and turn on Allow Others to Join."
                    ),
                    GuideStep(
                        "laptopcomputer", color: .positive, title: "Join it from the Mac",
                        detail:
                            "On the Mac, pick this iPhone in the Wi-Fi menu. Gaffer for Mac finds it in a few seconds."
                    ),
                ])
            }
        }
    }
}
