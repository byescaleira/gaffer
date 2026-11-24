import FeatureCore
import GafferDesignSystem
import SwiftUI

struct CameraBand: View {
    @Environment(CameraModel.self) private var model
    let isNarrow: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: isNarrow ? .spaceS : .spaceM) {
            if let content = model.noticeContent {
                NoticeBanner(content: content, isNarrow: isNarrow)
                if !isNarrow { ReadoutsRow(isNarrow: false) }
            } else {
                ChipLine(isNarrow: isNarrow)
                ReadoutsRow(isNarrow: isNarrow)
                MeterView()
                HistogramView()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .opacity(model.isWaiting ? 0 : 1)
        .accessibilityHidden(model.isWaiting)
    }
}

private struct ChipLine: View {
    @Environment(CameraModel.self) private var model
    let isNarrow: Bool

    var body: some View {
        FlowLayout(spacing: .spaceS) {
            ForEach(model.chips) { chip in
                CameraChipView(chip: chip)
            }
            if let caption = model.bandCaption, !isNarrow {
                Text(caption)
                    .font(.emphasis(.headline))
                    .lineLimit(1)
            }
        }
    }
}

private struct CameraChipView: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTint) private var tint
    let chip: CameraChip

    var body: some View {
        Group {
            if chip.kind == .exposure, model.isRecording {
                TimelineView(.periodic(from: model.takeStartedAt ?? .now, by: 1)) { context in
                    Chip(
                        model.recordingChipText(at: context.date),
                        color: chip.tone.color(tint: tint))
                }
            } else if chip.pulses, !reduceMotion {
                Chip(chip.text, color: chip.tone.color(tint: tint))
                    .phaseAnimator([1, Double.opacitySoft]) { content, opacity in
                        content.opacity(opacity)
                    } animation: { _ in
                        .easeInOut(duration: 0.6)
                    }
            } else {
                Chip(chip.text, color: chip.tone.color(tint: tint))
            }
        }
        .accessibilityLabel(chip.text)
    }
}

private struct ReadoutsRow: View {
    @Environment(CameraModel.self) private var model
    let isNarrow: Bool

    var body: some View {
        let layout =
            isNarrow
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: .spaceXS))
            : AnyLayout(HStackLayout(alignment: .top, spacing: .spaceM))
        layout {
            ForEach(model.readouts) { readout in
                ReadoutCell(readout: readout, isNarrow: isNarrow)
                    .frame(maxWidth: isNarrow ? nil : .infinity, alignment: .leading)
            }
        }
    }
}

private struct ReadoutCell: View {
    let readout: Readout
    let isNarrow: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: .spaceHairline) {
            HStack(spacing: .space2XS) {
                Text(readout.label)
                if readout.isLocked {
                    Image(systemName: "lock")
                }
            }
            .font(.caption2.weight(.bold))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            Text(readout.value)
                .font(isNarrow ? .amountRow : .amountTitle)
                .monospacedDigit()
                .foregroundStyle(readout.isHighlighted ? Color.info : Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(readout.accessibilityLabel)
        .accessibilityValue(readout.accessibilityValue)
    }
}

private struct NoticeBanner: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.appTint) private var tint
    let content: NoticeContent
    let isNarrow: Bool

    var body: some View {
        HStack(alignment: .top, spacing: .spaceM) {
            if !isNarrow {
                SymbolBadge(content.symbol, color: content.tone.color(tint: tint), size: .badgeM)
            }
            VStack(alignment: .leading, spacing: .space2XS) {
                Label(content.title, systemImage: content.symbol)
                    .labelStyle(BannerTitleStyle(showsIcon: isNarrow))
                    .font(.rowTitle)
                    .foregroundStyle(isNarrow ? content.tone.color(tint: tint) : Color.primary)
                Text(content.message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let action = content.action, let title = content.actionTitle {
                    Button(title) {
                        Task { await model.perform(noticeAction: action) }
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .font(.buttonLabel)
                    .padding(.top, .space2XS)
                }
            }
        }
        .padding(isNarrow ? 0 : .spaceM)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isNarrow ? Color.clear : Color.subtleFill, in: .rect(cornerRadius: .radiusM))
        .accessibilityElement(children: .contain)
    }
}

private struct BannerTitleStyle: LabelStyle {
    let showsIcon: Bool

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: .spaceXS) {
            if showsIcon { configuration.icon }
            configuration.title
        }
    }
}
