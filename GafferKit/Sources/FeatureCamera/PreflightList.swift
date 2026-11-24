import GafferDesignSystem
import SwiftUI

struct PreflightList: View {
    @Environment(CameraModel.self) private var model

    var body: some View {
        AdaptiveList(columnWidth: .readableColumn) {
            if model.isRecording {
                Section {
                    ForEach(model.takeRows) { PreflightRowView(row: $0) }
                } header: {
                    Text("This take").sectionTitle()
                } footer: {
                    Text("Exposure, color and shutter stay locked until you stop.")
                }
            } else {
                Section {
                    ForEach(model.checkRows) { PreflightRowView(row: $0) }
                } header: {
                    Text("Before recording").sectionTitle()
                } footer: {
                    Text(
                        "Gaffer checks everything when it opens and warns one reason at a time, in the band above the viewfinder."
                    )
                }
                Section {
                    PreflightRowView(row: model.profileRow)
                } header: {
                    Text("Recording").sectionTitle()
                }
            }
        }
    }
}

private struct PreflightRowView: View {
    @Environment(CameraModel.self) private var model
    @Environment(\.appTint) private var tint
    let row: PreflightRow

    var body: some View {
        HStack(spacing: .spaceM) {
            VStack(alignment: .leading, spacing: .spaceHairline) {
                Text(row.title)
                if !row.detail.isEmpty {
                    Text(row.detail)
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: .spaceS)
            VStack(alignment: .trailing, spacing: .space2XS) {
                Text(row.value)
                    .monospacedDigit()
                    .foregroundStyle(
                        row.tone == .neutral ? Color.secondary : row.tone.color(tint: tint)
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                if row.action == .openSettings {
                    Button("Open Settings") {
                        Task { await model.perform(noticeAction: .openSettings) }
                    }
                    .font(.footnote.weight(.semibold))
                    .buttonStyle(.borderless)
                }
            }
        }
        .frame(minHeight: .badgeXL)
        .accessibilityElement(children: .combine)
    }
}
