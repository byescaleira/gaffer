import FeatureCamera
import FeatureCore
import Foundation
import GafferCapture

#if os(iOS)
    import UIKit
#endif

@MainActor
enum CameraDevice {
    static func batteryPercent(_ level: Float) -> Int? {
        guard level >= 0 else { return nil }
        return Int((min(level, 1) * 100).rounded())
    }

    static func modelIdentifier(
        machine: String, environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> String {
        if let simulated = environment["SIMULATOR_MODEL_IDENTIFIER"], !simulated.isEmpty {
            return simulated
        }
        return machine.isEmpty ? "iPhone" : machine
    }

    static var machine: String {
        var system = utsname()
        uname(&system)
        return withUnsafeBytes(of: system.machine) { buffer in
            String(decoding: buffer.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    #if os(iOS)
        static func engine() -> any CameraEngine {
            #if targetEnvironment(simulator)
                let engine = FakeCameraEngine()
                engine.playsSample = true
                return engine
            #else
                return AVCameraEngine()
            #endif
        }

        static let uiTestingArgument = "-GafferUITesting"

        static func context(takeActivity: TakeActivity? = nil) -> CameraContext {
            UIDevice.current.isBatteryMonitoringEnabled = true
            let isUITesting = ProcessInfo.processInfo.arguments.contains(uiTestingArgument)
            return CameraContext(
                mains: isUITesting ? TimeZoneMains() : LocatedMains(),
                batteryLevel: { batteryPercent(UIDevice.current.batteryLevel) },
                deviceName: modelIdentifier(machine: machine), takeActivity: takeActivity)
        }
    #endif
}
