import XCTest

final class FieldFlowTests: XCTestCase {
    var app: XCUIApplication!
    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FROSTLINE_TEST_SCOPE"] = UUID().uuidString
        app.launchArguments = ["-AppleLanguages", "(ru,en)", "-AppleLocale", "ru_RU"]
        app.launch()
    }
    func tap(_ id: String, file: StaticString = #filePath, line: UInt = #line) {
        let b = app.buttons[id].firstMatch
        XCTAssertTrue(b.exists || b.waitForExistence(timeout: 8), id, file: file, line: line)
        for _ in 0..<4 {
            if b.isHittable { break }
            app.swipeUp()
        }
        b.tap()
    }
    func capture(_ name: String) {
        let attachment = XCTAttachment(data: XCUIScreen.main.screenshot().pngRepresentation, uniformTypeIdentifier: "public.png")
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
    func testExpeditionThroughAtlasAndEncounter() {
        XCTAssertTrue(app.buttons["Expedition"].waitForExistence(timeout: 8))
        XCTAssertTrue(app.buttons["Endless Survival"].isHittable)
        XCTAssertTrue(app.buttons["Challenges"].isHittable)
        capture("01-basecamp")
        tap("Challenges")
        XCTAssertTrue(app.buttons["trial-0"].waitForExistence(timeout: 5))
        capture("02-assignments")
        tap("back")
        tap("Expedition")
        tap("briefing")
        let seed = app.textFields["world-seed"]
        seed.tap()
        let count = (seed.value as? String ?? "").count
        seed.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: count) + "681412")
        tap("seed-done")
        tap("begin")
        XCTAssertTrue(app.buttons["go-map"].waitForExistence(timeout: 5))
        capture("03-expedition")
        tap("go-map")
        capture("04-atlas")
        tap("cell-41")
        tap("travel")
        tap("tab-field")
        tap("go-craft")
        capture("05-workshop")
        tap("recipe-Campfire")
        tap("confirm-craft")
        tap("tab-field")
        tap("weather-chip")
        capture("06-weather")
        tap("tab-field")
        tap("go-shelter")
        tap("Windbreak")
        tap("confirm-craft")
        capture("07-shelter")
        tap("Rest four hours")
        XCTAssertTrue(app.buttons["choice-1"].waitForExistence(timeout: 6))
        capture("08-encounter")
        tap("choice-0")
        tap("Search supplies")
        tap("tab-journal")
        XCTAssertTrue(app.staticTexts["Supplies recovered"].exists)
        app.terminate()
        app.launch()
        tap("resume")
        XCTAssertTrue(app.buttons["go-map"].exists)
    }
    func testOtherModesAndPreservingActiveGame() {
        tap("Endless Survival")
        tap("briefing")
        tap("begin")
        XCTAssertTrue(app.staticTexts["Keep your camp supplied and survive the deepening winter."].exists)
        tap("header-pause")
        tap("Return to basecamp")
        tap("Challenges")
        tap("trial-0")
        tap("begin")
        app.alerts.buttons["Cancel"].tap()
        tap("back")
        tap("back")
        tap("resume")
        XCTAssertTrue(app.staticTexts["Keep your camp supplied and survive the deepening winter."].exists)
        tap("header-pause")
        tap("Return to basecamp")
        tap("Challenges")
        tap("trial-0")
        tap("begin")
        app.alerts.buttons["Begin expedition"].tap()
        XCTAssertTrue(app.staticTexts["Light two campfires."].exists)
    }
    func testProfileSettingsAndReset() {
        tap("tab-profile")
        tap("edit-profile")
        let name = app.textFields.firstMatch
        name.tap()
        let oldName = name.value as? String ?? ""
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: oldName.count))
        name.typeText("Mira")
        tap("save-profile")
        XCTAssertTrue(app.staticTexts["Mira"].waitForExistence(timeout: 5))
        tap("header-settings")
        XCTAssertTrue(app.staticTexts["DISPLAY"].exists)
        XCTAssertFalse(app.staticTexts["Language"].exists)
        let toggle = app.switches["Reduce animations"]
        XCTAssertTrue(toggle.exists)
        toggle.tap()
        tap("Reset progress")
        app.alerts.buttons["Cancel"].tap()
        XCTAssertTrue(toggle.exists)
        tap("Privacy policy")
        XCTAssertTrue(app.staticTexts["ON THIS DEVICE"].waitForExistence(timeout: 5))
    }
}
