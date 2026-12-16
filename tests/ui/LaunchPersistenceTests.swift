import XCTest

final class LaunchPersistenceTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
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
        XCTAssertEqual(field.value as? String, marker)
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

    func testSavedReportsCanBeOpenedThroughClientAndSiteFolders() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-appLanguage", "en"]
        app.launch()
        try ready(app)
        let marker = String(UUID().uuidString.prefix(8))
        let customer = "Group-" + marker
        let object = "Site-" + marker
        try open("new-report-waterproofing", in: app)
        let customerField = app.textFields["report-client-field"]
        XCTAssertTrue(customerField.waitForExistence(timeout: 10))
        customerField.tap()
        customerField.typeText(customer)
        let site = app.textFields["report-site-field"]
        site.tap()
        site.typeText(object)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        let flatReport = app.staticTexts[object]
        try reveal(flatReport, in: app)
        app.swipeDown()
        let group = app.buttons["By client and site"]
        try reveal(group, in: app)
        group.tap()
        try open("report-group-client-" + customer, in: app)
        try open("report-group-site-" + object, in: app)
        try reveal(flatReport, in: app)
        XCTAssertEqual(app.state, .runningForeground)
    }
}
