import XCTest

final class LaunchPersistenceTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func assertText(_ field: XCUIElement, is expected: String, file: StaticString = #filePath, line: UInt = #line) {
        let condition = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", expected), object: field)
        XCTAssertEqual(XCTWaiter.wait(for: [condition], timeout: 8), .completed, "Expected the full typed value, got \(field.value ?? "")", file: file, line: line)
        XCTAssertEqual(field.value as? String, expected, file: file, line: line)
    }

    private func ready(_ app: XCUIApplication) throws {
        let start = app.buttons["onboarding-continue"]
        if start.waitForExistence(timeout: 5) { start.tap() }
        XCTAssertEqual(app.state, .runningForeground)
        try reveal(app.descendants(matching: .any)["new-report-waterproofing"].firstMatch, in: app)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication) throws {
        // List rows may be virtualized, particularly on a small iPhone.
        for _ in 0..<12 {
            if element.exists && element.isHittable { return }
            app.swipeUp()
        }
        XCTAssertTrue(element.waitForExistence(timeout: 10), "Screen or record missing: " + element.debugDescription)
        XCTAssertTrue(element.isHittable)
    }

    private func open(_ id: String, in app: XCUIApplication) throws {
        let element = app.descendants(matching: .any)[id].firstMatch
        try reveal(element, in: app)
        element.tap()
        XCTAssertEqual(app.state, .runningForeground)
    }

    func testLaunchAndRestoreSavedRecord() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-appLanguage", "en"]
        app.launch()
        try ready(app)
        let marker = "CI-" + UUID().uuidString.prefix(8)
        try open("new-report-waterproofing", in: app)
        let field = app.textFields["report-site-field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(marker)
        assertText(field, is: marker)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        try reveal(app.staticTexts[marker], in: app)
        app.terminate()
        app.launch()
        try ready(app)
        let persisted = app.staticTexts[marker]
        try reveal(persisted, in: app)
        persisted.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertEqual(field.value as? String, marker)
        XCTAssertEqual(app.state, .runningForeground)
    }
}
