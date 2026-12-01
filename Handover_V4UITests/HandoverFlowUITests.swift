import XCTest

final class HandoverFlowUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        app = await XCUIApplication()
        await app.launch()
    }

    @MainActor
    func testLauncherOffersEntryAndSharePlay() {
        XCTAssertTrue(app.staticTexts["ICU Handover"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["Enter ICU Immersive Space"].exists)
        XCTAssertTrue(app.buttons["Start SharePlay"].exists)
    }

    @MainActor
    func testAppearanceToggleSwitchesItsLabel() {
        XCTAssertTrue(app.staticTexts["ICU Handover"].waitForExistence(timeout: 15))
        let startsDark = app.buttons["Light mode"].exists
        let labels = startsDark ? ["Light mode", "Dark mode"] : ["Dark mode", "Light mode"]
        tap(app.buttons[labels[0]])
        XCTAssertTrue(app.buttons[labels[1]].waitForExistence(timeout: 5))
        tap(app.buttons[labels[1]])
        XCTAssertTrue(app.buttons[labels[0]].waitForExistence(timeout: 5))
    }

    @MainActor
    func testEnteringTheICUOpensTheDashboard() {
        enterICU()
        XCTAssertTrue(app.staticTexts["Sarah Chen"].waitForExistence(timeout: 20))
        let collapseAll = app.buttons["Collapse all sections"]
        XCTAssertTrue(collapseAll.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["ICU Handover"].waitForNonExistence(timeout: 5))
        tap(collapseAll)
        XCTAssertTrue(app.buttons["Expand all sections"].waitForExistence(timeout: 5))
        exitICU()
    }

    @MainActor
    func testSpatialModeShowsTheSBARRail() {
        enterICU()
        select(mode: "Spatial")
        for letter in ["S", "B", "A", "R"] {
            let button = app.buttons[letter]
            XCTAssertTrue(button.waitForExistence(timeout: 10), letter)
            XCTAssertGreaterThanOrEqual(button.frame.width, 60, letter)
            XCTAssertGreaterThanOrEqual(button.frame.height, 60, letter)
        }
        XCTAssertEqual(app.buttons["S"].label, "Situation cards")
        let allCards = app.descendants(matching: .any)["all-spatial-cards"].firstMatch
        tap(allCards)
        XCTAssertTrue(app.buttons["open-spatial-Situation"].waitForExistence(timeout: 5))
        tap(app.buttons["open-spatial-Situation"])
        let details = app.scrollViews["spatial-reading-Situation"]
        XCTAssertTrue(details.waitForExistence(timeout: 10))
        exitICU()
        XCTAssertTrue(details.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testSpatialCardSelectionReusesOneReadingWindow() {
        enterICU()
        select(mode: "Spatial")
        let readingPatient = app.staticTexts["spatial-reading-patient"]
        XCTAssertFalse(readingPatient.exists)

        tap(app.buttons["A"])
        tap(app.buttons["open-spatial-Vitals"])
        let vitals = app.scrollViews["spatial-reading-Vitals"]
        XCTAssertTrue(vitals.waitForExistence(timeout: 10))

        tap(app.buttons["A"])
        tap(app.buttons["open-spatial-Infusions"])
        let infusions = app.scrollViews["spatial-reading-Infusions"]
        XCTAssertTrue(infusions.waitForExistence(timeout: 10))
        XCTAssertTrue(vitals.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts.matching(identifier: "spatial-reading-patient").count, 1)

        select(mode: "Dashboard")
        XCTAssertTrue(infusions.waitForNonExistence(timeout: 5))
        exitICU()
    }

    @MainActor
    func testOrbitControlsStepThroughTheReadingOrder() {
        enterICU()
        select(mode: "Spatial")
        tap(app.switches["Orbit view"])
        XCTAssertTrue(app.staticTexts["1 of 9 · Situation"].waitForExistence(timeout: 10))
        tap(app.buttons["Next"])
        XCTAssertTrue(app.staticTexts["2 of 9 · Related Background"].waitForExistence(timeout: 5))
        tap(app.buttons["Previous"])
        XCTAssertTrue(app.staticTexts["1 of 9 · Situation"].waitForExistence(timeout: 5))
        tap(app.buttons["Previous"])
        XCTAssertTrue(app.staticTexts["9 of 9 · Escalation"].waitForExistence(timeout: 5))
        exitICU()
    }

    @MainActor
    private func tap(_ element: XCUIElement) {
        let hittable = expectation(for: NSPredicate(format: "isHittable == true"), evaluatedWith: element)
        wait(for: [hittable], timeout: 10)
        element.tap()
    }

    @MainActor
    private func select(mode: String) {
        let segment = app.buttons[mode]
        tap(segment)
        let selected = expectation(for: NSPredicate(format: "isSelected == true"), evaluatedWith: segment)
        wait(for: [selected], timeout: 10)
    }

    @MainActor
    private func enterICU() {
        let enter = app.buttons["Enter ICU Immersive Space"]
        XCTAssertTrue(enter.waitForExistence(timeout: 15))
        tap(enter)
        XCTAssertTrue(app.buttons["Exit ICU Immersive Space"].waitForExistence(timeout: 30))
    }

    @MainActor
    private func exitICU() {
        tap(app.buttons["Exit ICU Immersive Space"])
        XCTAssertTrue(app.buttons["Enter ICU Immersive Space"].waitForExistence(timeout: 30))
    }
}
