import XCTest

final class WatchTests: XCTestCase {
  @MainActor
  func testDefense() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["WATCH_TEST_SAVE"] = UUID().uuidString
    app.launch()
    func shot(_ name: String) {
      let item = XCTAttachment(screenshot: app.screenshot())
      item.name = name
      item.lifetime = .keepAlways
      add(item)
    }
    let buttons = app.buttons
    XCTAssertTrue(buttons["site-1"].waitForExistence(timeout: 10))
    shot("Ready")
    buttons["site-1"].tap()
    buttons["archer"].tap()
    buttons["kiln"].tap()
    buttons["site-3"].tap()
    buttons["Start wave 1"].tap()
    sleep(3)
    shot("Battle")
    buttons["Bellstrike"].tap()
    buttons["Pause and settings"].tap()
    XCTAssertTrue(buttons["Resume"].waitForExistence(timeout: 4))
    shot("Pause")
    buttons["Resume"].tap()
    buttons["Heroes"].tap()
    shot("Heroes")
    buttons["Close"].tap()
    buttons["Forge"].tap()
    shot("Forge")
    buttons["Close"].tap()
    buttons["Atlas"].tap()
    shot("Atlas")
    buttons["Close"].tap()
    app.terminate()
    app.launch()
    XCTAssertTrue(buttons["site-1"].waitForExistence(timeout: 10))
    XCTAssertTrue(buttons["site-1"].label.contains("Archer"))
    XCTAssertTrue(buttons["site-3"].label.contains("Ember"))
  }

  @MainActor
  func testThornvaleCampaign() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["WATCH_TEST_SAVE"] = UUID().uuidString
    app.launch()
    let buttons = app.buttons
    XCTAssertTrue(buttons["site-1"].waitForExistence(timeout: 10))
    buttons["Speed 1 times"].tap()
    for (i, site) in [1, 3, 6, 0, 4, 5, 2, 7].enumerated() {
      if i % 2 == 0 {
        let start = buttons["Start wave " + String(i / 2 + 1)]
        XCTAssertTrue(start.waitForExistence(timeout: 48))
      }
      buttons["site-" + String(site)].tap()
      buttons["archer"].tap()
      if i % 2 == 1 { buttons["Start wave " + String(i / 2 + 1)].tap() }
    }
    let win = app.staticTexts["Road secured"]
    XCTAssertTrue(win.waitForExistence(timeout: 60))
    let image = XCTAttachment(screenshot: app.screenshot())
    image.name = "Victory"
    image.lifetime = .keepAlways
    add(image)
    buttons["Next • Cinder Abbey"].tap()
    XCTAssertTrue(buttons["storm"].waitForExistence(timeout: 4))
    XCTAssertFalse(buttons["storm"].label.contains("locked"))
  }

  @MainActor
  func testDelveScreens() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-delve"]
    app.launch()
    let buttons = app.buttons
    XCTAssertTrue(app.staticTexts["Ashen Reliquary"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["WAVE  1 / 7"].exists)
    buttons["site-1"].tap()
    buttons["archer"].tap()
    buttons["site-1"].tap()
    buttons.matching(NSPredicate(format: "label BEGINSWITH 'Reach'")).firstMatch.tap()
    let pierce = buttons.matching(NSPredicate(format: "label BEGINSWITH 'Pierce'")).firstMatch
    XCTAssertTrue(pierce.waitForExistence(timeout: 4))
    buttons["Close tower"].tap()
    buttons["Heroes"].tap()
    app.swipeUp()
    XCTAssertTrue(app.staticTexts["IV   •   Mastery"].waitForExistence(timeout: 4))
    XCTAssertTrue(app.staticTexts["Wellspring"].exists)
    buttons["Close"].tap()
    buttons["Forge"].tap()
    XCTAssertTrue(app.staticTexts["Worn II"].waitForExistence(timeout: 4))
    app.swipeUp()
    XCTAssertTrue(app.staticTexts["Sexton’s Lantern"].exists)
    buttons["Close"].tap()
    buttons["Atlas"].tap()
    app.swipeUp()
    app.swipeUp()
    XCTAssertTrue(app.staticTexts["Choir Undercroft"].waitForExistence(timeout: 4))
    let item = XCTAttachment(screenshot: app.screenshot())
    item.name = "Delves"
    item.lifetime = .keepAlways
    add(item)
  }
}
