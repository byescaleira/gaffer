import XCTest

@MainActor
struct LayoutMatrix {
    let app: XCUIApplication
    let test: XCTestCase

    static var posture: String {
        ProcessInfo.processInfo.environment["GAFFER_POSTURE"] ?? "flat"
    }

    static var deviceName: String {
        let name = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? "device"
        return name.replacingOccurrences(of: " ", with: "-").lowercased()
    }

    var window: CGRect { app.windows.firstMatch.frame }

    func capture(_ state: String, orientation: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "\(Self.deviceName)-\(Self.posture)-\(orientation)-\(state)"
        attachment.lifetime = .keepAlways
        test.add(attachment)
    }

    func assertInsideWindow(
        _ element: XCUIElement, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        let frame = element.frame
        XCTAssertFalse(frame.isEmpty, "\(name) has no frame", file: file, line: line)
        XCTAssertTrue(
            window.insetBy(dx: -1, dy: -1).contains(frame),
            "\(name) \(frame) leaves the window \(window)", file: file, line: line)
    }

    func assertAvoidsFold(
        _ element: XCUIElement, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        guard Self.posture == "open" || Self.posture == "half" else { return }
        let frame = element.frame.insetBy(dx: 2, dy: 2)
        if window.width > window.height {
            let fold = window.midX
            XCTAssertFalse(
                frame.minX < fold && frame.maxX > fold,
                "\(name) \(frame) crosses the fold at x \(fold)", file: file, line: line)
        } else {
            let fold = window.midY
            XCTAssertFalse(
                frame.minY < fold && frame.maxY > fold,
                "\(name) \(frame) crosses the fold at y \(fold)", file: file, line: line)
        }
    }

    func assertBelowStatusBar(
        _ element: XCUIElement, _ name: String, file: StaticString = #filePath, line: UInt = #line
    ) {
        guard window.height > window.width else { return }
        XCTAssertGreaterThanOrEqual(
            element.frame.minY, 44, "\(name) sits under the status bar", file: file, line: line)
    }
}
