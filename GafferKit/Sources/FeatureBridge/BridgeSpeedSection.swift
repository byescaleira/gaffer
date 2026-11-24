import FeatureCore
import GafferDesignSystem
import GafferDomain
import SwiftUI

struct BridgeSpeedSection: View {
    @Environment(BridgeModel.self) private var model

    var body: some View {
        Section {
            if let speed = model.speed {
                SpeedRow(title: "Read", bytesPerSecond: speed.readBytesPerSecond)
                SpeedRow(title: "Write", bytesPerSecond: speed.writeBytesPerSecond)
            }
            Button {
                Task { await model.testSpeed() }
            } label: {
                Text(model.isTestingSpeed ? "Testing…" : "Test speed")
            }
            .disabled(model.isTestingSpeed)
        } header: {
            Text("Speed")
        } footer: {
            Text(
                "The mark is 74 MB/s, what Resolve reads to play ProRes 422 HQ 4K at 25 fps without proxies. The test writes and reads 256 MB on the SSD and deletes the file."
            )
        }
    }
}

private struct SpeedRow: View {
    let title: LocalizedStringKey
    let bytesPerSecond: Double

    var body: some View {
        let text = BridgeActivityText.speed(bytesPerSecond)
        VStack(alignment: .leading, spacing: .spaceS) {
            HStack {
                Text(title)
                Spacer(minLength: .spaceS)
                Text(verbatim: text)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            SpeedBar(
                value: BridgeModel.fraction(of: bytesPerSecond),
                color: bytesPerSecond >= SpeedScale.mark ? .positive : .warning)
        }
        .padding(.vertical, .spaceXS)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(verbatim: text))
    }
}

private struct SpeedBar: View {
    let value: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: .space2XS) {
            ProgressBar(value: value, color: color)
                .overlay {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(Color.primary)
                            .frame(width: .spaceHairline, height: .spaceL)
                            .position(
                                x: proxy.size.width * SpeedScale.markFraction,
                                y: proxy.size.height / 2)
                    }
                }
            Text("ProRes HQ 4K 25")
                .font(.caption2)
                .hidden()
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay {
                    GeometryReader { proxy in
                        Text("ProRes HQ 4K 25")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize()
                            .position(
                                x: proxy.size.width * SpeedScale.markFraction,
                                y: proxy.size.height / 2)
                    }
                }
        }
    }
}
