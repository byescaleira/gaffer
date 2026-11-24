import GafferDesignSystem
import SwiftUI

struct CameraColumn: View {
    @Environment(CameraModel.self) private var model
    let axis: Axis
    let showsMode: Bool
    let onSettings: () -> Void

    var body: some View {
        if axis == .vertical {
            VStack(spacing: .spaceL) {
                if showsMode { ModeSwitch(axis: .vertical) }
                SettingsButton(action: onSettings)
                Spacer(minLength: .spaceM)
                LightButton()
                ShutterButton()
                LastTakeButton()
            }
        } else {
            HStack(spacing: .spaceM) {
                if showsMode { ModeSwitch(axis: .horizontal) }
                SettingsButton(action: onSettings)
                Spacer(minLength: .spaceS)
                ShutterButton()
                Spacer(minLength: .spaceS)
                LightButton()
                LastTakeButton()
            }
        }
    }
}

private struct ModeSwitch: View {
    @Environment(CameraModel.self) private var model
    let axis: Axis

    var body: some View {
        let layout =
            axis == .vertical
            ? AnyLayout(VStackLayout(spacing: .spaceHairline))
            : AnyLayout(HStackLayout(spacing: .spaceHairline))
        layout {
            ModeOption(title: "Video", isSelected: true)
            ModeOption(title: "Photo", isSelected: false)
                .disabled(true)
        }
        .padding(.space2XS)
        .background(Color.subtleFill, in: .capsule)
        .disabled(model.isLocked)
        .opacity(model.isLocked ? .opacitySoft : 1)
    }
}

private struct ModeOption: View {
    let title: LocalizedStringKey
    let isSelected: Bool

    var body: some View {
        Button {
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                .frame(minWidth: .badgeXL, minHeight: .rowHeight)
                .background(isSelected ? Color.subtleFill : Color.clear, in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct SettingsButton: View {
    @Environment(CameraModel.self) private var model
    let action: () -> Void

    var body: some View {
        Button("Settings", systemImage: "gearshape", action: action)
            .labelStyle(.iconOnly)
            .buttonBorderShape(.circle)
            .buttonStyle(.bordered)
            .controlSize(.large)
            .disabled(model.isLocked)
    }
}

private struct LightButton: View {
    var body: some View {
        VStack(spacing: .space2XS) {
            Button("Lights", systemImage: "sun.max") {}
                .labelStyle(.iconOnly)
                .buttonBorderShape(.circle)
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(true)
            Text("Lights")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
    }
}

struct ShutterButton: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTint) private var tint

    var body: some View {
        Button {
            Task { await model.toggleRecording() }
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(Color.primary, lineWidth: CameraMetrics.shutterRing)
                RoundedRectangle(
                    cornerRadius: model.isRecording ? .radiusS : CameraMetrics.shutter / 2,
                    style: .continuous
                )
                .fill(tint)
                .frame(width: innerSize, height: innerSize)
            }
            .frame(width: CameraMetrics.shutter, height: CameraMetrics.shutter)
            .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .disabled(!model.canRecord)
        .animation(reduceMotion ? nil : .snappy, value: model.isRecording)
        .accessibilityLabel(model.shutterLabel)
    }

    private var innerSize: CGFloat {
        model.isRecording ? CameraMetrics.shutter * 0.4 : CameraMetrics.shutter - .spaceM
    }
}

private struct LastTakeButton: View {
    @Environment(CameraModel.self) private var model

    var body: some View {
        Button {
            model.openLastTake()
        } label: {
            RoundedRectangle(cornerRadius: .radiusS, style: .continuous)
                .fill(
                    model.lastTake == nil
                        ? AnyShapeStyle(Color.clear) : AnyShapeStyle(Color.subtleFill)
                )
                .strokeBorder(Color.secondary.opacity(.opacitySoft), lineWidth: .spaceHairline / 2)
                .overlay {
                    if model.lastTake != nil {
                        Image(systemName: "film")
                            .font(.icon(.s))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: .badgeL, height: .badgeL)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(model.isLocked)
        .opacity(model.isLocked ? .opacitySoft : 1)
        .accessibilityLabel(model.lastTakeLabel)
    }
}
