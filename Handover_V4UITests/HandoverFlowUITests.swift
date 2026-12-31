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
    func testEnteringTheICUOpensTheDashboardAndItsRailOnlyNavigates() {
        enterICU()
        XCTAssertTrue(app.staticTexts["John Mitchell"].waitForExistence(timeout: 20))
        let assessmentRail = app.buttons["Assessment"]
        XCTAssertTrue(assessmentRail.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["ICU Handover"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(app.descendants(matching: .any)["Move Dashboard"].firstMatch.exists)
        XCTAssertFalse(app.switches["Orbit view"].exists)
        let assessmentHeader = app.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Assessment.")).firstMatch
        for _ in 0..<2 {
            tap(assessmentRail)
            waitFor(assessmentRail, value: "Selected")
            XCTAssertEqual(assessmentHeader.value as? String, "Expanded")
            XCTAssertEqual(app.buttons["Background"].value as? String, "")
        }
        exitICU()
    }

    @MainActor
    func testSwitchingModesKeepsOneControlsWindow() {
        enterICU()
        select(mode: "Spatial")
        XCTAssertTrue(app.switches["Orbit view"].waitForExistence(timeout: 10))
        waitForSingle(app.buttons.matching(identifier: "Spatial"))
        XCTAssertFalse(app.buttons["Assessment"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["Move Dashboard"].firstMatch.exists)
        select(mode: "Dashboard")
        XCTAssertTrue(app.switches["Orbit view"].waitForNonExistence(timeout: 10))
        waitForSingle(app.buttons.matching(identifier: "Dashboard"))
        exitICU()
    }

    @MainActor
    func testSpatialShowsRoomCardsWithoutCardNavigation() {
        enterICU()
        select(mode: "Spatial")
        XCTAssertTrue(app.switches["Orbit view"].waitForExistence(timeout: 10))
        for group in ["Situation cards", "Background cards", "Assessment cards", "Recommendation cards"] {
            XCTAssertFalse(app.buttons[group].exists, group)
        }
        XCTAssertFalse(app.descendants(matching: .any)["all-spatial-cards"].firstMatch.exists)
        XCTAssertTrue(app.staticTexts["Vitals"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Abnormal Labs"].exists)
        exitICU()
    }

    @MainActor
    func testLinkModeIsOfferedOnlyOnTheRoomCards() {
        enterICU()
        select(mode: "Spatial")
        let linkItems = app.switches["Link items"]
        XCTAssertTrue(linkItems.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Clear links"].isEnabled)
        tap(linkItems)
        XCTAssertEqual(linkItems.value as? String, "1")
        let startStatus = app.staticTexts["link-start-status"]
        XCTAssertTrue(startStatus.waitForExistence(timeout: 5))
        XCTAssertEqual(startStatus.label, "Choose a start item")
        XCTAssertFalse(app.buttons["Change start"].exists)
        XCTAssertFalse(app.buttons["Undo"].isEnabled)
        tap(app.switches["Orbit view"])
        XCTAssertTrue(linkItems.waitForNonExistence(timeout: 5))
        XCTAssertFalse(startStatus.exists)
        tap(app.switches["Orbit view"])
        XCTAssertTrue(linkItems.waitForExistence(timeout: 5))
        XCTAssertEqual(linkItems.value as? String, "0")
        exitICU()
    }

    @MainActor
    func testOrbitControlsStepThroughTheReadingOrder() {
        enterICU()
        select(mode: "Spatial")
        tap(app.switches["Orbit view"])
        XCTAssertTrue(app.staticTexts["1 of 10 · Situation"].waitForExistence(timeout: 10))
        tap(app.buttons["Next"])
        XCTAssertTrue(app.staticTexts["2 of 10 · Related Background"].waitForExistence(timeout: 5))
        tap(app.buttons["Previous"])
        XCTAssertTrue(app.staticTexts["1 of 10 · Situation"].waitForExistence(timeout: 5))
        tap(app.buttons["Previous"])
        XCTAssertTrue(app.staticTexts["10 of 10 · Family"].waitForExistence(timeout: 5))
        exitICU()
    }

    @MainActor
    private func waitFor(_ element: XCUIElement, value: String) {
        let matches = expectation(for: NSPredicate(format: "value == %@", value), evaluatedWith: element)
        wait(for: [matches], timeout: 5)
    }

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
        let roomReady = XCTDarwinNotificationExpectation(notificationName: "com.monash.Handover-V4.roomReady")
        tap(enter)
        wait(for: [roomReady], timeout: 60)
        XCTAssertTrue(app.buttons["Exit ICU Immersive Space"].waitForExistence(timeout: 30))
    }

    @MainActor
    private func exitICU() {
        tap(app.buttons["Exit ICU Immersive Space"])
        XCTAssertTrue(app.buttons["Enter ICU Immersive Space"].waitForExistence(timeout: 30))
        waitForSingle(app.buttons.matching(identifier: "Enter ICU Immersive Space"))
        waitForSingle(app.staticTexts.matching(identifier: "ICU Handover"))
        XCTAssertFalse(app.buttons["Dashboard"].exists)
    }

    @MainActor
    private func waitForSingle(_ query: XCUIElementQuery) {
        let single = expectation(for: NSPredicate(format: "count == 1"), evaluatedWith: query)
        wait(for: [single], timeout: 10)
    }
}
