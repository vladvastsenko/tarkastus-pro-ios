import XCTest
import UIKit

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

    func testDeveloperWebsiteVisibleInSettings() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-appLanguage", "en"]
        app.launch()
        try ready(app)
        try open("pro-settings", in: app)
        let website = app.descendants(matching: .any)["vladi-developer-website"].firstMatch
        try reveal(website, in: app)
        XCTAssertEqual(website.label, "VLADI Mobile Tools & Vision · vladi.fi")
        XCTAssertTrue(website.isHittable)
        // Do not open an external browser from a simulator regression test.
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
        try reveal(archiveRow(marker, in: app), in: app)
        app.terminate()
        app.launch()
        try ready(app)
        let persisted = archiveRow(marker, in: app)
        try openArchiveRow(persisted, in: app)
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
        assertText(customerField, is: customer)
        let site = app.textFields["report-site-field"]
        site.tap()
        site.typeText(object)
        assertText(site, is: object)
        app.navigationBars.firstMatch.buttons.firstMatch.tap()
        let row = archiveRow(object, in: app)
        try reveal(row, in: app)
        app.swipeDown()
        let group = app.buttons["By client and site"]
        try reveal(group, in: app)
        group.tap()
        try openFolder("report-group-client-" + customer, in: app)
        try openFolder("report-group-site-" + object, in: app)
        try openArchiveRow(row, in: app)
        XCTAssertTrue(site.waitForExistence(timeout: 10))
        XCTAssertEqual(site.value as? String, object)
        XCTAssertEqual(customerField.value as? String, customer)
        XCTAssertEqual(app.state, .runningForeground)
    }

    private func archiveRow(_ site: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "saved-report-", site)).firstMatch
    }

    private func openArchiveRow(_ row: XCUIElement, in app: XCUIApplication) throws {
        try reveal(row, in: app)
        // The last row may be present in accessibility even with its center
        // below the content viewport; do not tap through the home/ads inset.
        let safeFrame = app.frame.inset(by: UIEdgeInsets(top: 100, left: 0, bottom: 60, right: 0))
        for _ in 0..<4 {
            let frame = row.frame
            let visible = frame.intersection(safeFrame)
            if row.exists && row.isHittable && visible.height >= 25 {
                let position = CGVector(dx: 0.5, dy: (visible.midY - frame.minY) / frame.height)
                row.coordinate(withNormalizedOffset: position).tap()
                return
            }
            app.swipeUp()
        }
        XCTFail("Could not scroll the persisted report into the visible archive: \(row.debugDescription)")
    }

    private func openFolder(_ id: String, in app: XCUIApplication) throws {
        let button = app.buttons[id]
        try reveal(button, in: app)
        // The bottom ad/safe-area inset can overlap a nominally hittable row.
        // Scroll the actual button into the content area before using it.
        for _ in 0..<3 {
            if button.frame.midY < app.frame.maxY - 90 { break }
            app.swipeUp()
        }
        XCTAssertTrue(button.exists && button.isHittable)
        button.tap()
    }
}
