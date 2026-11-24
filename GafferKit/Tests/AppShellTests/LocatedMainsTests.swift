import FeatureCamera
import GafferCapture
import GafferDomain
import Testing

@testable import AppShell

@MainActor
private final class FakeLocator: MainsLocating {
    var authorizationRequests = 0
    var undecided = true
    var result: (MainsFrequency, MainsSource) = (.hz60, .location)

    func resolve(manual: MainsFrequency?) async -> (MainsFrequency, MainsSource) {
        result
    }

    func requestAuthorization() async {
        authorizationRequests += 1
    }
}

@MainActor
struct LocatedMainsTests {
    @Test func asksForLocationOnlyWhileUndecided() async {
        let locator = FakeLocator()
        let mains = LocatedMains(locator: locator, isUndetermined: { locator.undecided })
        #expect(mains.needsPermission)
        _ = await mains.resolve()
        #expect(locator.authorizationRequests == 1)
        locator.undecided = false
        #expect(!mains.needsPermission)
        _ = await mains.resolve()
        #expect(locator.authorizationRequests == 1)
    }

    @Test func passesTheLocatorAnswerThrough() async {
        let locator = FakeLocator()
        locator.result = (.hz50, .timeZone)
        let mains = LocatedMains(locator: locator, isUndetermined: { false })
        #expect(await mains.resolve() == MainsResolution(frequency: .hz50, source: .timeZone))
    }
}

@MainActor
struct CameraDeviceTests {
    @Test func batteryIsAPercentOrUnknown() {
        #expect(CameraDevice.batteryPercent(-1) == nil)
        #expect(CameraDevice.batteryPercent(0) == 0)
        #expect(CameraDevice.batteryPercent(0.555) == 56)
        #expect(CameraDevice.batteryPercent(1) == 100)
    }

    @Test func theModelComesFromTheHardware() {
        #expect(
            CameraDevice.modelIdentifier(machine: "iPhone18,2", environment: [:]) == "iPhone18,2")
        #expect(
            CameraDevice.modelIdentifier(
                machine: "arm64", environment: ["SIMULATOR_MODEL_IDENTIFIER": "iPhone18,1"])
                == "iPhone18,1")
        #expect(CameraDevice.modelIdentifier(machine: "", environment: [:]) == "iPhone")
    }
}
