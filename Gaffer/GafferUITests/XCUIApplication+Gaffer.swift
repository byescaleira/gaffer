import XCTest

@MainActor
extension XCUIApplication {
    static func gaffer() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        return app
    }

    var windowWidth: CGFloat {
        windows.firstMatch.frame.width
    }

    private var settingsButton: XCUIElement {
        #if os(iOS)
            buttons["Settings"].firstMatch
        #else
            buttons["Open Settings"].firstMatch
        #endif
    }

    func waitForRoot() -> Bool {
        let guide = buttons["Continue"].firstMatch
        if guide.waitForExistence(timeout: 5) { guide.tap() }
        return settingsButton.waitForExistence(timeout: 30)
    }

    func openSettings() -> Bool {
        settingsButton.tap()
        return navigationBars["Settings"].waitForExistence(timeout: 10)
    }
}
