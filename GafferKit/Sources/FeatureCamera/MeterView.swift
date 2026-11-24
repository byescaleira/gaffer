import GafferDesignSystem
import SwiftUI

struct MeterView: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTint) private var tint

    static let ticks = 17
    static let majorEvery = 4
    static let labels = ["−2", "−1", "0", "+1", "+2"]

    var body: some View {
        VStack(spacing: .space2XS) {
            MeterScale()
                .frame(height: CameraMetrics.meterHeight)
                .overlay(alignment: .topLeading) {
                    if let position = model.meterPosition {
                        GeometryReader { proxy in
                            MeterNeedle()
                                .fill(
                                    model.meterTone == .neutral
                                        ? Color.primary : model.meterTone.color(tint: tint)
                                )
                                .frame(width: .spaceM, height: .spaceM)
                                .position(x: proxy.size.width * position, y: .spaceM / 2)
                        }
                        .opacity(model.isLocked ? .opacitySoft : 1)
                        .animation(reduceMotion ? nil : .smooth, value: position)
                    }
                }
            HStack {
                ForEach(Self.labels.indices, id: \.self) { index in
                    if index > 0 { Spacer(minLength: 0) }
                    Text(verbatim: Self.labels[index])
                }
            }
            .font(.caption2)
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Exposure meter"))
        .accessibilityValue(model.meterAccessibilityValue)
    }
}

private struct MeterScale: View {
    var body: some View {
        Canvas { context, size in
            let count = MeterView.ticks
            let step = (size.width - .spaceHairline) / CGFloat(count - 1)
            for index in 0..<count {
                let isMajor = index % MeterView.majorEvery == 0
                let height = isMajor ? size.height : size.height / 2
                let rect = CGRect(
                    x: CGFloat(index) * step, y: size.height - height, width: .spaceHairline / 1.5,
                    height: height)
                context.fill(
                    Path(rect),
                    with: .color(.secondary.opacity(isMajor ? .opacityStrong : .opacitySoft)))
            }
        }
        .accessibilityHidden(true)
    }
}

private struct MeterNeedle: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
            path.closeSubpath()
        }
    }
}
