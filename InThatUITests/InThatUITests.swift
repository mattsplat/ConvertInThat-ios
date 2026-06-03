import XCTest

final class InThatUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testConverterScreenLoads() throws {
        let app = XCUIApplication()
        app.launch()

        XCTAssertTrue(app.staticTexts["InThat"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Scan Price Tag"].exists)
        XCTAssertTrue(app.buttons["Swap currencies"].exists)
    }
}
