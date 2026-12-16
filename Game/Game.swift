import SpriteKit
import SwiftUI

enum Page { case atlas, guild, forge, journal, options, report, camp, help, abandon }

@MainActor final class Game: ObservableObject {
  var run: Campaign
  let field = Field()
  var site: Int?
  var pick: Tower?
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
  private let audio = Soundscape()
  private var notice: Task<Void, Never>?
  private var ticks = 0
  private var lastSound = -10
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
        for (i, t) in [Tower.archer, .kiln, .rime, .storm].enumerated() {
          run.battle.build(t, at: i, profile: run.profile)
        }
        run.battle.start()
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
      saved.version == 1, saved.profile.open(saved.battle.mission.id),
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
  func tell(_ message: String) {
    notice?.cancel()
    note = message
    refresh()
    notice = Task { [weak self] in
      try? await Task.sleep(for: .seconds(2.6))
      guard !Task.isCancelled else { return }
      self?.note = ""
      self?.refresh()
    }
  }
  func changed() {
    field.drawSites()
    refresh()
    save()
  }
  func show(_ p: Page?) {
    page = p ?? (run.battle.finished ? .report : nil)
    field.resetClock()
    feedback()
    refresh()
  }
  func travel(_ id: Int, vigil: Bool = false, confirm: Bool = true) {
    guard run.profile.open(id) else { return }
    if confirm && run.battle.wave > 0 && !run.battle.finished {
      destination = Mission(id: id, vigil: vigil)
      show(.abandon)
      return
    }
    run.depart(id, vigil: vigil)
    site = nil
    pick = nil
    page = nil
    speed = 1
    note = ""
    field.loadMap()
    field.resetClock()
    changed()
  }
  func select(_ i: Int?) {
    if let i, let t = pick, run.battle.forts[i] == nil {
      build(t, i)
      return
    }
    pick = nil
    site = site == i ? nil : i
    feedback()
    field.drawSites()
    refresh()
  }
  func choose(_ t: Tower) {
    guard run.profile.has(t) else {
      tell("Clear \(t == .storm ? "Thornvale" : "Cinder Abbey") to unlock \(t.name)")
      return
    }
    if let i = site {
      build(t, i)
      return
    }
    pick = pick == t ? nil : t
    feedback()
    field.drawSites()
    refresh()
  }
  private func build(_ t: Tower, _ i: Int) {
    guard run.battle.build(t, at: i, profile: run.profile) else {
      tell("Need \(t.cost) gold for \(t.name)")
      return
    }
    pick = nil
    site = nil
    note = ""
    feedback("confirmation_001", haptic: true)
    changed()
  }
  func start() {
    guard run.battle.phase == .ready else { return }
    guard !run.battle.forts.isEmpty else {
      tell("Tap a + site and choose a tower first")
      return
    }
    run.battle.start()
    site = nil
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
        run.settle(roll: .random(in: 0..<100))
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
