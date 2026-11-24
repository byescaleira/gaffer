#if os(macOS)
    import GafferDesignSystem
    import SwiftUI

    struct ResolvePane: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            Group {
                if model.isMounted {
                    Form {
                        Section {
                            Text(
                                "Creates the Resolve folders on the SSD, so Resolve writes nothing heavy on the Mac."
                            )
                            Button("Prepare Resolve project") {
                                Task { await model.prepareResolve() }
                            }
                            .buttonStyle(.borderedProminent)
                        } header: {
                            Text("Resolve project")
                        } footer: {
                            Text(
                                "Gaffer only creates folders on the SSD and shows the settings. It doesn't open or change Resolve, and it never deletes anything."
                            )
                        }
                        if model.resolvePrepared {
                            ResolveFoldersSection()
                            ResolveSetupView()
                        }
                    }
                    .formStyle(.grouped)
                } else {
                    NotMountedView()
                }
            }
            .navigationTitle("Resolve")
        }
    }

    struct ResolveFoldersSection: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            Section("Folders on the SSD") {
                ForEach(model.resolveFolders) { folder in
                    LabeledContent {
                        Text(folder.purpose)
                    } label: {
                        Label(folder.name, systemImage: "folder")
                    }
                }
            }
        }
    }

    public struct ResolveSetupView: View {
        @Environment(MacBridgeModel.self) private var model

        public init() {}

        public var body: some View {
            Section {
                ForEach(model.resolveSettings) { setting in
                    LabeledContent(setting.name) {
                        Text(setting.path)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .textSelection(.enabled)
                    }
                }
                Button("Copy settings", systemImage: "doc.on.doc") { model.copySettings() }
            } header: {
                Text("DaVinci Resolve settings")
            } footer: {
                Text(
                    "Resolve/README.txt on the SSD has the same text, for Claude Code to read.")
            }
        }
    }
#endif
