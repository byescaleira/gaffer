#if os(macOS)
    import GafferDesignSystem
    import SwiftUI

    struct DrivePane: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            Group {
                if model.isMounted {
                    Form {
                        Section("SSD") {
                            VStack(alignment: .leading, spacing: .spaceS) {
                                LabeledContent("Free space", value: model.spaceText)
                                ProgressBar(
                                    value: model.space?.usedFraction ?? 0, color: .accentColor)
                            }
                            LabeledContent("Mounted at", value: model.mountPathText)
                            Button("Open in Finder") { model.openInFinder() }
                        }
                        Section {
                            MacDiskSeal()
                        } header: {
                            Text("Mac disk")
                        } footer: {
                            Text(
                                "Media, cache, gallery, proxies and renders stay on the SSD. The Resolve project library (about 4 MB) stays on the Mac."
                            )
                        }
                        Section {
                            SpeedRow()
                        } header: {
                            Text("Speed")
                        } footer: {
                            Text(model.speedFootnote)
                        }
                    }
                    .formStyle(.grouped)
                } else {
                    NotMountedView()
                }
            }
            .navigationTitle("Overview")
        }
    }

    struct MacDiskSeal: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            LabeledContent {
                Text(model.macDiskText)
                    .font(.amountRow)
                    .monospacedDigit()
                    .foregroundStyle(model.macDiskIsUnchanged ? .positive : .warning)
            } label: {
                Label {
                    Text("Nothing stays on your Mac")
                    Text("How much the Mac disk changed since the SSD was mounted")
                } icon: {
                    Image(systemName: "checkmark.shield")
                        .foregroundStyle(.positive)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }

    struct SpeedRow: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            VStack(alignment: .leading, spacing: .spaceS) {
                LabeledContent("Read", value: model.speedText)
                ProgressBar(
                    value: model.speedFraction, color: model.speedIsEnough ? .positive : .warning)
            }
            Button("Measure speed") { Task { await model.measureSpeed() } }
                .disabled(model.isMeasuringSpeed)
        }
    }

    struct TakesPane: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            Group {
                if !model.isMounted {
                    NotMountedView()
                } else if model.reels.isEmpty {
                    ContentUnavailableView(
                        "No takes yet", systemImage: "film",
                        description: Text(
                            "Takes recorded on the iPhone show up here, grouped by reel."))
                } else {
                    List {
                        ForEach(model.reels) { reel in
                            Section(model.reelTitle(reel)) {
                                ForEach(reel.takes) { TakeRow(take: $0) }
                            }
                        }
                    }
                    .listStyle(.inset(alternatesRowBackgrounds: true))
                }
            }
            .navigationTitle("Takes")
        }
    }

    struct TakeRow: View {
        @Environment(MacBridgeModel.self) private var model
        let take: TakeSummary

        var body: some View {
            HStack(spacing: .spaceL) {
                VStack(alignment: .leading, spacing: .space2XS) {
                    Text(take.sidecar.clip).font(.rowTitle)
                    Text(model.takeDetail(take))
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Text(model.takeDuration(take)).monospacedDigit()
                Text(model.takeSize(take))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, .space2XS)
            .accessibilityElement(children: .combine)
        }
    }
#endif
