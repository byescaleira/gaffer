import FeatureCore
import GafferDesignSystem
import GafferDomain
import SwiftUI

public struct BridgeScreen: View {
    @Environment(BridgeModel.self) private var model
    @State private var isShowingHotspot = false
    @State private var isChoosingFolder = false

    public init() {}

    public var body: some View {
        AdaptiveList {
            BridgeStatusSection()
            BridgeFolderSection(isChoosingFolder: $isChoosingFolder)
            BridgeSwitchSection()
            BridgeNoticeSections(isShowingHotspot: $isShowingHotspot)
            if model.isOn {
                BridgeMacSection()
                BridgeSpeedSection()
            }
        }
        .emphasisTitle("Mac bridge")
        #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await model.watchDrive() }
        .sheet(isPresented: pairingPresented) {
            PairingGuide().environment(model)
        }
        .sheet(isPresented: $isShowingHotspot) { HotspotGuide() }
        .fileImporter(isPresented: $isChoosingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { model.chooseFolder(url) }
        }
    }

    private var pairingPresented: Binding<Bool> {
        Binding(
            get: { model.pairing != nil },
            set: { if !$0 { model.declinePairing() } })
    }
}

extension BridgeTone {
    var color: Color {
        switch self {
        case .idle: .secondary
        case .info: .info
        case .positive: .positive
        case .warning: .warning
        case .negative: .negative
        }
    }
}

private struct BridgeStatusSection: View {
    @Environment(BridgeModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Section {
            HStack(spacing: .spaceM) {
                SymbolBadge(model.statusSymbol, color: model.tone.color)
                    .symbolEffect(.pulse, isActive: model.state == .looking && !reduceMotion)
                VStack(alignment: .leading, spacing: .spaceHairline) {
                    Text(verbatim: model.statusTitle).font(.rowTitle)
                    Text(verbatim: model.statusDetail)
                        .font(.rowDetail)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, .spaceXS)
            .accessibilityElement(children: .combine)
        }
    }
}

private struct BridgeFolderSection: View {
    @Environment(BridgeModel.self) private var model
    @Binding var isChoosingFolder: Bool

    var body: some View {
        Section {
            IconRow(
                "SSD folder", symbol: "folder", color: RetroColor.denim.color,
                value: model.folderName ?? String(appLocalized: "None"))
            Button("Choose the SSD folder") { isChoosingFolder = true }
                .disabled(model.isOn)
        } footer: {
            Text("The Mac sees only this folder and what's inside it. Choose the top of the SSD.")
        }
    }
}

private struct BridgeSwitchSection: View {
    @Environment(BridgeModel.self) private var model

    var body: some View {
        Section {
            Toggle(
                isOn: Binding(
                    get: { model.isOn },
                    set: { on in Task { await model.setOn(on) } })
            ) {
                IconRow(
                    "Serve to the Mac", symbol: "externaldrive.badge.wifi",
                    color: RetroColor.denim.color)
            }
            .disabled(!model.canTurnOn)
        } footer: {
            Text(verbatim: model.switchFooter)
        }
    }
}

private struct BridgeNoticeSections: View {
    @Environment(BridgeModel.self) private var model
    @Binding var isShowingHotspot: Bool

    var body: some View {
        if let title = model.strangerTitle {
            Section {
                IconRow(verbatim: title, symbol: "exclamationmark.shield", color: .negative)
                Button("Pair it") { model.pairStranger() }
                Button("Ignore") { model.ignoreStranger() }
            } footer: {
                Text("Only the paired Mac gets in. On a public network, prefer Personal Hotspot.")
            }
        }
        if model.isNetworkIsolated {
            Section {
                IconRow(
                    "Your network keeps devices apart",
                    detail: "The Mac can't see this iPhone on this network.",
                    symbol: "wifi.exclamationmark", color: .warning)
                Button("Use Personal Hotspot") { isShowingHotspot = true }
            }
        }
    }
}

private struct BridgeMacSection: View {
    @Environment(BridgeModel.self) private var model

    var body: some View {
        Section {
            IconRow(
                "Mac", symbol: "desktopcomputer", color: model.tone.color, value: model.macValue)
            if model.mac == nil {
                IconRow(
                    "Shows up as", symbol: "iphone", color: RetroColor.slate.color,
                    value: model.deviceName)
            }
            IconRow(
                "Address", symbol: "number", color: RetroColor.slate.color,
                value: model.addressValue)
            IconRow(
                "Network", symbol: "wifi", color: RetroColor.teal.color, value: model.networkName)
            IconRow(
                "Speed", symbol: "speedometer", color: RetroColor.indigo.color,
                value: model.speedText)
            IconRow(
                "Total", symbol: "arrow.up.arrow.down", color: RetroColor.plum.color,
                value: model.totalText)
        } header: {
            Text("Mac")
        }
    }
}
