import XCTest

final class WatchTests: XCTestCase {
  /// Taps a map point, given in the 1086 × 1448 battlefield space.
  @MainActor
  func place(_ app: XCUIApplication, _ x: Double, _ y: Double) {
    let field = app.descendants(matching: .any).matching(identifier: "field").firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 4))
    // The board keeps its 3:4 proportions and is centred; mirrored land fills any spare edge
    // (WatchView.field). Map the point the same way.
    let frame = field.frame
    let board = 1086.0 / 1448.0
    let ratio = min(board * 1.4, max(board / 1.4, frame.width / frame.height))
    let scene = ratio >= board ? CGSize(width: 1448 * ratio, height: 1448) : CGSize(width: 1086, height: 1086 / ratio)
    let ox = (scene.width - 1086) / 2, oy = (scene.height - 1448) / 2
    let at = CGVector(dx: (x + ox) * frame.width / scene.width, dy: (y + oy) * frame.height / scene.height)
    field.coordinate(withNormalizedOffset: .zero).withOffset(at).tap()
  }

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
    XCTAssertTrue(buttons["archer"].waitForExistence(timeout: 10))
    shot("Ready")
    buttons["archer"].tap()
    shot("Placing")
    place(app, 376, 544)
    // Roads refuse towers, and the tower stays picked for another try.
    buttons["kiln"].tap()
    place(app, 543, 1300)
    XCTAssertFalse(buttons["tower-1"].exists)
    place(app, 520, 1000)
    XCTAssertTrue(buttons["tower-1"].waitForExistence(timeout: 4))
    buttons["tower-0"].tap()
    XCTAssertTrue(buttons["path-0"].waitForExistence(timeout: 4))
    let stats = app.descendants(matching: .any)["attack-stats"]
    XCTAssertTrue(stats.waitForExistence(timeout: 3))
    XCTAssertTrue(stats.label.contains("96% hit chance, 8% critical chance on hit, 150% critical damage"))
    shot("Upgrades")
    buttons["Close tower"].tap()
    buttons["Start wave 1"].tap()
    sleep(3)
    shot("Battle")
    buttons["Bellstrike"].tap()
    buttons["Pause and settings"].tap()
    XCTAssertTrue(buttons["Resume"].waitForExistence(timeout: 4))
    shot("Pause")
    buttons["How to play"].tap()
    let wages = app.staticTexts["Waves and gold"]
    XCTAssertTrue(wages.waitForExistence(timeout: 4))
    wages.tap()
    XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "starts the next wave after 7s")).firstMatch.waitForExistence(timeout: 3))
    shot("Field guide")
    buttons["Back"].tap()
    let numbers = app.switches["Damage numbers"]
    XCTAssertTrue(numbers.waitForExistence(timeout: 3))
    numbers.tap()
    app.switches["Sound effects"].tap()
    app.switches["Battery saver"].tap()
    buttons["Resume"].tap()
    buttons["Warden"].tap()
    shot("Warden")
    buttons["Close"].tap()
    buttons["Forge"].tap()
    shot("Forge")
    buttons["Close"].tap()
    buttons["Atlas"].tap()
    shot("Atlas")
    buttons["Close"].tap()
    buttons["Quests"].tap()
    XCTAssertTrue(buttons["Contracts"].waitForExistence(timeout: 4))
    shot("Quests")
    buttons["Close"].tap()
    app.terminate()
    app.launch()
    XCTAssertTrue(buttons["tower-0"].waitForExistence(timeout: 10))
    XCTAssertTrue(buttons["tower-0"].label.contains("Archer"))
    XCTAssertTrue(buttons["tower-1"].label.contains("Ember"))
    // A save taken mid-wave reopens behind the pause menu rather than fighting on.
    XCTAssertTrue(buttons["Resume"].waitForExistence(timeout: 4))
    shot("Restored paused")
    XCTAssertEqual(numbers.value as? String, "0")
    XCTAssertEqual(app.switches["Sound effects"].value as? String, "0")
    XCTAssertEqual(app.switches["Battery saver"].value as? String, "1")
  }

  /// Leaving the app mid-wave (a call, the Home gesture) pauses the fight, and it stays paused
  /// when the game returns.
  @MainActor
  func testInterruptionPauses() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["WATCH_TEST_SAVE"] = UUID().uuidString
    app.launch()
    let buttons = app.buttons
    XCTAssertTrue(buttons["archer"].waitForExistence(timeout: 10))
    buttons["archer"].tap()
    place(app, 376, 544)
    XCTAssertTrue(buttons["tower-0"].waitForExistence(timeout: 4))
    buttons["Start wave 1"].tap()
    sleep(2)
    XCUIDevice.shared.press(.home)
    sleep(2)
    app.activate()
    XCTAssertTrue(buttons["Resume"].waitForExistence(timeout: 6))
    sleep(2)
    XCTAssertTrue(buttons["Resume"].exists)
    buttons["Resume"].tap()
    let left = buttons.matching(NSPredicate(format: "label CONTAINS %@", "foes left")).firstMatch
    XCTAssertTrue(left.waitForExistence(timeout: 3))
  }

  @MainActor
  func testThornvaleCampaign() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["WATCH_TEST_SAVE"] = UUID().uuidString
    app.launch()
    let buttons = app.buttons
    XCTAssertTrue(buttons["archer"].waitForExistence(timeout: 10))
    buttons["Speed 1 times"].tap()
    let spots: [(Double, Double)] = [
      (520, 1000), (376, 544), (616, 1000), (304, 592), (496, 904), (616, 904), (448, 592), (448, 1048),
    ]
    for (i, spot) in spots.enumerated() {
      if i % 2 == 0 {
        let start = buttons["Start wave " + String(i / 2 + 1)]
        XCTAssertTrue(start.waitForExistence(timeout: 90))
      }
      buttons["archer"].tap()
      place(app, spot.0, spot.1)
      if i % 2 == 1 { buttons["Start wave " + String(i / 2 + 1)].tap() }
    }
    // Waves 5–8: one Marksman rank on every archer between waves. Hawkeye spots the Shades.
    for wave in 5...8 {
      let start = buttons["Start wave \(wave)"]
      XCTAssertTrue(start.waitForExistence(timeout: 120))
      for i in spots.indices {
        buttons["tower-\(i)"].tap()
        let path = buttons["path-0"]
        if path.waitForExistence(timeout: 2) {
          path.tap()
          path.tap()
        }
        buttons["Close tower"].tap()
      }
      start.tap()
    }
    let win = app.staticTexts["Road secured"]
    XCTAssertTrue(win.waitForExistence(timeout: 180))
    let image = XCTAttachment(screenshot: app.screenshot())
    image.name = "Victory"
    image.lifetime = .keepAlways
    add(image)
    buttons["Next • Cinder Abbey"].tap()
    XCTAssertTrue(buttons["storm"].waitForExistence(timeout: 4))
    XCTAssertFalse(buttons["storm"].label.contains("locked"))
  }

  @MainActor
  func testMastery() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-showcase"]
    app.launch()
    let frost = app.buttons["tower-1"]
    XCTAssertTrue(frost.waitForExistence(timeout: 10))
    XCTAssertTrue(frost.label.contains("Frost, ranks 0 and 2"))
    frost.tap()
    let glacier = app.buttons["path-1"]
    XCTAssertTrue(glacier.label.contains("Hoarfrost"))
    glacier.tap()
    XCTAssertTrue(app.staticTexts["Every 8s, freeze nearby foes for 1.5s."].exists)
    glacier.tap()
    XCTAssertTrue(glacier.label.contains("mastered"))
    let other = app.buttons["path-0"]
    other.tap()
    other.tap()
    XCTAssertTrue(other.label.contains("locked"))
    XCTAssertTrue(frost.label.contains("ranks 1 and 3"))
    other.tap()
    XCTAssertTrue(app.staticTexts["Only one path can go past rank 1"].exists)
    glacier.tap()
    XCTAssertTrue(app.staticTexts["Every 8s, freeze nearby foes for 1.5s."].exists)
    let image = XCTAttachment(screenshot: app.screenshot())
    image.name = "Mastery"
    image.lifetime = .keepAlways
    add(image)
  }

  @MainActor
  func testDelveScreens() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-delve"]
    app.launch()
    let buttons = app.buttons
    XCTAssertTrue(app.staticTexts["Ashen Reliquary"].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["WAVE  1 / 12"].exists)
    buttons["archer"].tap()
    place(app, 100, 700)
    XCTAssertTrue(buttons["tower-0"].waitForExistence(timeout: 4))
    buttons["tower-0"].tap()
    let marksman = buttons["path-0"]
    XCTAssertTrue(marksman.waitForExistence(timeout: 4))
    XCTAssertTrue(marksman.label.hasPrefix("Marksman rank 1, Bodkin"))
    // The first tap explains the upgrade, the second buys it.
    marksman.tap()
    XCTAssertTrue(marksman.label.hasPrefix("Marksman rank 1"))
    marksman.tap()
    XCTAssertTrue(marksman.label.hasPrefix("Marksman rank 2, Hawkeye"))
    // 9% from Marksman rank 2 plus 3 Precision on the migrated Rime Prism.
    XCTAssertTrue(app.descendants(matching: .any)["attack-stats"].label.contains("12% critical chance"))
    buttons["Aim First"].tap()
    XCTAssertTrue(buttons["Aim Last"].waitForExistence(timeout: 4))
    buttons["Close tower"].tap()
    // The old mage, talent and relics arrive as a Thaw staff, two worn charms and a lantern in the bag.
    buttons["Warden"].tap()
    XCTAssertTrue(app.staticTexts["Thaw"].waitForExistence(timeout: 4))
    XCTAssertTrue(buttons.matching(NSPredicate(format: "label BEGINSWITH 'Charm II, '")).firstMatch.exists)
    let bag = buttons["Bag"]
    bag.tap()
    let lantern = buttons.matching(NSPredicate(format: "label CONTAINS 'Sexton’s Lantern'")).firstMatch
    XCTAssertTrue(lantern.waitForExistence(timeout: 4))
    lantern.tap()
    XCTAssertTrue(buttons["Wear"].waitForExistence(timeout: 4))
    XCTAssertTrue(buttons["Salvage"].exists)
    buttons["Close"].tap()
    buttons["Forge"].tap()
    XCTAssertTrue(
      buttons.matching(NSPredicate(format: "label BEGINSWITH 'Commission Staff'")).firstMatch.waitForExistence(timeout: 4))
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

  @MainActor
  func testRewardsAndRunes() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-haul"]
    app.launch()
    // The haul fills renown, celebrates the level and reveals a legendary rune.
    XCTAssertTrue(app.staticTexts["Level 4!"].waitForExistence(timeout: 8))
    XCTAssertTrue(app.staticTexts["Winter’s Crown"].waitForExistence(timeout: 8))
    let reveal = XCTAttachment(screenshot: app.screenshot())
    reveal.name = "Haul"
    reveal.lifetime = .keepAlways
    add(reveal)
    let open = app.buttons["open-runes"]
    XCTAssertTrue(open.waitForExistence(timeout: 4))
    sleep(2)
    open.tap()
    let crown = app.buttons["rune-crown"]
    XCTAssertTrue(crown.waitForExistence(timeout: 4))
    XCTAssertTrue(crown.label.contains("Legendary Frost rune"))
    crown.tap()
    app.buttons["rune-action"].tap()
    XCTAssertTrue(crown.label.contains("Socketed"))
    app.terminate()

    app.launchArguments = ["-veteran"]
    app.launch()
    let heroic = app.staticTexts["HEROIC  •  1 / 8"]
    XCTAssertTrue(heroic.waitForExistence(timeout: 10))
    app.buttons["Pause and settings"].tap()
    app.buttons["Restart this road"].tap()
    XCTAssertTrue(heroic.waitForExistence(timeout: 5))
    app.buttons["Runes"].tap()
    let pity = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Legendary within")).firstMatch
    XCTAssertTrue(pity.waitForExistence(timeout: 4))
    let forecast = XCTAttachment(screenshot: app.screenshot())
    forecast.name = "Forecast"
    forecast.lifetime = .keepAlways
    add(forecast)
    let coil = app.buttons["rune-coil"]
    XCTAssertTrue(coil.waitForExistence(timeout: 4))
    coil.tap()
    app.buttons["rune-action"].tap()
    XCTAssertTrue(coil.label.contains("Socketed"))
    let runes = XCTAttachment(screenshot: app.screenshot())
    runes.name = "Runes"
    runes.lifetime = .keepAlways
    add(runes)
    app.buttons["Close"].tap()
    app.buttons["Atlas"].tap()
    XCTAssertTrue(app.buttons["heroic-0"].waitForExistence(timeout: 4))
  }
}
