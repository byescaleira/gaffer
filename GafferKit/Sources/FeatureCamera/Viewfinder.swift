import GafferDesignSystem
import SwiftUI

struct Viewfinder: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.appTint) private var tint
    let cornerRadius: CGFloat

    var body: some View {
        model.preview()
            .overlay(alignment: .topLeading) {
                if model.isAdjusting, let point = model.exposurePoint {
                    RoundedRectangle(cornerRadius: .radiusS)
                        .strokeBorder(Color.info, lineWidth: .spaceHairline)
                        .frame(width: CameraMetrics.focusMarker, height: CameraMetrics.focusMarker)
                        .position(point)
                        .accessibilityHidden(true)
                }
            }
            .overlay {
                if model.isRecording {
                    RoundedRectangle(cornerRadius: cornerRadius)
                        .strokeBorder(tint, lineWidth: CameraMetrics.recordingBorder)
                        .transition(.opacity)
                        .accessibilityHidden(true)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut, value: model.isRecording)
            .clipShape(.rect(cornerRadius: cornerRadius))
            .contentShape(.rect)
            .gesture(
                SpatialTapGesture(count: 2)
                    .onEnded { _ in Task { await model.resetToAuto() } }
                    .exclusively(
                        before: SpatialTapGesture()
                            .onEnded { value in
                                Task { await model.tap(at: value.location) }
                            })
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Viewfinder"))
            .accessibilityHint(Text("Tap to expose for a point. Double-tap returns to auto."))
            .accessibilityAddTraits(.allowsDirectInteraction)
            .accessibilityAction(named: Text("Return to auto")) {
                Task { await model.resetToAuto() }
            }
    }
}

struct ViewfinderPane: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: .spaceM) {
            Viewfinder(cornerRadius: .radiusM)
            UnderRow()
        }
    }
}

struct UnderRow: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if model.isAdjusting {
                ExposureRuler()
                    .transition(.opacity)
            } else {
                FocalRow()
                    .transition(.opacity)
            }
        }
        .animation(reduceMotion ? nil : .smooth, value: model.isAdjusting)
    }
}
