import XCTest

final class WatchTests: XCTestCase {
  /// Taps a map point, given in the 1086 × 1448 battlefield space.
  @MainActor
  func place(_ app: XCUIApplication, _ x: Double, _ y: Double) {
    let field = app.descendants(matching: .any).matching(identifier: "field").firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 4))
    // The board widens by up to a tenth to fill the view and is centred, with land past its
    // sides on wider views (Field.scene). Map the point the same way.
    let frame = field.frame
    let board = 1086.0 / 1448.0
    let ratio = min(board * 1.4, max(board, frame.width / frame.height / 1.1))
    let scene = CGSize(width: (1448 * ratio).rounded(), height: 1448)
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

  /// A Long Watch at wave 20: the HUD names the mode and the wave's champion, the Elder rite is
  /// read with one tap and bought with the next, Aim reaches Weak and the speed reaches 3×.
  @MainActor
  func testLongWatch() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-long"]
    app.launch()
    let buttons = app.buttons
    func shot(_ name: String) {
      let item = XCTAttachment(screenshot: app.screenshot())
      item.name = name
      item.lifetime = .keepAlways
      add(item)
    }
    /// The purse as the HUD reads it out.
    func gold() -> Int {
      let purse = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS ' health, '")).firstMatch
      return Int((purse.label.components(separatedBy: " health, ").last ?? "").filter(\.isNumber)) ?? -1
    }
    /// The price in a rite button's label.
    func price(_ label: String) -> Int {
      Int((label.components(separatedBy: " gold").first ?? "").filter(\.isNumber)) ?? -1
    }
    let label = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "LONG WATCH  •  20 / ")).firstMatch
    XCTAssertTrue(label.waitForExistence(timeout: 10))
    // The preview's second row names the one champion marching in the wave.
    XCTAssertTrue(app.descendants(matching: .any)["omen"].label.hasPrefix("Champion: "))
    shot("Long Watch ready")
    // The field guide tells the gate's rules as this watch plays them.
    buttons["Pause and settings"].tap()
    XCTAssertTrue(buttons["How to play"].waitForExistence(timeout: 4))
    buttons["How to play"].tap()
    let rules = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "On a Long Watch only the last boss ends the watch")).firstMatch
    XCTAssertTrue(rules.waitForExistence(timeout: 4))
    shot("Long Watch guide")
    buttons["Back"].tap()
    XCTAssertTrue(buttons["Resume"].waitForExistence(timeout: 4))
    buttons["Resume"].tap()
    // The first Archer already stands as Elder, so the second can only be told why it may not.
    XCTAssertTrue(buttons["tower-9"].waitForExistence(timeout: 4))
    XCTAssertTrue(buttons["tower-0"].label.contains("Archer, ranks 3 and 1, Elder"))
    XCTAssertTrue(buttons["tower-8"].label.hasPrefix("Archer"))
    buttons["tower-8"].tap()
    let rite = buttons["elder-rite"]
    XCTAssertTrue(rite.waitForExistence(timeout: 4))
    XCTAssertTrue(rite.label.contains("another Archer is already Elder"))
    rite.tap()
    XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "one per tower type")).firstMatch.waitForExistence(timeout: 3))
    shot("Elder rite held by another")
    buttons["Close tower"].tap()
    // A tower still short of a finished path is told so.
    buttons["tower-9"].tap()
    XCTAssertTrue(rite.waitForExistence(timeout: 4))
    XCTAssertTrue(rite.label.contains("needs a finished path"))
    shot("Elder rite needs a path")
    buttons["Close tower"].tap()
    // The Ember tower has a finished path and the watch is past the rite's wave.
    let ember = buttons["tower-1"]
    XCTAssertFalse(ember.label.contains("Elder"))
    ember.tap()
    XCTAssertTrue(rite.waitForExistence(timeout: 4))
    XCTAssertTrue(rite.label.hasPrefix("Elder rite, "))
    XCTAssertTrue(rite.label.contains("gold. +"))
    let purse = gold()
    let cost = price(rite.label)
    XCTAssertGreaterThan(cost, 0)
    XCTAssertGreaterThanOrEqual(purse, cost)
    // The first tap reads the rite and spends nothing, the second pays for it.
    shot("Elder rite ready")
    rite.tap()
    XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "one Elder per tower type")).firstMatch.waitForExistence(timeout: 3))
    XCTAssertFalse(ember.label.contains("Elder"))
    XCTAssertEqual(gold(), purse)
    shot("Elder rite armed")
    rite.tap()
    let taken = buttons.matching(NSPredicate(format: "identifier == 'elder-rite' AND label CONTAINS 'taken'")).firstMatch
    XCTAssertTrue(taken.waitForExistence(timeout: 4))
    XCTAssertTrue(ember.label.hasSuffix(", Elder"))
    XCTAssertEqual(gold(), purse - cost)
    shot("Elder rite taken")
    // Tapping a rite already taken only reads it back.
    taken.tap()
    taken.tap()
    XCTAssertTrue(taken.exists)
    XCTAssertEqual(gold(), purse - cost)
    // Aim steps through its five settings and ends on Weak.
    XCTAssertTrue(buttons["Aim First"].exists)
    for name in ["Last", "Strong", "Close", "Weak"] {
      buttons.matching(NSPredicate(format: "label BEGINSWITH 'Aim '")).firstMatch.tap()
      XCTAssertTrue(buttons["Aim " + name].waitForExistence(timeout: 3))
    }
    buttons["Close tower"].tap()
    // A second rite leaves too little for a third, which says how much is missing and takes nothing.
    buttons["tower-2"].tap()
    XCTAssertTrue(rite.waitForExistence(timeout: 4))
    let second = price(rite.label)
    XCTAssertGreaterThan(second, 0)
    rite.tap()
    rite.tap()
    XCTAssertTrue(taken.waitForExistence(timeout: 4))
    XCTAssertEqual(gold(), purse - cost - second)
    buttons["Close tower"].tap()
    buttons["tower-3"].tap()
    XCTAssertTrue(rite.waitForExistence(timeout: 4))
    XCTAssertTrue(rite.label.contains("more needed"))
    shot("Elder rite poor")
    rite.tap()
    rite.tap()
    XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "more gold for the Elder rite")).firstMatch.waitForExistence(timeout: 3))
    XCTAssertTrue(rite.label.contains("more needed"))
    XCTAssertEqual(gold(), purse - cost - second)
    buttons["Close tower"].tap()
    buttons["Speed 1 times"].tap()
    buttons["Speed 2 times"].tap()
    XCTAssertTrue(buttons["Speed 3 times"].waitForExistence(timeout: 3))
    buttons["Start wave 20"].tap()
    let left = buttons.matching(NSPredicate(format: "label CONTAINS %@", "foes left")).firstMatch
    XCTAssertTrue(left.waitForExistence(timeout: 4))
    // The wave is running when its count of foes moves, with the pressure of the wave on show.
    let moved = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label != %@", left.label), object: left)
    XCTAssertEqual(XCTWaiter().wait(for: [moved], timeout: 30), .completed)
    XCTAssertTrue(app.descendants(matching: .any)["pressure"].exists)
    XCTAssertTrue(buttons["Speed 3 times"].exists)
    shot("Long Watch battle")
    // Walking away from a watch forfeits it, and the sheet says so before anything is lost.
    buttons["Pause and settings"].tap()
    XCTAssertTrue(buttons["Restart this road"].waitForExistence(timeout: 4))
    buttons["Restart this road"].tap()
    let forfeit = app.staticTexts["forfeit"]
    XCTAssertTrue(forfeit.waitForExistence(timeout: 4))
    XCTAssertTrue(forfeit.label.contains("Waves held so far won’t count"))
    shot("Long Watch forfeit")
    buttons["Keep defending"].tap()
    XCTAssertTrue(label.waitForExistence(timeout: 4))
  }

  /// The closing waves of a Long Watch field two kinds of champion. Each is recorded in the codex
  /// when first met, and the wave count in the header keeps its room when gold is paid.
  @MainActor
  func testLongWatchElites() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchArguments = ["-long", "35"]
    app.launch()
    let buttons = app.buttons
    func shot(_ name: String) {
      let item = XCTAttachment(screenshot: app.screenshot())
      item.name = name
      item.lifetime = .keepAlways
      add(item)
    }
    let start = buttons["Start wave 35"]
    XCTAssertTrue(start.waitForExistence(timeout: 10))
    let omen = app.descendants(matching: .any)["omen"]
    XCTAssertTrue(omen.label.hasPrefix("Champions: "))
    XCTAssertTrue(omen.label.contains(" and "))
    shot("Long Watch two champions")
    let wave = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "LONG WATCH  •  35 / ")).firstMatch
    XCTAssertTrue(wave.exists)
    let width = wave.frame.width
    start.tap()
    XCTAssertTrue(buttons.matching(NSPredicate(format: "label CONTAINS %@", "foes left")).firstMatch.waitForExistence(timeout: 4))
    // Each kind announces itself the first time it marches. A moment later it is on the road.
    let first = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "New champion • ")).firstMatch
    XCTAssertTrue(first.waitForExistence(timeout: 30))
    let name = first.label
    sleep(2)
    shot("Long Watch elites early")
    let other = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@ AND label != %@", "New champion • ", name)).firstMatch
    XCTAssertTrue(other.waitForExistence(timeout: 40))
    sleep(2)
    shot("Long Watch elites")
    // Gold paid mid-wave shows beside the wave count without squeezing it.
    let income = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", "\\+[0-9]+ gold")).firstMatch
    XCTAssertTrue(income.waitForExistence(timeout: 60))
    shot("Long Watch income")
    // The count is whole: at its full width, or shortened to "WATCH" where the phone is narrow, and
    // the gold stands clear of it.
    // (Gold paid as the wave ends shows beside the next wave's number.)
    let count = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "LONG WATCH  •  3")).firstMatch
    XCTAssertTrue(count.exists)
    XCTAssertTrue(abs(count.frame.width - width) < 3 || count.frame.width < width - 20)
    XCTAssertLessThanOrEqual(count.frame.maxX, income.frame.minX)
    buttons["Quests"].tap()
    XCTAssertTrue(buttons["Codex"].waitForExistence(timeout: 4))
    buttons["Codex"].tap()
    // A met champion is listed by name; the rest stay undiscovered.
    let met = app.descendants(matching: .any).matching(NSPredicate(
      format: "label BEGINSWITH 'Trollblood' OR label BEGINSWITH 'Rimebound' OR label BEGINSWITH 'Veiled' OR label BEGINSWITH 'Ironbound'"
    )).firstMatch
    XCTAssertTrue(met.waitForExistence(timeout: 4))
    app.swipeUp()
    app.swipeUp()
    XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@", "Champions met")).firstMatch.waitForExistence(timeout: 4))
    shot("Champions met")
  }

  /// A Long Watch is saved like any road: closed and reopened, it stands at the same wave with the
  /// same towers. Before the rite's wave the Elder button says when it opens.
  @MainActor
  func testLongWatchSurvivesRelaunch() {
    continueAfterFailure = false
    let app = XCUIApplication()
    app.launchEnvironment["WATCH_TEST_SAVE"] = UUID().uuidString
    app.launchArguments = ["-long", "5"]
    app.launch()
    let buttons = app.buttons
    let label = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "LONG WATCH  •  5 / ")).firstMatch
    XCTAssertTrue(label.waitForExistence(timeout: 10))
    // The rite is still ten waves off, so no tower is Elder and the button names the wave.
    XCTAssertFalse(buttons["tower-0"].label.contains("Elder"))
    buttons["tower-1"].tap()
    let rite = buttons["elder-rite"]
    XCTAssertTrue(rite.waitForExistence(timeout: 4))
    XCTAssertTrue(rite.label.contains("opens at wave "))
    let early = XCTAttachment(screenshot: app.screenshot())
    early.name = "Elder rite early"
    early.lifetime = .keepAlways
    add(early)
    // A change of aim saves the watch.
    buttons["Aim First"].tap()
    XCTAssertTrue(buttons["Aim Last"].waitForExistence(timeout: 3))
    buttons["Close tower"].tap()
    // The save is written off the main thread; give it a moment to land before the app is killed.
    sleep(1)
    app.terminate()

    app.launchArguments = []
    app.launch()
    XCTAssertTrue(label.waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Thornvale"].exists)
    XCTAssertTrue(buttons["Start wave 5"].exists)
    XCTAssertTrue(buttons["tower-9"].exists)
    buttons["tower-1"].tap()
    XCTAssertTrue(buttons["Aim Last"].waitForExistence(timeout: 4))
    XCTAssertTrue(rite.label.contains("opens at wave "))
    let restored = XCTAttachment(screenshot: app.screenshot())
    restored.name = "Long Watch restored"
    restored.lifetime = .keepAlways
    add(restored)
  }

  /// On every land the Haste and Resolve chip stands clear of the portals, the gates, the boss
  /// plate and the bell, here on a boss wave with the boss on the road.
  @MainActor
  func testLongWatchPressure() {
    continueAfterFailure = false
    for (land, place) in ["Thornvale", "Cinder Abbey", "The Deep Choir"].enumerated() {
      let app = XCUIApplication()
      app.launchArguments = ["-long", "30", "\(land)"]
      app.launch()
      XCTAssertTrue(app.staticTexts[place].waitForExistence(timeout: 10))
      let start = app.buttons["Start wave 30"]
      XCTAssertTrue(start.waitForExistence(timeout: 4))
      let chip = app.descendants(matching: .any)["pressure"]
      XCTAssertTrue(chip.exists)
      XCTAssertTrue(chip.label.contains("faster"))
      XCTAssertTrue(chip.label.contains("resist"))
      start.tap()
      let boss = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "% health")).firstMatch
      XCTAssertTrue(boss.waitForExistence(timeout: 30))
      XCTAssertTrue(chip.exists)
      // The chip and the boss plate share no ground.
      XCTAssertFalse(chip.frame.intersects(boss.frame))
      let item = XCTAttachment(screenshot: app.screenshot())
      item.name = "Pressure " + place
      item.lifetime = .keepAlways
      add(item)
      app.terminate()
    }
  }

  /// The Atlas lists a Long Watch for each land whose Pilgrimage is cleared, and travelling to one
  /// goes through the same confirmation as any other road.
  @MainActor
  func testLongWatchAtlas() {
    continueAfterFailure = false
    let app = XCUIApplication()
    // Thornvale and Cinder Abbey are cleared; the Deep Choir is being fought for the first time.
    app.launchArguments = ["-demo"]
    app.launch()
    let buttons = app.buttons
    XCTAssertTrue(buttons["Atlas"].waitForExistence(timeout: 10))
    buttons["Atlas"].tap()
    XCTAssertTrue(buttons["Vigil"].waitForExistence(timeout: 4))
    buttons["Vigil"].tap()
    let thornvale = buttons["long-0"]
    XCTAssertTrue(thornvale.waitForExistence(timeout: 4))
    XCTAssertTrue(thornvale.isEnabled)
    // An untried watch shows its length and no best.
    XCTAssertEqual(thornvale.label, "Long Watch, Thornvale. 40 waves, not yet held")
    XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Best 0")).firstMatch.exists)
    XCTAssertTrue(buttons["long-1"].isEnabled)
    let choir = buttons["long-2"]
    XCTAssertFalse(choir.isEnabled)
    XCTAssertTrue(choir.label.contains("Locked. Clear The Deep Choir"))
    let item = XCTAttachment(screenshot: app.screenshot())
    item.name = "Long Watch rows"
    item.lifetime = .keepAlways
    add(item)
    thornvale.tap()
    XCTAssertTrue(buttons["Leave this run"].waitForExistence(timeout: 4))
    buttons["Leave this run"].tap()
    let label = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "LONG WATCH  •  1 / ")).firstMatch
    XCTAssertTrue(label.waitForExistence(timeout: 5))
    XCTAssertTrue(app.staticTexts["Thornvale"].exists)
    // Restarting from the pause menu stays in the Long Watch.
    buttons["Pause and settings"].tap()
    XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Thornvale • Long Watch")).firstMatch.waitForExistence(timeout: 4))
    buttons["Restart this road"].tap()
    XCTAssertTrue(label.waitForExistence(timeout: 5))
  }
}
