#if os(macOS)
    import AppKit
    import SwiftUI

    public struct MacBridgeMenu: View {
        @Environment(MacBridgeModel.self) private var model
        @Environment(\.openWindow) private var openWindow

        public init() {}

        public var body: some View {
            Text(model.statusTitle)
            if case .pairing = model.phase {
                Text("Code \(model.displayCode)")
            }
            if model.isMounted {
                Text(model.spaceText)
                Text("Mac disk: \(model.macDiskText)")
            }
            if model.phase == .idle {
                ForEach(model.iPhones) { iPhone in
                    Button(model.pairMenuTitle(for: iPhone)) { model.pair(iPhone) }
                }
            }
            Divider()
            Button("Open Window") {
                openWindow(id: MacBridgeModel.windowID)
                NSApplication.shared.activate()
            }
            Button("Open in Finder") { model.openInFinder() }
                .keyboardShortcut("o")
                .disabled(!model.isMounted)
            Button("Disconnect") { Task { await model.disconnect() } }
                .disabled(!model.isConnected)
            Divider()
            Button("Quit Gaffer") { Task { await model.quit() } }
                .keyboardShortcut("q")
        }
    }

    public struct MacBridgeMenuLabel: View {
        @Environment(MacBridgeModel.self) private var model

        public init() {}

        public var body: some View {
            Image(systemName: model.menuSymbol)
                .accessibilityLabel(model.statusTitle)
        }
    }

    public struct MacBridgeCommands: Commands {
        private let model: MacBridgeModel

        public init(model: MacBridgeModel) {
            self.model = model
        }

        public var body: some Commands {
            CommandMenu("Bridge") {
                Button("Open in Finder") { model.openInFinder() }
                    .keyboardShortcut("o")
                    .disabled(!model.isMounted)
                Button("Measure Speed") { Task { await model.measureSpeed() } }
                    .disabled(!model.isMounted)
                Button("Prepare Resolve Project") { Task { await model.prepareResolve() } }
                    .disabled(!model.isMounted)
                Button("Copy Resolve Settings") { model.copySettings() }
                    .disabled(!model.isMounted)
                Divider()
                Button("Disconnect") { Task { await model.disconnect() } }
                    .keyboardShortcut("e")
                    .disabled(!model.isConnected)
            }
        }
    }
#endif
