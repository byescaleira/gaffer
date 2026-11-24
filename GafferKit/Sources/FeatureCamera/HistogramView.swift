import GafferDesignSystem
import SwiftUI

struct HistogramView: View {
    @Environment(CameraModel.self) private var model

    var body: some View {
        HistogramBars(bins: model.histogram)
            .frame(height: CameraMetrics.histogramHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Histogram"))
            .accessibilityValue(model.histogramAccessibilityValue)
    }
}

private struct HistogramBars: View {
    let bins: [Float]

    var body: some View {
        Canvas { context, size in
            guard !bins.isEmpty else { return }
            let slot = size.width / CGFloat(bins.count)
            let gap = slot / 4
            for (index, value) in bins.enumerated() {
                let height = max(size.height * CGFloat(min(max(value, 0), 1)), .spaceHairline / 2)
                let rect = CGRect(
                    x: CGFloat(index) * slot, y: size.height - height, width: slot - gap,
                    height: height)
                context.fill(Path(rect), with: .color(.secondary.opacity(.opacityStrong)))
            }
        }
    }
}
