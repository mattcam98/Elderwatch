import SpriteKit
import SwiftUI

enum Page { case atlas, guild, forge, runes, journal, options, report, camp, help, abandon }

@MainActor final class Game: ObservableObject {
  var run: Campaign
  let field = Field()
  var selected: Int?
  var pick: Tower?
  var ghost: Point?
  var armed: (Int, Int)?
  var page: Page?
  var destination = Mission()
  var speed = 1
  var campText = ""
  var note = ""
  var foreground = true
  private var wasAway = false
  var reducedMotion: Bool { UIAccessibility.isReduceMotionEnabled || run.profile.economy }
  var active: Bool { foreground && page == nil && !run.battle.finished }
  var fps: Int {
    if run.battle.phase != .fighting { return 20 }
    return run.profile.economy || ProcessInfo.processInfo.isLowPowerModeEnabled ? 30 : 60
  }
  fileprivate let audio = Soundscape()
  private var notice: Task<Void, Never>?
  private(set) var ticks = 0
  private var lastSound = -10
  fileprivate var lastReact = -30
  private var blocked = false
  private var file = URL.applicationSupportDirectory.appendingPathComponent("Watch-v1.json")
  private var backup: URL { file.appendingPathExtension("backup") }

  init() {
    run = Campaign()
    #if DEBUG
      if let token = ProcessInfo.processInfo.environment["WATCH_TEST_SAVE"] {
        file = URL.temporaryDirectory.appendingPathComponent("test-" + token)
      }
      if ProcessInfo.processInfo.arguments.contains("-demo") {
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        run.profile.clears = [0, 1]
        run.depart(2)
        run.profile.hero = .mage
        run.profile.auto = true
        run.battle.gold = 260
        let spots = [Point(543, 300), Point(543, 545), Point(543, 700), Point(543, 1110)]
        for (p, t) in zip(spots, [Tower.archer, .kiln, .rime, .storm]) {
          run.battle.build(t, at: p, profile: run.profile)
        }
        run.battle.start()
      }
      if ProcessInfo.processInfo.arguments.contains("-showcase") {
        // A reproducible encounter for reviewing silhouettes and status effects on a phone.
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        run.profile.clears = [0, 1, 2]
        run.profile.renown = 300
        run.profile.book.runes = [.galeheart, .crown]
        run.profile.socket(.galeheart)
        run.profile.socket(.crown)
        run.depart(0, heroic: true)
        run.battle.gold = 3000
        for (t, at, path, ranks) in [
          (Tower.archer, Point(330, 520), 0, 3), (.rime, Point(700, 665), 1, 2),
          (.kiln, Point(520, 1000), 0, 1), (.storm, Point(800, 450), 1, 3),
        ] {
          if run.battle.build(t, at: at, profile: run.profile) {
            for _ in 0..<ranks { run.battle.upgrade(run.battle.forts.count - 1, path) }
          }
        }
        run.battle.wave = 2
        run.battle.start()
        for (kind, distance, lane) in [
          (Foe.warden, 320.0, 0), (.mender, 280, 1), (.wisp, 760, 0),
          (.warden, 875, 0), (.mender, 650, 1), (.wisp, 1050, 1),
        ] {
          run.battle.serial += 1
          run.battle.units.append(Unit(id: run.battle.serial, kind: kind, maxHP: 650, hp: 650,
            lane: lane, distance: distance, shield: 650 * kind.shield, tick: 2))
        }
      }
      if ProcessInfo.processInfo.arguments.contains("-haul") {
        // A disposable save that has just won Thornvale's Night watch for the first time.
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        run.profile.clears = [0, 1, 2]
        run.profile.renown = 70
        run.profile.book.runes = [.ricochet, .glacial]
        run.profile.book.sinceLegend = Ledger.legendLimit - 1
        run.depart(3)
        run.battle.wave = 4
        run.battle.lives = 12
        run.battle.kills = 40
        run.battle.phase = .won
        run.settle(roll: 42, chance: 0, pick: 2)
      }
      if ProcessInfo.processInfo.arguments.contains("-veteran") {
        // A disposable level 10 save with runes to socket and Heroic roads open.
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        run.profile.clears = Set(0..<9)
        run.profile.renown = 360
        run.profile.book.runes = [.ricochet, .seeker, .pitch, .phoenix, .shackle, .coil, .skyforge, .halo]
        run.profile.socket(.seeker)
        run.profile.socket(.phoenix)
        run.depart(0, heroic: true)
      }
      if ProcessInfo.processInfo.arguments.contains("-delve") {
        // A disposable late-game save: all roads cleared, rank 5, one delve done.
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        run.profile.clears = Set(0..<10)
        run.profile.renown = 140
        run.profile.owned = [.compass, .prism, .lantern]
        run.profile.second = .prism
        run.profile.hero = .mage
        run.depart(10)
      }
    #endif
    if FileManager.default.fileExists(atPath: file.path)
      || FileManager.default.fileExists(atPath: backup.path)
    {
      if let saved = read(file) ?? read(backup) {
        run = saved
      } else {
        blocked = true
        note = "Save unreadable • playing without saving"
      }
    }
    field.game = self
    field.loadMap()
    if run.battle.finished { page = .report }
    if let message = run.returnToCamp(now: Date()) {
      campText = message
      page = .camp
      save()
    }
  }

  func soundtrack() {
    let enabled = run.profile.music && foreground
    Task { await audio.soundtrack(enabled) }
  }

  private func read(_ url: URL) -> Campaign? {
    guard let data = try? Data(contentsOf: url),
      let saved = try? JSONDecoder().decode(Campaign.self, from: data),
      saved.version == 2, saved.profile.open(saved.battle.mission.id),
      (0...saved.battle.mission.waves).contains(saved.battle.wave)
    else { return nil }
    return saved
  }
  func save() {
    guard !blocked else { return }
    do {
      try FileManager.default.createDirectory(
        at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      if foreground { run.lastSeen = Date() }
      let data = try JSONEncoder().encode(run)
      try data.write(to: file, options: .atomic)
      try data.write(to: backup, options: .atomic)
    } catch { note = "Couldn’t save • check device storage" }
  }
  func lifecycle(_ phase: ScenePhase) {
    foreground = phase == .active
    field.resetClock()
    if phase == .background {
      wasAway = true
      run.lastSeen = Date()
      save()
    }
    if phase == .active, wasAway {
      wasAway = false
      if let message = run.returnToCamp(now: Date()) {
        campText = message
        page = .camp
        save()
      }
    }
    soundtrack()
    refresh()
  }
  func refresh() { objectWillChange.send() }
  func feedback(_ key: String = "click_001", haptic: Bool = false) {
    if run.profile.sound { Task { await audio.play(key) } }
    if haptic && run.profile.haptics { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
  }
  func tell(_ message: String, for seconds: Double = 2.6) {
    notice?.cancel()
    note = message
    refresh()
    notice = Task { [weak self] in
      try? await Task.sleep(for: .seconds(seconds))
      guard !Task.isCancelled else { return }
      self?.note = ""
      self?.refresh()
    }
  }
  func changed() {
    field.drawForts()
    refresh()
    save()
  }
  func show(_ p: Page?) {
    page = p ?? (run.battle.finished ? .report : nil)
    field.resetClock()
    feedback()
    refresh()
  }
  func travel(_ id: Int, vigil: Bool = false, heroic: Bool = false, confirm: Bool = true) {
    guard run.profile.open(id) else { return }
    if confirm && run.battle.wave > 0 && !run.battle.finished {
      destination = Mission(id: id, vigil: vigil)
      if heroic { destination.heroic = true }
      show(.abandon)
      return
    }
    run.depart(id, vigil: vigil, heroic: heroic)
    selected = nil
    armed = nil
    pick = nil
    page = nil
    speed = 1
    note = ""
    field.loadMap()
    field.resetClock()
    changed()
  }
  /// Taps and drags on the field. While placing, the ghost follows the finger, lifted above it
  /// during a drag so it stays visible. Releasing builds there if the ground allows it.
  func touch(_ p: Point, dragging: Bool, ended: Bool) {
    guard let t = pick else {
      if ended { select(at: p) }
      return
    }
    let spot = dragging ? Point(p.x, p.y - 110) : p
    ghost = spot
    if ended {
      ghost = nil
      if !run.battle.canPlace(t, at: spot) {
        tell(placementProblem(t, spot))
        field.drawForts()
      } else {
        build(t, spot)
      }
      return
    }
    field.drawForts()
  }
  private func placementProblem(_ t: Tower, _ p: Point) -> String {
    let b = run.battle
    if b.forts.contains(where: { $0.at.distance(p) < Layout.footprint * 2 }) {
      return "Too close to another tower"
    }
    switch b.layout.ground(p) {
    case .water: return "Only Frost can stand on water"
    case .blocked: return "Can’t build on the road or obstacles"
    default: return "Need \(t.cost) gold for \(t.name)"
    }
  }
  func select(at p: Point) {
    let near = run.battle.forts.indices.min {
      run.battle.forts[$0].at.distance(p) < run.battle.forts[$1].at.distance(p)
    }
    if let near, run.battle.forts[near].at.distance(p) < 60 {
      select(near)
    } else {
      select(nil)
    }
  }
  func select(_ i: Int?) {
    pick = nil
    armed = nil
    selected = selected == i ? nil : i
    feedback()
    field.drawForts()
    refresh()
  }
  func choose(_ t: Tower) {
    guard run.profile.has(t) else {
      tell("Clear \(t == .storm ? "Thornvale" : "Cinder Abbey") to unlock \(t.name)")
      return
    }
    selected = nil
    armed = nil
    pick = pick == t ? nil : t
    feedback()
    field.drawForts()
    refresh()
  }
  private func build(_ t: Tower, _ p: Point) {
    guard run.battle.build(t, at: p, profile: run.profile) else {
      tell(placementProblem(t, p))
      return
    }
    pick = nil
    note = ""
    feedback("confirmation_001", haptic: true)
    changed()
  }
  /// The first tap on an upgrade explains it; a second tap buys it.
  func upgrade(_ i: Int, _ path: Int) {
    guard let next = run.battle.forts[i].next(path) else { return }
    if armed?.0 != i || armed?.1 != path {
      armed = (i, path)
      feedback()
      refresh()
      return
    }
    guard run.battle.upgrade(i, path) else {
      tell("Need \(next.cost) gold for \(next.name)")
      return
    }
    armed = nil
    feedback("confirmation_001", haptic: true)
    changed()
  }
  func sell(_ i: Int) {
    run.battle.sell(i, run.profile)
    selected = nil
    armed = nil
    feedback("confirmation_001")
    changed()
  }
  func start() {
    guard run.battle.phase == .ready else { return }
    guard !run.battle.forts.isEmpty else {
      tell("Choose a tower, then tap open ground")
      return
    }
    run.battle.start()
    selected = nil
    armed = nil
    pick = nil
    note = ""
    feedback("glass_001", haptic: true)
    changed()
  }
  func cast() {
    if run.battle.phase != .fighting {
      show(.guild)
      return
    }
    let profile = run.profile
    let effects = run.battle.cast(profile)
    guard !effects.isEmpty else { return }
    field.effects(effects)
    discover(effects)
    field.sync()
    feedback("glass_001", haptic: true)
    changed()
  }
  func step() {
    let before = run.battle.phase
    let profile = run.profile
    let events = run.battle.advance(profile)
    field.effects(events)
    ticks += 1
    discover(events)
    if profile.sound, ticks - lastSound >= 6,
      events.contains(where: {
        if case .shot = $0 { return true }
        return false
      })
    {
      Task { await audio.play("spark") }
      lastSound = ticks
    }
    if before != run.battle.phase {
      if run.battle.finished {
        run.settle(roll: .random(in: 0..<100), chance: .random(in: 0..<100), pick: .random(in: 0..<60))
        page = .report
        feedback(run.battle.phase == .won ? "reward" : "error_002", haptic: true)
      } else if run.battle.phase == .ready {
        feedback("confirmation_001")
      }
      changed()
    } else if ticks % 6 == 0 {
      refresh()
      if ticks % 300 == 0 { save() }
    }
    if events.contains(where: {
      if case .breach = $0 { return true }
      return false
    }) {
      feedback("error_002", haptic: true)
    }
  }
}

extension Game {
  /// First sightings of reactions and foes are announced and pay a little renown.
  fileprivate func discover(_ events: [Effect]) {
    for event in events {
      if case .arrival(let kind) = event, run.profile.discover("foe." + kind.rawValue) {
        tell("New foe • " + kind.hint, for: 4.5)
        feedback("rare")
      }
      guard case .reaction(let r, _) = event else { continue }
      if run.profile.sound, ticks - lastReact >= 10 {
        lastReact = ticks
        Task { await audio.play("react") }
      }
      if run.profile.discover("reaction." + r.rawValue) {
        tell("Discovered • \(r.name) • +5 renown", for: 4)
        feedback("epic", haptic: true)
      }
    }
  }
}

@main struct Elderwatch: App {
  @StateObject private var game = Game()
  @Environment(\.scenePhase) private var phase
  var body: some Scene {
    WindowGroup {
      WatchView(game: game)
        .preferredColorScheme(.dark)
        .statusBarHidden()
        .onAppear { game.soundtrack() }
        .onChange(of: phase) { _, value in game.lifecycle(value) }
    }
  }
}
