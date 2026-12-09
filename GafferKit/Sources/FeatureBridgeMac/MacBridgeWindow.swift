#if os(macOS)
    import GafferDesignSystem
    import SwiftUI

    public struct MacBridgeWindow: View {
        @Environment(MacBridgeModel.self) private var model

        public init() {}

        public var body: some View {
            @Bindable var model = model
            NavigationSplitView {
                BridgeSidebar(selection: $model.section)
                    .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 300)
            } detail: {
                BridgeDetail(section: model.section ?? .iPhone)
            }
            .toolbar { BridgeToolbar(model: model) }
            .frame(minWidth: 760, minHeight: 520)
            .task { model.start() }
        }
    }

    struct BridgeSidebar: View {
        @Environment(MacBridgeModel.self) private var model
        @Binding var selection: BridgeSection?

        var body: some View {
            List(selection: $selection) {
                Section("iPhone") {
                    Label(model.sidebarDevice, systemImage: "iphone")
                        .tag(BridgeSection.iPhone)
                }
                Section("SSD") {
                    Label("Overview", systemImage: "externaldrive").tag(BridgeSection.drive)
                    Label("Takes", systemImage: "film.stack").tag(BridgeSection.takes)
                    Label("Resolve", systemImage: "slider.horizontal.3").tag(BridgeSection.resolve)
                }
            }
            .safeAreaInset(edge: .bottom) {
                Label(model.statusTitle, systemImage: model.menuSymbol)
                    .font(.rowDetail)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.spaceM)
            }
        }
    }

    struct BridgeDetail: View {
        @Environment(MacBridgeModel.self) private var model
        let section: BridgeSection

        var body: some View {
            Group {
                switch section {
                case .iPhone: IPhonePane()
                case .drive: DrivePane()
                case .takes: TakesPane()
                case .resolve: ResolvePane()
                }
            }
            .safeAreaInset(edge: .top) {
                if let text = model.noticeText { NoticeBar(text: text) }
            }
        }
    }

    struct NoticeBar: View {
        @Environment(MacBridgeModel.self) private var model
        let text: String

        var body: some View {
            HStack(spacing: .spaceM) {
                Image(systemName: "exclamationmark.triangle")
                    .foregroundStyle(.warning)
                    .accessibilityHidden(true)
                Text(text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button("Dismiss", systemImage: "xmark") { model.dismissNotice() }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
            }
            .padding(.spaceM)
            .background(.bar)
        }
    }

    struct BridgeToolbar: ToolbarContent {
        let model: MacBridgeModel

        var body: some ToolbarContent {
            ToolbarItemGroup(placement: .primaryAction) {
                Button("Open in Finder", systemImage: "folder") { model.openInFinder() }
                    .help("Open ~/GafferSSD in the Finder")
                    .disabled(!model.isMounted)
                Button("Disconnect", systemImage: "eject") {
                    Task { await model.disconnect() }
                }
                .help("Unmount the SSD and disconnect from the iPhone")
                .disabled(!model.isConnected)
            }
        }
    }

    struct NotMountedView: View {
        var body: some View {
            ContentUnavailableView(
                "The SSD isn't mounted", systemImage: "externaldrive",
                description: Text(
                    "Pair with your iPhone and the SSD mounts at ~/GafferSSD, without copying anything to the Mac."
                ))
        }
    }
#endif
