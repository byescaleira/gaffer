import XCTest

#if os(iOS)
    final class CameraLayoutTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = true
        }

        @MainActor func testCameraStandingUp() {
            runCamera(orientation: .portrait, label: "standing")
        }

        @MainActor func testCameraLyingDown() {
            runCamera(orientation: .landscapeLeft, label: "lying")
        }

        @MainActor private func runCamera(orientation: UIDeviceOrientation, label: String) {
            XCUIDevice.shared.orientation = orientation
            let app = XCUIApplication.gaffer()
            app.launchArguments += ["-GafferUITesting"]
            app.launch()
            XCUIDevice.shared.orientation = orientation
            let matrix = LayoutMatrix(app: app, test: self)
            let record = app.buttons["Record"].firstMatch
            XCTAssertTrue(record.waitForExistence(timeout: 30), "The camera did not open")
            XCTAssertTrue(
                app.descendants(matching: .any)["AUTO"].firstMatch.waitForExistence(timeout: 10),
                "No reading arrived")
            let elements: [(String, XCUIElement)] = [
                ("AUTO chip", app.descendants(matching: .any)["AUTO"].firstMatch),
                ("Shutter", app.descendants(matching: .any)["Shutter"].firstMatch),
                ("ISO", app.descendants(matching: .any)["ISO"].firstMatch),
                ("Color", app.descendants(matching: .any)["Color"].firstMatch),
                ("Viewfinder", app.descendants(matching: .any)["Viewfinder"].firstMatch),
                ("24 mm", app.buttons["24 millimeters"].firstMatch),
                ("Record", record),
                ("Settings", app.buttons["Settings"].firstMatch),
            ]
            for (name, element) in elements {
                XCTAssertTrue(element.exists, "\(name) is missing")
                guard element.exists else { continue }
                matrix.assertInsideWindow(element, name)
                matrix.assertAvoidsFold(element, name)
            }
            matrix.assertBelowStatusBar(
                app.descendants(matching: .any)["AUTO"].firstMatch, "AUTO chip")
            XCTAssertTrue(record.isHittable, "Record cannot be tapped")
            matrix.capture("ready", orientation: label)

            record.tap()
            let stop = app.buttons["Stop"].firstMatch
            XCTAssertTrue(stop.waitForExistence(timeout: 5), "Recording did not start")
            XCTAssertFalse(
                app.buttons["Settings"].firstMatch.isEnabled,
                "Settings stays enabled while recording")
            matrix.capture("recording", orientation: label)
            stop.tap()
            XCTAssertTrue(
                app.buttons["Record"].firstMatch.waitForExistence(timeout: 5),
                "Recording did not stop")

            app.buttons["Settings"].firstMatch.tap()
            XCTAssertTrue(
                app.navigationBars["Settings"].waitForExistence(timeout: 10),
                "Settings did not open")
            XCTAssertTrue(
                app.staticTexts["Mains frequency"].firstMatch.waitForExistence(timeout: 5))
            matrix.capture("settings", orientation: label)
        }
    }
#endif
