#if os(macOS)
    import GafferDesignSystem
    import SwiftUI

    struct IPhonePane: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            Group {
                switch model.phase {
                case .idle:
                    if model.iPhones.isEmpty { NoIPhoneView() } else { FoundIPhonesView() }
                case .connecting, .mounting:
                    BusyView(title: model.statusTitle)
                case .pairing:
                    PairingCodeView()
                case .mounted:
                    ConnectionView()
                case .reconnecting:
                    ReconnectingView()
                }
            }
            .navigationTitle("iPhone")
        }
    }

    struct NoIPhoneView: View {
        var body: some View {
            ContentUnavailableView {
                Label(
                    "Turn on Mac bridge on your iPhone",
                    systemImage: "iphone.radiowaves.left.and.right")
            } description: {
                Text(
                    "On the iPhone, open Settings › SSD › Mac bridge. The Mac needs to be on the same Wi-Fi or on the iPhone's Personal Hotspot."
                )
            } actions: {
                ProgressView().controlSize(.small)
            }
        }
    }

    struct FoundIPhonesView: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            Form {
                Section {
                    ForEach(model.iPhones) { iPhone in
                        LabeledContent {
                            Button(model.pairTitle(for: iPhone)) { model.pair(iPhone) }
                                .buttonStyle(.borderedProminent)
                        } label: {
                            Label(iPhone.name, systemImage: "iphone")
                        }
                    }
                } header: {
                    Text("Found on this network")
                } footer: {
                    Text(
                        "Gaffer looks on the local network with Bonjour. Nothing goes through the internet."
                    )
                }
            }
            .formStyle(.grouped)
        }
    }

    struct BusyView: View {
        let title: String

        var body: some View {
            ContentUnavailableView {
                Label(title, systemImage: "iphone")
            } actions: {
                ProgressView().controlSize(.small)
            }
        }
    }

    struct PairingCodeView: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            VStack(spacing: .spaceXL) {
                Text("Confirm on your iPhone").font(.titleLarge)
                Text(model.displayCode)
                    .font(.codeDisplay)
                    .monospacedDigit()
                    .textSelection(.enabled)
                    .accessibilityLabel(model.spokenCode)
                Label {
                    Text("Waiting for your iPhone…")
                } icon: {
                    ProgressView().controlSize(.small)
                }
                .foregroundStyle(.secondary)
                Text(model.pairingMessage)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .readableColumn)
                GroupBox("After you allow") {
                    VStack(spacing: .spaceS) {
                        LabeledContent("Mounts the SSD at", value: model.mountPathText)
                        LabeledContent("Administrator password") { Text("Not needed") }
                        LabeledContent("Who can open it") { Text("Only this Mac") }
                    }
                    .padding(.spaceS)
                }
                .frame(maxWidth: .readableColumn)
                Button("Cancel") { Task { await model.disconnect() } }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.space2XL)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    struct ConnectionView: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            Form {
                Section("Connection") {
                    LabeledContent("iPhone", value: model.sidebarDevice)
                    LabeledContent("State", value: model.statusTitle)
                    LabeledContent("Connected since", value: model.connectedSince)
                    LabeledContent("Mounted at", value: model.mountPathText)
                }
                Section {
                    MacDiskSeal()
                } header: {
                    Text("Mac disk")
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
        }
    }

    struct ReconnectingView: View {
        @Environment(MacBridgeModel.self) private var model

        var body: some View {
            ContentUnavailableView {
                Label("Reconnecting…", systemImage: "arrow.triangle.2.circlepath")
            } description: {
                Text(model.reconnectingMessage)
            } actions: {
                ProgressView().controlSize(.small)
                Button("Disconnect") { Task { await model.disconnect() } }
            }
        }
    }
#endif
