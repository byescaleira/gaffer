#if os(iOS)
    #if targetEnvironment(simulator)
        @MainActor
        enum ExternalDrive {
            static var isConnected: Bool { true }

            static func requestAccess() async {}
        }
    #else
        @preconcurrency import AVFoundation

        @MainActor
        enum ExternalDrive {
            static var isConnected: Bool {
                AVExternalStorageDeviceDiscoverySession.shared?.externalStorageDevices
                    .contains { $0.isConnected } ?? false
            }

            static func requestAccess() async {
                guard AVExternalStorageDevice.authorizationStatus == .notDetermined else { return }
                _ = await AVExternalStorageDevice.requestAccess()
            }
        }
    #endif
#endif
