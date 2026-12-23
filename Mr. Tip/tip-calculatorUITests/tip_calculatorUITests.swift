import XCTest

final class MrTipUITests: XCTestCase {
    func testMainTabsAreAvailable() {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.tabBars.buttons["Tip"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.tabBars.buttons["Split"].exists)
        XCTAssertTrue(app.tabBars.buttons["Activity"].exists)
        XCTAssertTrue(app.tabBars.buttons["More"].exists)
    }
}
