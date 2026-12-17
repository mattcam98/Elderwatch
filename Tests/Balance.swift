import Foundation

/// Plays every mission with seven scripted builds. A placement AI picks, for each new tower, the
/// valid spot that covers the most lane (shared and crossing stretches count twice). Each build
/// buys upgrades by its own priorities. Prints remaining gate health, or the wave lost.
@main enum Balance {
  typealias Result = (won: Bool, lives: Int, wave: Int)
  /// SOFT=1 prints every table without stopping at the first failed target, for tuning.
  static let soft = ProcessInfo.processInfo.environment["SOFT"] != nil
  static func check(_ ok: Bool, _ message: @autoclosure () -> String) {
    if soft { if !ok { print("FAIL", message()) } } else { precondition(ok, message()) }
  }
  /// Runs independent scripted battles on every core. Each battle is a pure value.
  static func parallel(_ jobs: [(Int, Style)], _ run: (Int, Style) -> Result) -> [Result] {
    var out = [Result](repeating: (false, 0, 0), count: jobs.count)
    let lock = NSLock()
    DispatchQueue.concurrentPerform(iterations: jobs.count) { n in
      let r = run(jobs[n].0, jobs[n].1)
      lock.lock()
      out[n] = r
      lock.unlock()
    }
    return out
  }
  struct Style {
    let name: String
    let deck: [Tower]
    let plan: [(Tower, Int)]
    /// The weapon the Warden carries; nil never casts.
    let arm: Arm?
    /// Geared runs wear the set that suits the lead tower, and an effect on the weapon.
    var set: GearSet {
      switch plan[0].0 {
      case .archer, .ballista: return .huntsman
      case .kiln, .thorn: return .pyre
      case .sun: return .bellwarden
      default: return .rimeward
      }
    }
    var perk: Perk { [.toll, .quickdraw, .frostbite][(arm ?? .bell).index] }
  }
  static let styles = [
    Style(name: "Archers", deck: [.archer], plan: [(.archer, 0), (.archer, 1)], arm: nil),
    Style(name: "Embers", deck: [.kiln], plan: [(.kiln, 0), (.kiln, 1)], arm: nil),
    Style(name: "Frost+Storm", deck: [.rime, .storm, .storm, .rime],
      plan: [(.storm, 1), (.rime, 0), (.storm, 0)], arm: .staff),
    Style(name: "Marksmen", deck: [.archer, .kiln, .archer, .rime],
      plan: [(.archer, 0), (.kiln, 1), (.rime, 1)], arm: .bow),
    Style(name: "Siege", deck: [.kiln, .archer, .rime, .kiln, .sun],
      plan: [(.kiln, 1), (.rime, 1), (.archer, 1)], arm: .bell),
    Style(name: "Beacon", deck: [.archer, .sun, .archer, .kiln, .archer],
      plan: [(.sun, 1), (.archer, 1), (.kiln, 0)], arm: .bell),
    Style(name: "Tempest", deck: [.storm, .rime, .kiln, .storm],
      plan: [(.storm, 0), (.rime, 0), (.kiln, 0)], arm: .staff),
  ]

  static func samples(_ layout: Layout) -> [Point] {
    layout.paths.flatMap { road in stride(from: 0.0, to: road.length, by: 20).map(road.at) }
  }

  static func spot(_ b: Battle, _ t: Tower, _ p: Profile, _ lane: [Point]) -> Point? {
    var best: (Double, Point)?
    for y in stride(from: 40.0, to: Layout.height - 40, by: 24) {
      for x in stride(from: 40.0, to: Layout.width - 40, by: 24) {
        let q = Point(x, y)
        guard b.canPlace(t, at: q) else { continue }
        let r = b.reach(t, at: q, p) * 0.92
        var score = Double(lane.filter { $0.distance(q) <= r }.count)
        // Support towers prefer spots near the towers they would help.
        if t == .sun { score += Double(b.forts.filter { $0.at.distance(q) <= 200 }.count) * 4 }
        if score > (best?.0 ?? 0) { best = (score, q) }
      }
    }
    return best?.1
  }

  /// The gear a player would plausibly wear here, with a neutral spread of stats. Fresh: the starter kit on
  /// the first road, uncommon finds next, rares from the Night watches. Geared: one rarity better, and from
  /// the Night watches epics with a weapon effect and the style's set, as bosses then drop. Slots open by level.
  static func kit(_ style: Style, _ p: Profile, _ id: Int, geared: Bool) -> Gear {
    let ilvl = p.reached
    let rarity: Rarity = id >= 3 || p.book.heroics.count > 0 ? (geared ? .epic : .rare) : geared ? .rare : .uncommon
    if id == 0 && !geared {
      var starter = Gear.starter
      starter.worn[0].arm = style.arm ?? .bell
      return starter
    }
    func item(_ slot: Slot, _ stats: [Stat], perk: Perk? = nil, set: GearSet? = nil) -> Item {
      Item(slot: slot, rarity: rarity, ilvl: ilvl, stats: Array(stats.prefix(rarity.lines)),
        arm: slot == .weapon ? style.arm ?? .bell : nil, perk: rarity >= .epic ? perk : nil,
        set: rarity >= .epic ? set : nil)
    }
    var worn = [item(.weapon, [.focus, .might], perk: style.perk), item(.charm, [.haste, .precision], perk: .compass)]
    worn[1].perk = .compass
    for (slot, stats) in [(Slot.helm, [Stat.reach, .precision]), (.gloves, [.haste, .might]), (.mantle, [.fortune, .reach])]
    where p.unlocked(slot) {
      worn.append(item(slot, stats, set: style.set))
    }
    return Gear(worn: worn, serial: worn.count)
  }

  /// Geared runs give the profile the renown, sockets and runes a player would plausibly hold:
  /// rare runes on the first road, epics from the second Pilgrimage tier onwards, legendaries late.
  static func play(_ id: Int, _ style: Style, geared: Bool = false, heroic: Bool = false)
    -> (won: Bool, lives: Int, wave: Int)
  {
    var p = Profile()
    p.clears = Set(0..<min(heroic ? 9 : id, 9))
    p.renown = 20 * p.clears.count  // first-clear renown alone
    if geared {
      p.renown += 30 + (heroic ? 150 : 0)
      let cap: Rarity = heroic || id >= 6 ? .legendary : id >= 3 ? .epic : .rare
      var towers = [Tower]()
      for t in style.deck where !towers.contains(t) && p.has(t) { towers.append(t) }
      for t in towers.prefix(p.sockets) {
        let rune = Rune.allCases.filter { $0.tower == t && $0.rarity <= cap }.last!
        p.book.runes.insert(rune)
        p.socket(rune)
      }
    }
    p.gear = kit(style, p, id, geared: geared)
    var mission = Mission(id: id)
    if heroic { mission.heroic = true }
    var b = Battle(mission: mission)
    b.gold += p.startGold
    let lane = samples(b.layout)
    let deck = style.deck.filter { p.has($0) }
    while !b.finished {
      // Spend: keep three towers before upgrading, then alternate upgrades and new towers.
      var spending = true
      while spending {
        spending = false
        if b.forts.count >= 3 {
          for (kind, path) in style.plan {
            if let i = b.forts.indices.first(where: {
              b.forts[$0].kind == kind && b.forts[$0].next(path) != nil
            }), b.upgrade(i, path) {
              spending = true
              break
            }
          }
        }
        if !spending, b.forts.count < 14 {
          let kind = deck[b.forts.count % deck.count]
          if b.gold >= kind.cost, let q = spot(b, kind, p, lane), b.build(kind, at: q, profile: p) {
            spending = true
          }
        }
      }
      b.start()
      if b.phase == .ready { return (false, b.lives, b.wave) }
      var ticks = 0
      while b.phase == .fighting {
        ticks += 1
        // Ten simulated minutes on one wave means foes are being held in place.
        precondition(ticks < 18_000, "\(style.name) stalled wave \(b.wave) of mission \(id)")
        _ = b.advance(p)
        if style.arm != nil && (b.units.count >= 6 || b.units.contains { $0.kind == .boss }) {
          _ = b.cast(p)
        }
      }
    }
    return (b.phase == .won, b.lives, b.wave)
  }

  static func main() {
    setvbuf(stdout, nil, _IONBF, 0)  // unbuffered: the Windows CRT rejects a zero-size line buffer
    let only = CommandLine.arguments.dropFirst().compactMap { Int($0) }
    table("Fresh", only, minimum: 2) { play($0, $1) }
    table("Geared", only, minimum: 3) { play($0, $1, geared: true) }
    table("Heroic", only.filter { $0 < 9 }, minimum: 2, missions: 0..<9) {
      play($0, $1, geared: true, heroic: true)
    }
    // Keep this separate so the original seven must still meet every route minimum.
    if only.isEmpty {
      let firelight = Style(name: "Firelight", deck: [.kiln, .sun, .kiln, .storm],
        plan: [(.kiln, 0), (.sun, 1), (.storm, 1)], arm: .bell)
      let fire = parallel((0..<12).map { ($0, firelight) }) { play($0, $1, geared: true) }
      let wins = (0..<12).filter { fire[$0].won }
      print("Firelight (geared Ember with Dawn and Storm) wins", wins)
      check(wins.count >= 6, "Ember-led mixed build lost its campaign role")
      newcomers()
      wildcards()
    }
  }

  /// Seeded random builds reach combinations nobody scripted. play() fails on any wave that never ends,
  /// which is how slows, healing and stacked pushback were once found to hold a road forever.
  struct Seeded: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
      state &+= 0x9E37_79B9_7F4A_7C15
      var z = state
      z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
      z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
      return z ^ (z >> 31)
    }
  }
  static func wildcards() {
    var rng = Seeded(state: 7)
    let builds = (0..<60).map { n in
      let deck = Array(Tower.allCases.shuffled(using: &rng).prefix(Int.random(in: 2...4, using: &rng)))
      return Style(name: "Random \(n) \(deck)", deck: deck, plan: deck.map { ($0, Int.random(in: 0...1, using: &rng)) },
        arm: Arm.allCases.randomElement(using: &rng))
    }
    let done = parallel([6, 8].flatMap { id in builds.map { (id, $0) } }) { play($0, $1) }
    let (early, late) = (done.prefix(60).filter(\.won).count, done.suffix(60).filter(\.won).count)
    print("\nRandom builds, fresh: road 6 won by \(early) of 60, road 8 by \(late) of 60")
    // Damage lands on impact, which cost the last road a few random wins (13 to 11 of 60).
    check(early > late && late >= 10, "Random builds: the last road should be harder, not closed")
  }

  /// The Thorn, Ballista and Belfry unlock on roads 3 to 5. Each should lead a winning mixed build
  /// without beating the old roster on its own.
  static let recruits = [
    Style(name: "Thornwood", deck: [.thorn, .kiln, .thorn, .rime],
      plan: [(.thorn, 0), (.kiln, 0), (.rime, 1)], arm: .bell),
    Style(name: "Rampart", deck: [.ballista, .archer, .rime, .ballista],
      plan: [(.ballista, 0), (.rime, 1), (.archer, 1)], arm: .bow),
    Style(name: "Carillon", deck: [.archer, .belfry, .archer, .storm],
      plan: [(.archer, 0), (.belfry, 1), (.storm, 1)], arm: .bell),
    Style(name: "Thorns", deck: [.thorn], plan: [(.thorn, 0), (.thorn, 1)], arm: nil),
    Style(name: "Ballistae", deck: [.ballista], plan: [(.ballista, 0), (.ballista, 1)], arm: nil),
    Style(name: "Bells", deck: [.belfry], plan: [(.belfry, 1), (.belfry, 0)], arm: nil),
  ]
  static func newcomers() {
    for (title, geared) in [("New towers, fresh", false), ("New towers, geared", true)] {
      print("\n" + title)
      print("mission".padding(toLength: 9, withPad: " ", startingAt: 0)
        + recruits.map { $0.name.padding(toLength: 12, withPad: " ", startingAt: 0) }.joined())
      var wins = [Int](repeating: 0, count: recruits.count)
      let jobs = (4..<12).flatMap { id in recruits.map { (id, $0) } }
      let done = parallel(jobs) { id, style in
        guard let road = style.deck.compactMap(\.unlock).max(), id > road else { return (false, -1, 0) }
        return play(id, style, geared: geared)
      }
      for id in 4..<12 {
        var row = String(id).padding(toLength: 9, withPad: " ", startingAt: 0)
        for (k, style) in recruits.enumerated() {
          // The lead tower unlocks on road 3, 4 or 5, so it can join from the next road.
          guard let road = style.deck.compactMap(\.unlock).max(), id > road else {
            row += "–".padding(toLength: 12, withPad: " ", startingAt: 0)
            continue
          }
          let r = done[(id - 4) * recruits.count + k]
          if r.won { wins[k] += 1 }
          row += (r.won ? "♥\(r.lives)" : "✗w\(r.wave)").padding(toLength: 12, withPad: " ", startingAt: 0)
        }
        print(row)
      }
      print("wins     " + wins.map { String($0).padding(toLength: 12, withPad: " ", startingAt: 0) }.joined())
      let won = Dictionary(uniqueKeysWithValues: zip(recruits.map(\.name), wins))
      // Each newcomer leads a mixed build that wins most of the roads it can reach.
      for name in ["Thornwood", "Rampart", "Carillon"] {
        check(won[name]! >= (geared ? 5 : 3), "\(name) lost its campaign role (\(title))")
      }
      // Alone, none is stronger than the generalist Archer. The Belfry supports and never wins alone.
      for name in ["Thorns", "Ballistae"] {
        check(won[name]! <= (geared ? 6 : 3), "\(name) alone is too strong (\(title))")
      }
      check(won["Bells"]! == 0, "Belfries alone can win (\(title))")
    }
  }

  static func table(
    _ title: String, _ only: [Int], minimum: Int, missions: Range<Int> = 0..<12,
    _ run: (Int, Style) -> Result
  ) {
    print("\n" + title)
    print("mission".padding(toLength: 9, withPad: " ", startingAt: 0)
      + styles.map { $0.name.padding(toLength: 12, withPad: " ", startingAt: 0) }.joined())
    var wins = [Int](repeating: 0, count: styles.count)
    var flawless = [Int](repeating: 0, count: styles.count)
    var thin = [Int]()
    let ids = missions.filter { only.isEmpty || only.contains($0) }
    let done = parallel(ids.flatMap { id in styles.map { (id, $0) } }, run)
    for (n, id) in ids.enumerated() {
      var row = String(id).padding(toLength: 9, withPad: " ", startingAt: 0)
      var routes = 0
      for k in styles.indices {
        let r = done[n * styles.count + k]
        if r.won {
          routes += 1
          wins[k] += 1
          if r.lives == 12 { flawless[k] += 1 }
        }
        row += (r.won ? "♥\(r.lives)" : "✗w\(r.wave)").padding(toLength: 12, withPad: " ", startingAt: 0)
      }
      print(row + " routes \(routes)")
      if routes < minimum { thin.append(id) }
    }
    print("wins     " + wins.map { String($0).padding(toLength: 12, withPad: " ", startingAt: 0) }.joined())
    print("flawless " + flawless.map { String($0).padding(toLength: 12, withPad: " ", startingAt: 0) }.joined())
    check(thin.isEmpty, "\(title): missions \(thin) have fewer than \(minimum) winning builds")
    if title == "Geared" && only.isEmpty, let archer = styles.firstIndex(where: { $0.name == "Archers" }) {
      check((6..<missions.count).contains(wins[archer]), "Check geared Archer viability or dominance")
    }
    // No single build should win every fresh mission: each needs a counter somewhere.
    if title == "Fresh" && only.isEmpty { check(!wins.contains(missions.count), "Fresh: one build wins every mission") }
    // No build should win everything with gate health to spare.
    check(!flawless.contains(missions.count), "\(title): one build is flawless everywhere")
  }
}
