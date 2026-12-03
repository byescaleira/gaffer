#if os(iOS)
    import FeatureBridge
    import GafferDomain
    import UIKit

    @MainActor
    enum BridgeDevice {
        static func model() -> BridgeModel {
            let folders = BridgeFolderStore()
            let drive = BridgeDrive(
                isConnected: { ExternalDrive.isConnected },
                root: { folders.resolve() },
                isReachable: { _ in ExternalDrive.isConnected },
                folderName: { folders.folderName },
                remember: { folders.remember($0) },
                prepare: { await ExternalDrive.requestAccess() })
            let model = BridgeModel(drive: drive, deviceName: UIDevice.current.name)
            BridgeStopping.stop = { [weak model] in await model?.turnOff() }
            return model
        }
    }
#endif
