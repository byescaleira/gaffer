import GafferDesignSystem
import SwiftUI

struct ExposureRuler: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let ticks = 13
    static let majorEvery = 3

    var body: some View {
        VStack(spacing: .spaceXS) {
            RulerTrack(position: model.rulerPosition)
                .frame(height: .badgeS)
                .frame(minHeight: .rowHeight)
                .overlay {
                    GeometryReader { proxy in
                        Color.clear
                            .contentShape(.rect)
                            .gesture(
                                DragGesture(minimumDistance: 0)
                                    .onChanged { value in
                                        let fraction = value.location.x / max(proxy.size.width, 1)
                                        Task { await model.setBias(fraction: fraction) }
                                    })
                    }
                }
                .animation(reduceMotion ? nil : .snappy, value: model.rulerPosition)
            HStack {
                Text(verbatim: "−1")
                Spacer(minLength: .spaceS)
                Text(model.rulerText)
                    .foregroundStyle(model.exposureBias == 0 ? Color.secondary : Color.info)
                    .fontWeight(.bold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: .spaceS)
                Text(verbatim: "+1")
            }
            .font(.caption)
            .monospacedDigit()
            .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Exposure"))
        .accessibilityValue(model.rulerAccessibilityValue)
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: Task { await model.nudgeBias(up: true) }
            case .decrement: Task { await model.nudgeBias(up: false) }
            @unknown default: break
            }
        }
        .accessibilityAction(named: Text("Return to auto")) {
            Task { await model.resetToAuto() }
        }
    }
}

private struct RulerTrack: View {
    let position: Double

    var body: some View {
        Canvas { context, size in
            let count = ExposureRuler.ticks
            let inset = size.height / 2
            let step = (size.width - inset * 2) / CGFloat(count - 1)
            for index in 0..<count {
                let isMajor = index % ExposureRuler.majorEvery == 0
                let height = isMajor ? size.height * 0.6 : size.height * 0.4
                let rect = CGRect(
                    x: inset + CGFloat(index) * step, y: (size.height - height) / 2,
                    width: .spaceHairline / 1.5, height: height)
                context.fill(
                    Path(rect),
                    with: .color(.secondary.opacity(isMajor ? .opacityStrong : .opacitySoft)))
            }
            let x = inset + (size.width - inset * 2) * position
            let marker = CGRect(
                x: x - .spaceHairline, y: .space2XS, width: .spaceHairline * 1.5,
                height: size.height - .space2XS * 2)
            context.fill(
                Path(roundedRect: marker, cornerRadius: .spaceHairline), with: .color(.info))
        }
        .background(Color.subtleFill, in: .capsule)
    }
}
