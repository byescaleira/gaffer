#if os(iOS)
    import FeatureBridge
    import FeatureCamera
    import FeatureCore
    import FeatureSettings
    import GafferCapture
    import GafferDomain
    import SwiftUI
    import UIKit

    @MainActor
    enum BridgeDevice {
        static func model(engine: any CameraEngine, takeActivity: TakeActivity) -> BridgeModel {
            let folders = BridgeFolderStore()
            let drive = BridgeDrive(
                isConnected: { [weak engine] in engine?.ssdIdentity() != nil },
                root: { folders.resolve() },
                isReachable: { [weak engine] _ in engine?.ssdIdentity() != nil },
                folderName: { folders.folderName },
                remember: { folders.remember($0) })
            let model = BridgeModel(
                drive: drive, deviceName: UIDevice.current.name, takeActivity: takeActivity)
            BridgeStopping.stop = { [weak model] in await model?.turnOff() }
            return model
        }
    }

    struct BridgeSettingsSection: View {
        @Environment(BridgeModel.self) private var bridge

        var body: some View {
            Section {
                SettingsRow(
                    "Mac bridge", symbol: "desktopcomputer", color: RetroColor.denim.color,
                    value: bridge.settingsValue
                ) {
                    BridgeScreen()
                }
            } header: {
                Text("SSD")
            } footer: {
                Text(
                    "The bridge opens the SSD on the Mac over the network, to edit in Resolve without copying anything to the Mac."
                )
            }
        }
    }
#endif
