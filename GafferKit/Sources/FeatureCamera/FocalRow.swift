import GafferDesignSystem
import SwiftUI

struct FocalRow: View {
    @Environment(CameraModel.self) private var model

    var body: some View {
        HStack(spacing: .spaceXS) {
            ForEach(model.focalChoices) { choice in
                Button {
                    Task { await model.select(lens: choice.lens) }
                } label: {
                    FocalLabel(choice: choice)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(choice.accessibilityLabel)
                .accessibilityAddTraits(choice.isSelected ? .isSelected : [])
            }
        }
        .frame(maxWidth: .infinity)
        .disabled(model.isLocked)
        .opacity(model.isLocked ? .opacitySoft : 1)
    }
}

private struct FocalLabel: View {
    let choice: FocalChoice

    var body: some View {
        Text(verbatim: choice.millimeters)
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(
                choice.isSelected ? AnyShapeStyle(.background) : AnyShapeStyle(.secondary)
            )
            .padding(.horizontal, .spaceS)
            .frame(minWidth: .badgeM, minHeight: .badgeS)
            .background(
                choice.isSelected ? AnyShapeStyle(Color.primary) : AnyShapeStyle(Color.subtleFill),
                in: .capsule
            )
            .frame(minHeight: .rowHeight)
            .contentShape(.rect)
    }
}
