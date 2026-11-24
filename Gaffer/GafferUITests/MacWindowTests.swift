import XCTest

#if os(macOS)
    final class MacWindowTests: XCTestCase {
        override func setUp() async throws {
            continueAfterFailure = true
        }

        @MainActor func testMacWindowLooksNative() {
            let app = XCUIApplication.gaffer()
            app.launch()
            let window = app.windows.firstMatch
            XCTAssertTrue(window.waitForExistence(timeout: 30), "No window")
            XCTAssertTrue(
                app.staticTexts["Gaffer records on iPhone"].firstMatch.waitForExistence(timeout: 10)
            )
            XCTAssertTrue(app.menuBars.firstMatch.exists, "No menu bar")
            XCTAssertTrue(app.menuBarItems["Gaffer"].exists || app.menuBars.menuBarItems.count > 1)
            XCTAssertGreaterThanOrEqual(window.frame.width, 480, "Window too narrow for a Mac app")
            attach(window.screenshot(), "mac-window-main")

            app.typeKey(",", modifierFlags: .command)
            let settings = app.windows.matching(
                NSPredicate(
                    format: "title CONTAINS[c] 'Settings' OR identifier CONTAINS[c] 'settings'")
            ).firstMatch
            XCTAssertTrue(
                settings.waitForExistence(timeout: 10),
                "Command-comma did not open a Settings window")
            XCTAssertTrue(
                app.staticTexts["Mains frequency"].firstMatch.waitForExistence(timeout: 5))
            attach(settings.screenshot(), "mac-window-settings")
        }

        @MainActor private func attach(_ screenshot: XCUIScreenshot, _ name: String) {
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = name
            attachment.lifetime = .keepAlways
            add(attachment)
        }
    }
#endif
