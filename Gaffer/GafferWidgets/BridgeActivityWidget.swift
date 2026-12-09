import ActivityKit
import AppIntents
import GafferDesignSystem
import GafferDomain
import SwiftUI
import WidgetKit

struct BridgeActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BridgeActivityAttributes.self) { context in
            BridgeLockScreen(state: context.state)
                .activitySystemActionForegroundColor(.primary)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: .spaceS) {
                        BridgeIcon(size: .compact)
                        Text("Mac bridge")
                            .font(.caption.weight(.semibold))
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    BridgeSpeed(state: context.state)
                        .font(.emphasis(.title3))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    BridgeFooter(state: context.state)
                }
            } compactLeading: {
                BridgeIcon(size: .compact)
            } compactTrailing: {
                BridgeSpeed(state: context.state)
                    .font(.caption2.weight(.semibold))
            } minimal: {
                BridgeIcon(size: .compact)
                    .accessibilityLabel(Text("Mac bridge"))
            }
            .keylineTint(Color.enxameTint)
        }
    }
}

private struct BridgeLockScreen: View {
    let state: BridgeActivityState

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceM) {
            HStack(alignment: .top, spacing: .spaceS) {
                BridgeIcon(size: .regular)
                VStack(alignment: .leading, spacing: .spaceHairline) {
                    Text("Mac bridge")
                        .font(.caption.weight(.semibold))
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                    BridgeMacLine(state: state)
                        .font(.headline)
                        .lineLimit(2)
                }
                Spacer(minLength: .spaceS)
                BridgeSpeed(state: state)
                    .font(.emphasis(.title2))
            }
            .accessibilityElement(children: .combine)
            BridgeFooter(state: state)
        }
        .padding(.spaceL)
    }
}

private struct BridgeMacLine: View {
    let state: BridgeActivityState

    var body: some View {
        if state.isStopped {
            Text("The bridge stopped. Turn it on again.")
        } else if let mac = state.macName {
            Text(verbatim: mac)
        } else {
            Text("Looking for your Mac")
        }
    }
}

private struct BridgeSpeed: View {
    let state: BridgeActivityState

    var body: some View {
        if !state.isStopped {
            Text(verbatim: BridgeActivityText.speed(state.bytesPerSecond))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

private struct BridgeFooter: View {
    let state: BridgeActivityState

    var body: some View {
        HStack {
            Text("\(BridgeActivityText.total(state.bytesTransferred)) total")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Spacer(minLength: .spaceS)
            if !state.isStopped {
                Button(intent: StopBridgeIntent()) {
                    Text("Stop")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .tint(.negative)
            }
        }
    }
}

private struct BridgeIcon: View {
    enum Size {
        case compact
        case regular

        var side: CGFloat { self == .compact ? .spaceXL : .space2XL }
    }

    let size: Size

    var body: some View {
        Image(systemName: "externaldrive.badge.wifi")
            .font(size == .compact ? .caption2 : .subheadline)
            .foregroundStyle(Color.white)
            .frame(width: size.side, height: size.side)
            .background(Color.enxameTint, in: .rect(cornerRadius: .radiusS))
            .accessibilityHidden(true)
    }
}
