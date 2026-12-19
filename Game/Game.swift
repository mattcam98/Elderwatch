import AVFoundation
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
  /// The path number `armed` carries while the Elder rite is being read, after the two upgrade paths.
  static let rite = 2
  /// The speed button steps from 1× up to this, then back to 1×.
  static let topSpeed = 3
  var page: Page?
  var destination = Mission()
  var speed = 1
  var campText = ""
  private(set) var isAnnouncement = false
  var note = "" { didSet { if note.isEmpty { isAnnouncement = false } } }
  var foreground = true
  private var wasAway = false
  var reducedMotion: Bool { UIAccessibility.isReduceMotionEnabled || run.profile.economy }
  var active: Bool { foreground && page == nil && !run.battle.finished }
  var fps: Int {
    // Placing and inspecting towers need smooth feedback even between waves.
    if run.battle.phase != .fighting && pick == nil && selected == nil { return 20 }
    let hot = ProcessInfo.processInfo.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue
    return run.profile.economy || hot || ProcessInfo.processInfo.isLowPowerModeEnabled ? 30 : 60
  }
  // Prepared generators answer within a frame; a fresh one can take tens of milliseconds.
  private let tap = UIImpactFeedbackGenerator(style: .light)
  private let thud = UIImpactFeedbackGenerator(style: .heavy)
  private let warn = UINotificationFeedbackGenerator()
  private var lastHaptic = 0.0
  /// At most one haptic every 80 ms, so a burst of breaches or cracks stays one clear pulse.
  private func buzz(_ fire: () -> Void) {
    guard run.profile.haptics else { return }
    let now = CACurrentMediaTime()
    guard now - lastHaptic >= 0.08 else { return }
    lastHaptic = now
    fire()
  }
  /// Called when a finger lands on the field or a wave starts.
  func prepareHaptics() {
    guard run.profile.haptics else { return }
    tap.prepare()
  }
  private var dragging = false
  private var lastHud = 0.0
  private var lastHudKey = [Int]()
  /// Everything the battle HUD shows that changes during a wave.
  private var hud: [Int] {
    let b = run.battle
    return [
      b.gold, b.lives, b.units.count, b.pending.count, b.wave, Int(ceil(b.cooldown)), b.silenced ? 1 : 0,
      b.betweenPacks ? Int(ceil(b.spawnIn)) : -1, Int(ceil(b.rest)), income ?? -1,
      b.units.first.map { $0.kind.index } ?? -1, b.pending.first.map { $0.index } ?? -1,
      selected.flatMap { b.forts.indices.contains($0) && b.forts[$0].deadshotReady ? 1 : 0 } ?? -1,
    ] + glory
  }
  /// The Bellsong, chain, Eclipse and the boss bar.
  private var glory: [Int] {
    let b = run.battle
    var key: [Int] = [Int(b.bellsong), b.chain, Int(ceil(b.eclipse ?? 0))]
    if let boss = b.units.first(where: { $0.kind == .boss }) {
      let health: Int = Int(boss.hp / boss.maxHP * 100)
      let stagger: Int = Int(boss.stagger / 5)
      key += [health, stagger, boss.reeling > 0 ? 1 : 0, boss.wrath, Int(boss.shield)]
    }
    return key
  }
  fileprivate let audio = Soundscape()
  private var notice: Task<Void, Never>?
  private(set) var ticks = 0
  private var paid = 0, paidUntil = 0
  var income: Int? { ticks < paidUntil ? paid : nil }
  private var lastSound = -10
  fileprivate var lastReact = -30
  private var lastCrit = -1.0
  private var blocked = false
  #if DEBUG
    private var stress = false
  #endif
  private var file = URL.applicationSupportDirectory.appendingPathComponent("Watch-v1.json")
  private var backup: URL { file.appendingPathExtension("backup") }

  init() {
    run = Campaign()
    #if DEBUG
      for face in ["CinzelRoman-Bold", "AlegreyaSans-Medium", "AlegreyaSans-Bold", "AlegreyaSans-Black"] {
        assert(UIFont(name: face, size: 16) != nil, "Unregistered font: " + face)
      }
      if let token = ProcessInfo.processInfo.environment["WATCH_TEST_SAVE"] {
        file = URL.temporaryDirectory.appendingPathComponent("test-" + token)
      }
      if ProcessInfo.processInfo.arguments.contains("-demo") {
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        run.profile.clears = [0, 1]
        run.depart(2)
        run.profile.armory.worn[0].arm = .staff
        run.profile.auto = true
        run.battle.gold = 260
        let spots = [Point(543, 300), Point(543, 545), Point(543, 700), Point(543, 1110)]
        for (p, t) in zip(spots, [Tower.archer, .kiln, .rime, .storm]) {
          run.battle.build(t, at: p, profile: run.profile)
        }
        run.battle.start()
      }
      // -parade shows the first five families at every rank; -parade2 the three unlockable ones.
      let later = ProcessInfo.processInfo.arguments.contains("-parade2")
      if later || ProcessInfo.processInfo.arguments.contains("-parade") {
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        for (x, kind) in Tower.allCases.dropFirst(later ? 5 : 0).prefix(5).enumerated() {
          for (y, pair) in Fort.rankPairs.prefix(8).enumerated() where y != 4 {
            var f = Fort(kind: kind, at: Point(Double(108 + x * 216), Double(180 + (y > 4 ? y - 1 : y) * 195)))
            f.ranks = pair
            run.battle.forts.append(f)
          }
        }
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
          (.warden, 875, 0), (.mender, 650, 1), (.wisp, 1050, 1), (.ram, 470, 1),
        ] {
          run.battle.serial += 1
          run.battle.units.append(Unit(id: run.battle.serial, kind: kind, maxHP: 650, hp: 650,
            lane: lane, distance: distance, shield: 650 * kind.shield, tick: 2))
        }
        // A boss arrives shortly after, to review its telegraph and the hit stop when it falls.
        run.battle.pending.insert(.boss, at: 0)
        run.battle.spawnIn = 1.5
        // A full Bellsong to call Ascension, and a Legend and an Elite to review their stars.
        run.battle.song = Battle.songMax
        if run.battle.forts.count >= 2 {
          run.battle.forts[0].slain = 150
          run.battle.forts[1].slain = 60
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
      if ProcessInfo.processInfo.arguments.contains("-stress") {
        // The worst case for profiling: 16 ranked towers of every kind on the Deep Choir,
        // with the road kept at 130 tough foes. No hearts are lost and nothing is saved.
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        run.profile.clears = Set(0..<9)
        run.profile.renown = 400
        run.depart(8)
        run.battle.mission.trial = true
        run.battle.gold = 1_000_000
        let kinds: [Tower] = [.archer, .kiln, .rime, .storm, .sun, .thorn, .ballista, .belfry]
        var spots = [Point]()
        for y in stride(from: 120.0, to: 1330, by: 46) {
          for x in stride(from: 90.0, to: 1000, by: 46) {
            let p = Point(x, y), gap = run.battle.layout.road(p)
            if gap > 100 && gap < 150 && run.battle.layout.ground(p) == .open { spots.append(p) }
          }
        }
        var n = 0
        for (i, p) in spots.enumerated() where n < 16 && i % 3 == 0 {
          if run.battle.build(kinds[n % 8], at: p, profile: run.profile) {
            for path in [n % 2, 1 - n % 2] {
              for _ in 0..<(path == n % 2 ? 3 : 1) { run.battle.upgrade(run.battle.forts.count - 1, path) }
            }
            n += 1
          }
        }
        run.battle.wave = 11
        run.battle.start()
        stress = true
        speed = 2
      }
      if let flag = ProcessInfo.processInfo.arguments.firstIndex(of: "-long") {
        // A disposable save deep in Thornvale's Long Watch: a ranked defence with one Elder, gold for
        // another rite and the next wave ready. A number after the flag picks the wave, 20 otherwise,
        // and a second picks the land, which then has a single Archer. A test that names its own save
        // keeps it, so the watch can be reopened.
        let numbers = ProcessInfo.processInfo.arguments.dropFirst(flag + 1).prefix(2).prefix { Int($0) != nil }.compactMap { Int($0) }
        if ProcessInfo.processInfo.environment["WATCH_TEST_SAVE"] == nil {
          file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        }
        let land = numbers.count > 1 ? min(Land.allCases.count - 1, max(0, numbers[1])) : 0
        run.profile.clears = Set(0..<9)
        run.profile.renown = 300
        run.depart(land, march: true)
        run.battle.gold = 100_000
        // Kind, spot, the finished path, ranks on it and on the other path.
        let posts: [(Tower, Point, Int, Int, Int)] = [
          (.archer, Point(376, 544), 0, 3, 1), (.kiln, Point(520, 1000), 0, 3, 1),
          (.rime, Point(700, 665), 1, 3, 1), (.storm, Point(900, 1000), 0, 3, 1),
          (.sun, Point(640, 560), 0, 3, 1), (.thorn, Point(190, 1000), 0, 3, 0),
          (.ballista, Point(250, 480), 0, 3, 1), (.belfry, Point(496, 904), 1, 3, 1),
          (.archer, Point(616, 1000), 1, 3, 1), (.kiln, Point(800, 450), 1, 2, 0),
        ]
        for (kind, spot, path, deep, side) in posts where land == 0 {
          guard run.battle.build(kind, at: spot, profile: run.profile) else { continue }
          let i = run.battle.forts.count - 1
          for _ in 0..<deep { run.battle.upgrade(i, path) }
          for _ in 0..<side { run.battle.upgrade(i, 1 - path) }
        }
        // Another land gets one ranked Archer on the first open ground, so its wave can start.
        if land != 0 {
          search: for y in stride(from: 400.0, through: 1100, by: 100) {
            for x in stride(from: 150.0, through: 950, by: 100)
            where run.battle.build(.archer, at: Point(x, y), profile: run.profile) {
              for _ in 0..<3 { run.battle.upgrade(0, 0) }
              break search
            }
          }
        }
        let next = numbers.first ?? 20
        run.battle.wave = min(run.battle.mission.waves, max(1, next)) - 1
        run.battle.kills = run.battle.wave * 18
        // The first Archer has fought the whole watch and already stands as Elder.
        if !run.battle.forts.isEmpty {
          run.battle.forts[0].slain = 64
          run.battle.ordain(0)
        }
        run.battle.gold = 1500
      }
      if ProcessInfo.processInfo.arguments.contains("-delve") {
        // A disposable late-game save: all roads cleared, rank 5, one delve done.
        file = URL.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        run.profile.clears = Set(0..<10)
        run.profile.renown = 140
        // Migrated from the old mage, talents and relics, so it also exercises the version 2 path.
        run.profile.migrate(Legacy(hero: .mage, talents: [.mage: 1], owned: [.compass, .prism, .lantern], second: .prism))
        run.depart(10)
      }
    #endif
    if FileManager.default.fileExists(atPath: file.path)
      || FileManager.default.fileExists(atPath: backup.path)
    {
      if let saved = read(file) ?? read(backup) {
        run = saved
        // A save taken mid-wave reopens paused, so the fight never resumes before the player is ready.
        if run.battle.phase == .fighting { page = .options }
      } else if newerSave(file) || newerSave(backup) {
        // A later version wrote this save. Keep it untouched for that version.
        blocked = true
        note = "Save from a newer version • playing without saving"
      } else {
        // Keep the unreadable files for inspection and start again rather than never saving.
        for url in [file, backup] where FileManager.default.fileExists(atPath: url.path) {
          let kept = url.appendingPathExtension("corrupt")
          try? FileManager.default.removeItem(at: kept)
          try? FileManager.default.moveItem(at: url, to: kept)
        }
        note = "Save unreadable • starting a new watch"
      }
    }
    field.game = self
    field.loadMap()
    Task { [audio] in await audio.preload() }
    // Music resumes after Siri, an alarm or a call that never sent the app to the background.
    NotificationCenter.default.addObserver(
      forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
    ) { [weak self] note in
      let ended = (note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt) == AVAudioSession.InterruptionType.ended.rawValue
      guard ended else { return }
      Task { @MainActor in self?.soundtrack() }
    }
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

  private func newerSave(_ url: URL) -> Bool {
    struct Stamp: Decodable { let version: Int }
    guard let data = try? Data(contentsOf: url), let stamp = try? JSONDecoder().decode(Stamp.self, from: data)
    else { return false }
    return stamp.version > Campaign.format
  }
  private func read(_ url: URL) -> Campaign? {
    guard let data = try? Data(contentsOf: url),
      let saved = try? JSONDecoder().decode(Campaign.self, from: data),
      saved.version == Campaign.format, saved.profile.open(saved.battle.mission.id),
      (0...saved.battle.mission.waves).contains(saved.battle.wave)
    else { return nil }
    return saved
  }
  /// Saves run on a serial queue: encoding a crowded battle takes several milliseconds,
  /// which would otherwise land in a frame. Leaving the app waits for the write to finish.
  private let disk = DispatchQueue(label: "com.mattcam.Elderwatch.save", qos: .utility)
  func save(waiting: Bool = false) {
    guard !blocked else { return }
    if foreground { run.lastSeen = Date() }
    let snapshot = run, file = file, backup = backup
    let write: @Sendable () -> Void = { [weak self] in
      do {
        let fm = FileManager.default
        try fm.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(snapshot)
        // The backup holds the previous good save, so one bad write can't take both.
        if fm.fileExists(atPath: file.path) {
          try? fm.removeItem(at: backup)
          try? fm.copyItem(at: file, to: backup)
        }
        try data.write(to: file, options: .atomic)
      } catch {
        Task { @MainActor in self?.note = "Couldn’t save • check device storage" }
      }
    }
    if waiting { disk.sync(execute: write) } else { disk.async(execute: write) }
  }

  func lifecycle(_ phase: ScenePhase) {
    foreground = phase == .active
    field.resetClock()
    if phase != .active {
      // A call, Control Centre or the app switcher pauses a fight behind the pause menu,
      // so it does not resume the instant the game is back.
      if run.battle.phase == .fighting && page == nil { page = .options }
      if phase == .inactive {
        run.lastSeen = Date()
        save(waiting: true)
      }
    }
    UIApplication.shared.isIdleTimerDisabled = phase == .active && run.battle.phase == .fighting
    if phase == .background {
      wasAway = true
      run.lastSeen = Date()
      save(waiting: true)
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
    if haptic { buzz { tap.impactOccurred() } }
  }
  // A real-time limit keeps the same headroom at 1× and 2× and coalesces multi-target crits.
  func critical(at now: TimeInterval) {
    guard run.profile.sound, now - lastCrit >= 0.34 else { return }
    lastCrit = now
    Task { await audio.play("crit") }
  }

  /// A boss arrives: a horn and a warning tap.
  func alarm() {
    if run.profile.sound { Task { await audio.play("horn") } }
    buzz { warn.notificationOccurred(.warning) }
    thud.prepare()
  }
  /// A boss falls: a heavy thud under the hit stop.
  func impact() {
    if run.profile.sound { Task { await audio.play("slam") } }
    buzz { thud.impactOccurred(intensity: 1) }
  }
  /// Discoveries wait their turn, so several at once each get read.
  private var announcements = [(String, Double)]()
  func announce(_ message: String, for seconds: Double) {
    if note.isEmpty {
      tell(message, for: seconds, discovery: true)
    } else {
      announcements.append((message, seconds))
    }
  }
  func tell(_ message: String, for seconds: Double = 2.6, discovery: Bool = false) {
    isAnnouncement = discovery
    notice?.cancel()
    note = message
    refresh()
    notice = Task { [weak self] in
      // Discoveries wait while a menu, tower selection or placement hint covers the ticker.
      var remaining = seconds
      while remaining > 0 && !Task.isCancelled {
        let slice = discovery ? min(remaining, 0.25) : remaining
        try? await Task.sleep(for: .seconds(slice))
        guard let self else { return }
        if !discovery || (self.active && self.selected == nil && self.pick == nil) { remaining -= slice }
      }
      guard !Task.isCancelled, let self else { return }
      if !self.announcements.isEmpty {
        let (next, time) = self.announcements.removeFirst()
        self.tell(next, for: time, discovery: true)
        return
      }
      self.note = ""
      self.refresh()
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
  func travel(
    _ id: Int, vigil: Bool = false, heroic: Bool = false, trial: Bool = false, march: Bool = false, confirm: Bool = true
  ) {
    guard run.profile.open(id) else { return }
    if confirm && run.battle.wave > 0 && !run.battle.finished {
      destination = Mission(id: id, vigil: vigil)
      if heroic { destination.heroic = true }
      if trial { destination.trial = true }
      if march { destination.march = true }
      show(.abandon)
      return
    }
    paidUntil = 0
    run.depart(id, vigil: vigil, heroic: heroic, trial: trial, march: march)
    selected = nil
    armed = nil
    pick = nil
    page = nil
    speed = 1
    note = ""
    notice?.cancel()
    announcements.removeAll()
    field.loadMap()
    field.resetClock()
    changed()
  }
  /// Taps and drags on the field. While placing, the ghost follows the finger, lifted above it
  /// during a drag so it stays visible. Releasing builds there if the ground allows it.
  func touch(_ p: Point, dragging moved: Bool, ended: Bool) {
    guard let t = pick else {
      if ended { select(at: p) }
      return
    }
    // Once a gesture becomes a drag it stays one, so the ghost doesn't jump back under the finger.
    if ghost == nil { dragging = false; prepareHaptics() }
    dragging = dragging || moved
    let spot = settle(t, dragging ? Point(p.x, p.y - 110) : p)
    ghost = spot
    if ended {
      ghost = nil
      dragging = false
      if !run.battle.canPlace(t, at: spot) {
        tell(placementProblem(t, spot))
        feedback("error_002")
        field.drawGhost()
      } else {
        build(t, spot)
      }
      return
    }
    field.drawGhost()
  }
  /// Forgiveness for fingers: a spot just off open ground (a road edge, a tree, a neighbour's
  /// footprint) moves to the nearest buildable point within a few map units. The ghost shows
  /// the moved spot, so what you see is where the tower lands.
  private func settle(_ t: Tower, _ p: Point) -> Point {
    let b = run.battle
    if b.canPlace(t, at: p) { return p }
    for r in Swift.stride(from: 8.0, through: 32, by: 8) {
      let found = (0..<12).map { k -> Point in
        let a = Double(k) * .pi / 6
        return Point(p.x + cos(a) * r, p.y + sin(a) * r)
      }.first { b.canPlace(t, at: $0) }
      if let found { return found }
    }
    return p
  }
  private func placementProblem(_ t: Tower, _ p: Point) -> String {
    let b = run.battle
    if b.forts.contains(where: { $0.at.distance(p) < Layout.footprint * 2 }) {
      return "Too close to another tower"
    }
    switch b.layout.ground(p) {
    case .water: return "Only Frost can build on water"
    case .blocked: return "Choose open ground"
    default: return "Need \(t.cost - b.gold) more gold for \(t.name)"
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
    if let road = t.unlock.map({ Mission(id: $0) }), !run.profile.has(t) {
      tell("Clear \(road.place) • \(road.name) to unlock \(t.name)")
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
    if !isAnnouncement { note = "" }
    feedback("confirmation_001", haptic: true)
    changed()
  }
  /// The first tap on an upgrade explains it; a second tap buys it.
  func upgrade(_ i: Int, _ path: Int) {
    if armed?.0 != i || armed?.1 != path {
      if !isAnnouncement { note = "" }
      armed = (i, path)
      feedback()
      refresh()
      return
    }
    // Mastered abilities and the path limit can be inspected without buying anything.
    guard run.battle.forts.indices.contains(i), let next = run.battle.forts[i].next(path) else {
      armed = nil
      refresh()
      return
    }
    guard run.battle.upgrade(i, path) else {
      tell("Need \(next.cost - run.battle.gold) more gold for \(next.name)")
      return
    }
    armed = nil
    if !isAnnouncement { note = "" }
    feedback("confirmation_001", haptic: true)
    changed()
    field.upgraded(i, path: path)
  }
  /// The Elder rite follows the upgrades: the first tap explains it or says what it waits for, a
  /// second tap pays for it.
  func ordain(_ i: Int) {
    if armed?.0 != i || armed?.1 != Self.rite {
      if !isAnnouncement { note = "" }
      armed = (i, Self.rite)
      feedback()
      refresh()
      return
    }
    // Quiet states (too early, a path unfinished, another Elder) only explain themselves.
    let rite = run.battle.rite(i)
    if case .poor(let cost) = rite {
      tell("Need \(cost - run.battle.gold) more gold for the Elder rite")
      return
    }
    armed = nil
    guard case .ready = rite, run.battle.ordain(i) else {
      refresh()
      return
    }
    if !isAnnouncement { note = "" }
    feedback("legendary", haptic: true)
    changed()
    field.ordained(i)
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
    UIApplication.shared.isIdleTimerDisabled = foreground
    prepareHaptics()
    field.supportPulse(.storm)
    selected = nil
    armed = nil
    pick = nil
    if !isAnnouncement { note = "" }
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
  /// Spends a full Bellsong on Ascension: the Great Bell falls and the Eclipse begins.
  func ascend() {
    guard run.battle.phase == .fighting else { return }
    guard run.battle.songReady else {
      tell("The Bellsong fills with kills, crits, reactions and chains")
      feedback("error_002")
      return
    }
    let effects = run.battle.ascend(run.profile)
    guard !effects.isEmpty else { return }
    field.effects(effects)
    discover(effects)
    field.sync()
    feedback("legendary")
    buzz { thud.impactOccurred(intensity: 1) }
    changed()
  }
  func showIncome(_ amount: Int) {
    paid = amount
    // Three seconds of battle, and at least a second and a half on the clock at 3×.
    paidUntil = ticks + Int(max(3, 1.5 * Double(speed)) / Battle.step)
  }
  func step() {
    let before = run.battle.phase
    let profile = run.profile
    let events = run.battle.advance(profile)
    field.effects(events)
    ticks += 1
    #if DEBUG
      if stress {
        // Keep the road jammed; a long-lived crowd exercises effects, numbers and statuses.
        let kinds: [Foe] = [.goblin, .wolf, .golem, .shade, .warden, .wisp, .mender, .golemling]
        var lane = ticks % 2
        while run.battle.units.count < 130 {
          let kind = kinds[(run.battle.serial) % kinds.count]
          run.battle.serial += 1
          lane = 1 - lane
          run.battle.units.append(Unit(id: run.battle.serial, kind: kind, maxHP: 4000, hp: 4000,
            lane: lane, distance: Double.random(in: 0...60), shield: 4000 * kind.shield, tick: 2))
        }
        run.battle.pending = [.goblin]
        run.battle.spawnIn = 100
      }
    #endif
    discover(events)
    // Ticks pass faster at 3×; the gap grows with them so shots sound no more often than at 2×.
    if profile.sound, ticks - lastSound >= max(6, 3 * speed),
      events.contains(where: {
        if case .shot = $0 { return true }
        return false
      })
    {
      Task { await audio.play("spark") }
      lastSound = ticks
    }
    if before != run.battle.phase {
      // The screen may sleep again whenever no wave is being fought.
      UIApplication.shared.isIdleTimerDisabled = foreground && run.battle.phase == .fighting
      if run.battle.finished {
        run.settle(roll: .random(in: 0..<100), chance: .random(in: 0..<100), pick: .random(in: 0..<60))
        notice?.cancel()
        announcements.removeAll()
        page = .report
        feedback(run.battle.phase == .won ? "reward" : "error_002", haptic: true)
      } else if run.battle.phase == .ready {
        field.supportPulse(.sun)
        showIncome(run.battle.clearGold(profile))
        feedback("confirmation_001")
      } else if run.battle.phase == .fighting {
        field.supportPulse(.storm)
      }
      changed()
    } else {
      // The HUD redraws at most five times a second, and only when something it shows changed.
      // A full SwiftUI pass costs several milliseconds on a phone, more than a simulation step.
      let now = CACurrentMediaTime()
      if now - lastHud >= 0.2 {
        lastHud = now
        let key = hud
        if key != lastHudKey {
          lastHudKey = key
          refresh()
        }
      }
      // About every ten seconds of real time, whatever the speed.
      if ticks % (300 * max(1, speed)) == 0 { save() }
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
    let previousLevel = run.profile.level
    for event in events {
      // Heavy arrivals and broken shells get their own sounds, so they stand out in a crowd.
      // The first sighting already announces itself, so the rumble starts from the second.
      if case .arrival(.ram) = event, run.battle.mission.sandbox || run.profile.book.seen.contains("foe.ram") { feedback("rumble", haptic: true) }
      if case .crack = event { feedback("crack", haptic: true) }
      switch event {
      case .streak(let count, _):
        feedback(count >= 50 ? "legendary" : count >= 25 ? "epic" : "rare")
      case .promote(_, let stars):
        feedback(stars == 3 ? "legendary" : "levelup", haptic: true)
      case .wrath:
        alarm()
        feedback("rumble")
      case .stagger:
        feedback("slam", haptic: true)
      case .songFull:
        feedback("epic", haptic: true)
        announce("The Bellsong is full • tap the bell to Ascend", for: 3)
      case .lastStand:
        alarm()
        feedback("legendary", haptic: true)
        announce("Last Stand • the bells answer. Ascend!", for: 3.5)
      case .finale:
        feedback("slam")
      default: break
      }
      if case .arrival(let kind) = event, !run.battle.mission.sandbox, run.profile.discover("foe." + kind.rawValue) {
        announce("New foe • " + run.battle.mission.hint(kind, wave: run.battle.wave), for: 3.5)
        if kind != .boss { feedback("rare") }
      }
      // A champion enters the codex the first time one marches, like any foe. Only waves that field
      // champions are searched; the wave preview already carries the hint.
      if case .arrival = event, !run.battle.mission.elites(run.battle.wave).isEmpty {
        for unit in run.battle.units {
          guard let trait = unit.trait, run.profile.discover("elite." + trait.rawValue) else { continue }
          announce("New champion • " + trait.name, for: 3)
          feedback("rare")
        }
      }
      guard case .reaction(let r, _) = event else { continue }
      if run.profile.sound, ticks - lastReact >= max(10, 5 * speed) {
        lastReact = ticks
        Task { await audio.play("react") }
      }
      // The training yard gives no rewards, so its sightings are not recorded.
      if !run.battle.mission.sandbox, run.profile.discover("reaction." + r.rawValue) {
        announce("\(r.name) • +5 renown", for: 3.5)
        feedback("epic", haptic: true)
      }
    }
    let level = run.profile.level
    if level > previousLevel {
      announce("Level \(level) • " + Level.unlocks(level).joined(separator: " • "), for: 4)
      feedback("levelup", haptic: true)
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
