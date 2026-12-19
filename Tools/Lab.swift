import Foundation

/// The balance lab: thousands of headless watches on the real rules in Core, played by bots that
/// stand for the ways people play. It measures what Tests/Balance.swift doesn't: how long a watch
/// lasts, when the first upgrade, the first committed path and the first rank 3 arrive, how much of
/// the fight is left after that, where gate health is lost, and which upgrade path earns its gold.
///
///   Tools/lab.sh                       every bot on every road, fresh and geared, 3 seeds each
///   Tools/lab.sh --runs 20             20 seeds each
///   Tools/lab.sh --seed-base 100       seeds 100 and up: watches no tuning has seen
///   Tools/lab.sh --missions 0,3,6      some roads only
///   Tools/lab.sh --bots Rush,Beginner  some bots only
///   Tools/lab.sh --kits fresh,heroic   fresh, geared, heroic
///   Tools/lab.sh --paths               play each tower's two paths against each other
///   Tools/lab.sh --vigil 40            how deep each bot gets into an endless vigil, up to wave 40
///   Tools/lab.sh --long                the Long Watch on each land
///   Tools/lab.sh --tuning tuning.json  with numbers overridden (see Core/Tuning.swift)
///   Tools/lab.sh --json runs.jsonl     also write one JSON line per watch
///   Tools/lab.sh --score               print one line of scores for an optimiser (see Tools/tune.py)
///
/// Bots place towers where they cover the most lane, as Tests/Balance.swift does. They buy between
/// waves and once a second during them, cast the Warden's skill on a crowd or a boss, and call
/// Ascension when the Bellsong is full. Results are scripted outcomes, not human win rates.
@main enum Lab {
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

  enum Kit: String, CaseIterable, Codable { case fresh, geared, heroic }
  enum Play { case spam, rush, balanced, econ, beginner }

  struct Bot {
    let name: String
    /// The way of playing this bot stands for.
    let stands: String
    let deck: [Tower]
    let plan: [(Tower, Int)]
    let arm: Arm?
    let play: Play
    var set: GearSet {
      switch arm {
      case .bell: return .bellwarden
      case .bow: return .huntsman
      case .staff: return .rimeward
      case nil: return plan.first?.0 == .kiln ? .pyre : .huntsman
      }
    }
    var perk: Perk { [.toll, .quickdraw, .frostbite][(arm ?? .bell).index] }
  }

  static let mixed: [Tower] = [.archer, .kiln, .rime, .storm, .sun]
  static let mixedPlan: [(Tower, Int)] = [(.archer, 0), (.kiln, 1), (.rime, 1), (.storm, 0), (.sun, 1)]
  static let bots = [
    Bot(name: "Spam", stands: "Low-cost tower spam", deck: [.archer], plan: [(.archer, 1), (.archer, 0)],
      arm: nil, play: .spam),
    Bot(name: "Rush", stands: "Maximum-rank rushing", deck: [.archer, .kiln, .rime, .storm],
      plan: [(.archer, 0), (.kiln, 1), (.rime, 1), (.storm, 0)], arm: .bow, play: .rush),
    Bot(name: "Bell", stands: "Balanced towers, bell kit", deck: mixed, plan: mixedPlan, arm: .bell, play: .balanced),
    Bot(name: "Bow", stands: "Balanced towers, bow kit", deck: mixed, plan: mixedPlan, arm: .bow, play: .balanced),
    Bot(name: "Staff", stands: "Balanced towers, staff kit", deck: mixed, plan: mixedPlan, arm: .staff, play: .balanced),
    Bot(name: "Splash", stands: "Splash damage specialisation", deck: [.kiln, .storm, .kiln, .ballista, .rime],
      plan: [(.kiln, 0), (.storm, 0), (.ballista, 1), (.rime, 0)], arm: .staff, play: .balanced),
    Bot(name: "Economy", stands: "Economy first (Tithe)", deck: [.archer, .sun, .kiln, .archer, .rime],
      plan: [(.sun, 1), (.archer, 1), (.kiln, 1), (.rime, 1)], arm: .bell, play: .econ),
    Bot(name: "Beginner", stands: "Randomised beginner decisions", deck: [], plan: [], arm: .bell, play: .beginner),
  ]

  struct Run: Codable {
    var mission: Int, kit: Kit, bot: String, seed: Int
    var vigil = false, long = false
    var won = false, stalled = false
    var lives = 0, wave = 0, waves = 0
    /// Combat seconds at 1×, in total and by wave.
    var seconds = 0.0
    var waveSeconds = [Double]()
    /// Gate health lost by wave, before anything mends it, and gold earned by wave (bounties,
    /// supplies and the clear).
    var leaks = [Int]()
    var income = [Int]()
    /// Hearts the Warden mended over the whole watch.
    var mended = 0
    /// The wave of the first upgrade, the first rank 2 (which commits the tower to a path) and the
    /// first rank 3 on a path that fights. Dawn's Tithe is an early purchase that pays gold, not a
    /// finished defence, so it doesn't count.
    var firstUpgrade: Int?, firstCommit: Int?, firstMax: Int?
    /// Combat seconds when the first rank 3 arrived.
    var firstMaxAt: Double?
    var towers = [String: Int]()
    var kills = [String: Int]()
    var spent = [String: Int]()
    /// Upgrades bought, as tower.path.rank.
    var upgrades = [String: Int]()
    var unspent = 0, casts = 0, ascensions = 0, maxed = 0
    /// The wave of the first Elder rite, and Elders standing at the end.
    var firstElder: Int?
    var elders = 0
    /// The share of combat fought with at least one rank 3 tower.
    var maxShare: Double { firstMaxAt.map { seconds > 0 ? (seconds - $0) / seconds : 0 } ?? 0 }
  }

  // MARK: The player

  static func samples(_ layout: Layout) -> [Point] {
    layout.paths.flatMap { road in stride(from: 0.0, to: road.length, by: 20).map(road.at) }
  }

  /// Valid spots for a tower, best lane coverage first.
  static func spots(_ b: Battle, _ t: Tower, _ p: Profile, _ lane: [Point]) -> [(Double, Point)] {
    var found = [(Double, Point)]()
    for y in stride(from: 40.0, to: Layout.height - 40, by: 24) {
      for x in stride(from: 40.0, to: Layout.width - 40, by: 24) {
        let q = Point(x, y)
        guard b.canPlace(t, at: q) else { continue }
        let r = b.reach(t, at: q, p) * 0.92
        var score = Double(lane.filter { $0.distance(q) <= r }.count)
        if t == .sun { score += Double(b.forts.filter { $0.at.distance(q) <= 200 }.count) * 4 }
        if score > 0 { found.append((score, q)) }
      }
    }
    return found.sorted { $0.0 > $1.0 }
  }

  static func kit(_ bot: Bot, _ p: Profile, _ id: Int, geared: Bool) -> Gear {
    let ilvl = p.reached
    let rarity: Rarity = id >= 3 || p.book.heroics.count > 0 ? (geared ? .epic : .rare) : geared ? .rare : .uncommon
    if id == 0 && !geared {
      var starter = Gear.starter
      starter.worn[0].arm = bot.arm ?? .bell
      return starter
    }
    func item(_ slot: Slot, _ stats: [Stat], perk: Perk? = nil, set: GearSet? = nil) -> Item {
      Item(slot: slot, rarity: rarity, ilvl: ilvl, stats: Array(stats.prefix(rarity.lines)),
        arm: slot == .weapon ? bot.arm ?? .bell : nil, perk: rarity >= .epic ? perk : nil,
        set: rarity >= .epic ? set : nil)
    }
    var worn = [item(.weapon, [.focus, .might], perk: bot.perk), item(.charm, [.haste, .precision], perk: .compass)]
    worn[1].perk = .compass
    for (slot, stats) in [(Slot.helm, [Stat.reach, .precision]), (.gloves, [.haste, .might]), (.mantle, [.fortune, .reach])]
    where p.unlocked(slot) {
      worn.append(item(slot, stats, set: bot.set))
    }
    return Gear(worn: worn, serial: worn.count)
  }

  /// The profile a player would plausibly bring to this road.
  static func profile(_ bot: Bot, _ id: Int, _ kit: Kit, endgame: Bool) -> Profile {
    var p = Profile()
    let heroic = kit == .heroic
    p.clears = Set(0..<(endgame || heroic ? 9 : min(id, 9)))
    p.renown = 20 * p.clears.count
    if kit != .fresh {
      p.renown += 30 + (heroic ? 150 : 0)
      let cap: Rarity = heroic || endgame || id >= 6 ? .legendary : id >= 3 ? .epic : .rare
      var towers = [Tower]()
      for t in (bot.deck.isEmpty ? mixed : bot.deck) where !towers.contains(t) && p.has(t) { towers.append(t) }
      for t in towers.prefix(p.sockets) {
        let rune = Rune.allCases.filter { $0.tower == t && $0.rarity <= cap }.last!
        p.book.runes.insert(rune)
        p.socket(rune)
      }
    }
    p.gear = Self.kit(bot, p, endgame ? 8 : id, geared: kit != .fresh)
    return p
  }

  struct Job {
    var mission: Int, kit: Kit, bot: Bot, seed: Int
    var vigil = 0
    var long = false
    var ascend = true
  }

  static func play(_ job: Job) -> Run {
    let bot = job.bot
    var rng = Seeded(state: UInt64(job.seed) &* 0x2545_F491_4F6C_DD1D &+ UInt64(job.mission) &+ 77)
    // A fresh Long Watch is played the day it opens, with whatever its land's Pilgrimage left the
    // Warden. A geared one is played from the end of the campaign.
    let endgame = job.vigil > 0 || (job.long && job.kit != .fresh)
    var p = profile(bot, job.long && !endgame ? job.mission + 1 : job.mission, job.kit, endgame: endgame)
    if job.long && !endgame {
      p.clears = Set(0...job.mission)
      // Every first clear finds a rune, so the Warden who opens a watch has one for each road
      // behind her, as far as her sockets go. Rare ones: the common find.
      var towers = [Tower]()
      for t in (bot.deck.isEmpty ? mixed : bot.deck) where !towers.contains(t) && p.has(t) { towers.append(t) }
      for t in towers.prefix(min(p.sockets, p.clears.count)) {
        if let rune = Rune.allCases.first(where: { $0.tower == t && $0.rarity == .rare }) {
          p.book.runes.insert(rune)
          p.socket(rune)
        }
      }
    }
    var mission = Mission(id: job.mission)
    if job.kit == .heroic { mission.heroic = true }
    if job.vigil > 0 { mission.vigil = true }
    if job.long { mission.march = true }
    var b = Battle(mission: mission)
    b.gold += p.startGold
    // Seed 0 replays the road's own rolls. Other seeds reroll hits and crits.
    if job.seed > 0 { b.attackState = UInt64(job.seed) &* 0x9E37_79B9_7F4A_7C15 }
    let lane = samples(b.layout)
    let roster = p.deck
    let deck = bot.deck.filter { p.has($0) }
    var run = Run(mission: job.mission, kit: job.kit, bot: bot.name, seed: job.seed, vigil: job.vigil > 0, long: job.long)
    run.waves = job.vigil > 0 ? job.vigil : mission.waves
    let cap = bot.play == .spam ? 16 : 14

    func now() -> Int { b.phase == .ready ? b.wave + 1 : b.wave }
    func build(_ kind: Tower, random: Bool = false) -> Bool {
      guard b.gold >= kind.cost, b.forts.count < cap else { return false }
      let found = spots(b, kind, p, lane)
      guard !found.isEmpty else { return false }
      // Seeded runs pick among the best few spots, so no two watches are laid out alike.
      let pick = random ? Int.random(in: 0..<found.count, using: &rng)
        : job.seed == 0 ? 0 : Int.random(in: 0..<min(4, found.count), using: &rng)
      guard b.build(kind, at: found[pick].1, profile: p) else { return false }
      run.towers[kind.rawValue, default: 0] += 1
      return true
    }
    func upgrade(_ i: Int, _ path: Int) -> Bool {
      guard b.upgrade(i, path) else { return false }
      let f = b.forts[i]
      run.upgrades["\(f.kind.rawValue).\(path).\(f.ranks[path])", default: 0] += 1
      if run.firstUpgrade == nil { run.firstUpgrade = now() }
      if f.ranks[path] == 2 && run.firstCommit == nil { run.firstCommit = now() }
      if f.ranks[path] == 3 && run.firstMax == nil && !(f.kind == .sun && path == 1) {
        run.firstMax = now()
        run.firstMaxAt = run.seconds
      }
      return true
    }
    /// The plan's next affordable upgrade, in plan order.
    func planned() -> Bool {
      for (kind, path) in bot.plan {
        if let i = b.forts.indices.first(where: { b.forts[$0].kind == kind && b.forts[$0].next(path) != nil }),
          upgrade(i, path)
        {
          return true
        }
      }
      return false
    }
    /// Once the plan is spent, the first rank of each tower's other path is the last thing to buy.
    func sidegrade() -> Bool {
      for i in b.forts.indices {
        for path in 0...1 where b.forts[i].ranks[path] == 0 && b.forts[i].next(path) != nil {
          if upgrade(i, path) { return true }
        }
      }
      return false
    }
    /// Raises a finished tower to Elder when the rite is open, in plan order. Reports whether gold
    /// should be held back for a rite that is open but not yet affordable.
    func rite() -> (bought: Bool, saving: Bool) {
      guard mission.long, bot.play != .beginner || Bool.random(using: &rng) else { return (false, false) }
      let order = bot.plan.map(\.0) + Tower.allCases
      var saving = false
      for kind in order {
        for i in b.forts.indices where b.forts[i].kind == kind {
          switch b.rite(i) {
          case .ready:
            if b.ordain(i) {
              run.elders += 1
              if run.firstElder == nil { run.firstElder = now() }
              return (true, false)
            }
          case .poor: saving = true
          default: break
          }
        }
      }
      // Hold gold for the rite only once the defence stands on its own.
      return (false, saving && b.forts.count >= 8 && bot.play != .beginner && bot.play != .spam)
    }
    func spend() {
      var spending = true
      while spending {
        spending = false
        let elder = rite()
        if elder.bought {
          spending = true
          continue
        }
        if elder.saving { break }
        switch bot.play {
        case .spam:
          if build(deck[0]) {
            spending = true
          } else if b.forts.count >= cap {
            spending = planned() || sidegrade()
          }
        case .rush:
          if b.forts.count < 2 {
            spending = build(deck[b.forts.count % deck.count])
          } else if let (kind, path) = bot.plan.first(where: { kind, path in
            b.forts.contains { $0.kind == kind && $0.next(path) != nil }
          }) {
            // Save for the path. Nothing else is bought until it is finished.
            let i = b.forts.firstIndex { $0.kind == kind && $0.next(path) != nil }!
            spending = upgrade(i, path)
          } else {
            spending = build(deck[b.forts.count % deck.count]) || sidegrade()
          }
        case .balanced, .econ:
          if bot.play == .econ, b.forts.count >= 2,
            let i = b.forts.firstIndex(where: { $0.kind == .sun && !$0.has(1, 3) })
          {
            // Tithe first: every wave after it pays more.
            spending = upgrade(i, 1)
            break
          }
          if b.forts.count >= 3 { spending = planned() }
          if !spending { spending = build(deck[b.forts.count % deck.count]) }
          if !spending && b.forts.count >= cap { spending = sidegrade() }
        case .beginner:
          // A newcomer builds whatever is in the shop wherever it reaches some road, upgrades at
          // random and sometimes sits on gold.
          switch Int.random(in: 0..<10, using: &rng) {
          case 0..<4: spending = build(roster.randomElement(using: &rng)!, random: true)
          case 4..<8:
            if let i = b.forts.indices.randomElement(using: &rng) {
              spending = upgrade(i, Int.random(in: 0...1, using: &rng))
            }
          default: break
          }
        }
      }
    }

    while !b.finished && b.wave < run.waves {
      spend()
      if b.forts.isEmpty, let kind = roster.first(where: { b.gold >= $0.cost }) { _ = build(kind, random: true) }
      let (purse, hearts, began) = (b.gold + b.forts.map(\.spent).reduce(0, +), b.lives, run.seconds)
      b.start()
      guard b.phase == .fighting else { break }
      var ticks = 0
      var lost = 0
      while b.phase == .fighting {
        ticks += 1
        if ticks >= 18_000 {
          run.stalled = true
          break
        }
        if ticks % 30 == 0 { spend() }
        let gate = b.lives
        _ = b.advance(p)
        lost += max(0, gate - b.lives)
        if bot.arm != nil && b.cooldown <= 0 && (b.units.count >= 6 || b.units.contains { $0.kind == .boss }) {
          if !b.cast(p).isEmpty { run.casts += 1 }
        }
        if job.ascend && b.songReady && (b.units.count >= 8 || b.units.contains { $0.kind == .boss }) {
          _ = b.ascend(p)
        }
        run.seconds += Battle.step
      }
      run.waveSeconds.append(((run.seconds - began) * 10).rounded() / 10)
      run.leaks.append(lost)
      run.mended += lost - (hearts - b.lives)
      run.income.append(b.gold + b.forts.map(\.spent).reduce(0, +) - purse)
      if run.stalled { break }
    }
    run.won = b.phase == .won || (job.vigil > 0 && b.phase != .lost && !run.stalled)
    run.lives = b.lives
    run.wave = b.wave
    run.unspent = b.gold
    run.ascensions = b.ascensions ?? 0
    run.seconds = (run.seconds * 10).rounded() / 10
    if let at = run.firstMaxAt { run.firstMaxAt = (at * 10).rounded() / 10 }
    for f in b.forts {
      run.kills[f.kind.rawValue, default: 0] += f.kills
      run.spent[f.kind.rawValue, default: 0] += f.spent
      if f.ranks.max() == 3 { run.maxed += 1 }
    }
    return run
  }

  // MARK: Reports

  static func parallel(_ jobs: [Job]) -> [Run] {
    var out = [Run?](repeating: nil, count: jobs.count)
    let lock = NSLock()
    DispatchQueue.concurrentPerform(iterations: jobs.count) { n in
      let r = play(jobs[n])
      lock.lock()
      out[n] = r
      lock.unlock()
    }
    return out.map { $0! }
  }

  static func pad(_ s: String, _ n: Int) -> String { s.padding(toLength: n, withPad: " ", startingAt: 0) }
  static func median(_ v: [Double]) -> Double? {
    guard !v.isEmpty else { return nil }
    let s = v.sorted()
    return s.count % 2 == 1 ? s[s.count / 2] : (s[s.count / 2 - 1] + s[s.count / 2]) / 2
  }
  static func show(_ v: Double?, _ digits: Int = 1) -> String { v.map { String(format: "%.\(digits)f", $0) } ?? "–" }
  static func percent(_ part: Int, _ whole: Int) -> String { whole == 0 ? "–" : "\(Int((Double(part) / Double(whole) * 100).rounded()))%" }

  static func winTable(_ runs: [Run], _ names: [String], title: String, counts: Bool = false) {
    print("\n" + title)
    print(pad("road", 7) + names.map { pad($0, 10) }.joined() + "routes")
    let ids = Set(runs.map(\.mission)).sorted()
    var totals = [String: (Int, Int)]()
    for id in ids {
      var row = pad(String(id), 7)
      var routes = 0
      for name in names {
        let mine = runs.filter { $0.mission == id && $0.bot == name }
        let wins = mine.filter(\.won).count
        totals[name] = ((totals[name]?.0 ?? 0) + wins, (totals[name]?.1 ?? 0) + mine.count)
        // A route is a way of playing that wins more often than not.
        if wins * 2 > mine.count { routes += 1 }
        row += pad(counts ? "\(wins)/\(mine.count)" : percent(wins, mine.count), 10)
      }
      print(row + String(routes))
    }
    print(pad("all", 7) + names.map { name in
      let (wins, played) = totals[name] ?? (0, 0)
      return pad(counts ? "\(wins)/\(played)" : percent(wins, played), 10)
    }.joined())
  }

  /// The pacing of a watch, from the runs that won it.
  static func pacing(_ runs: [Run], title: String) {
    print("\n" + title)
    print(pad("road", 7) + pad("waves", 7) + pad("minutes", 9) + pad("+rests", 8) + pad("upgrade", 9) + pad("commit", 8)
      + pad("rank 3", 8) + pad("at rank 3", 11) + pad("maxed", 7) + pad("unspent", 9) + pad("elder", 7) + pad("elders", 8)
      + pad("lost", 6) + "mended")
    for id in Set(runs.map(\.mission)).sorted() {
      let won = runs.filter { $0.mission == id && $0.won && $0.bot != "Beginner" }
      guard let waves = won.first?.waves else {
        print(pad(String(id), 7) + "no wins")
        continue
      }
      let minutes = median(won.map { $0.seconds / 60 })
      print(pad(String(id), 7) + pad(String(waves), 7) + pad(show(minutes), 9)
        + pad(show(minutes.map { $0 + Double(waves - 1) * Battle.restTime / 60 }), 8)
        + pad(show(median(won.compactMap { $0.firstUpgrade.map(Double.init) }), 0), 9)
        + pad(show(median(won.compactMap { $0.firstCommit.map(Double.init) }), 0), 8)
        + pad(show(median(won.compactMap { $0.firstMax.map(Double.init) }), 0), 8)
        + pad(show(median(won.filter { $0.firstMaxAt != nil }.map { $0.maxShare * 100 }), 0) + "%", 11)
        + pad(show(median(won.map { Double($0.maxed) }), 0), 7)
        + pad(show(median(won.map { Double($0.unspent) }), 0), 9)
        + pad(show(median(won.compactMap { $0.firstElder.map(Double.init) }), 0), 7)
        + pad(show(median(won.map { Double($0.elders) }), 0), 8)
        + pad(show(median(won.map { Double($0.leaks.reduce(0, +)) }), 0), 6)
        + show(median(won.map { Double($0.mended) }), 0))
    }
  }

  /// Mean hearts lost on each wave, among the watches that reached it. A watch that has already
  /// fallen says nothing about the waves after.
  static func toll(_ runs: [Run]) -> [Double] {
    let waves = runs.map(\.leaks.count).max() ?? 0
    return (0..<waves).map { w in
      let there = runs.filter { $0.leaks.count > w }
      return Double(there.map { $0.leaks[w] }.reduce(0, +)) / Double(there.count)
    }
  }
  /// The wave that takes the largest share of the hearts a watch loses, and that share.
  static func wall(_ runs: [Run]) -> (wave: Int, share: Double)? {
    let mean = toll(runs)
    let all = mean.reduce(0, +)
    guard all > 0, let most = mean.indices.max(by: { mean[$0] < mean[$1] }) else { return nil }
    return (most + 1, mean[most] / all)
  }

  /// Waves that take far more gate health than the rest of their road.
  static func spikes(_ runs: [Run], title: String) {
    print("\n" + title)
    var any = false
    for id in Set(runs.map(\.mission)).sorted() {
      let mine = runs.filter { $0.mission == id && $0.bot != "Beginner" }
      let mean = toll(mine)
      guard !mean.isEmpty else { continue }
      let road = mean.reduce(0, +) / Double(mean.count)
      let sharp = mean.enumerated().filter { $0.element >= 1 && $0.element > road * 2.5 }
      let ends = Dictionary(grouping: mine.filter { !$0.won }, by: \.wave).mapValues(\.count)
        .sorted { ($0.value, -$0.key) > ($1.value, -$1.key) }.prefix(2).map { "w\($0.key)×\($0.value)" }
      if !sharp.isEmpty || !ends.isEmpty {
        any = true
        let worst = wall(mine)
        print(pad(String(id), 7) + "hearts lost per wave "
          + mean.map { String(format: "%.1f", $0) }.joined(separator: " ")
          + (sharp.isEmpty ? "" : "  spike " + sharp.map { "w\($0.offset + 1)" }.joined(separator: ","))
          + (worst.map { "  worst w\($0.wave) with \(Int(($0.share * 100).rounded()))% of the hearts" } ?? "")
          + (ends.isEmpty ? "" : "  lost at " + ends.joined(separator: " ")))
      }
    }
    if !any { print("none") }
  }

  /// Plays each tower's two paths against each other in the same mixed defence, on every road
  /// the tower can join. A path that wins far less than its sibling is not earning its gold.
  static func paths(_ ids: [Int], _ kits: [Kit], seeds: Range<Int>) -> [Run] {
    var jobs = [Job]()
    for t in Tower.allCases {
      for path in 0...1 {
        let rest: [Tower] = [.archer, .kiln, .rime].filter { $0 != t }
        let deck = [t, rest[0], rest[1], t]
        let bot = Bot(name: "\(t.rawValue).\(path)", stands: t.pathNames[path], deck: deck,
          plan: [(t, path), (rest[0], rest[0] == .archer ? 0 : 1), (rest[1], 1)], arm: .bell, play: .rush)
        for id in ids where id > (t.unlock ?? -1) {
          for kit in kits where kit != .heroic || id < 9 {
            for seed in seeds { jobs.append(Job(mission: id, kit: kit, bot: bot, seed: seed)) }
          }
        }
      }
    }
    let runs = parallel(jobs)
    print("\nPaths: each led by its tower in a mixed defence, rushed to rank 3 (\(runs.count) watches)")
    print(pad("tower", 10) + pad("path", 11) + pad("wins", 7) + pad("hearts", 8) + pad("kills/100g", 12) + "verdict")
    for t in Tower.allCases {
      var rate = [Double]()
      var lines = [String]()
      for path in 0...1 {
        let mine = runs.filter { $0.bot == "\(t.rawValue).\(path)" }
        let wins = mine.filter(\.won).count
        rate.append(mine.isEmpty ? 0 : Double(wins) / Double(mine.count))
        let hearts = mine.isEmpty ? 0 : Double(mine.map(\.lives).reduce(0, +)) / Double(mine.count)
        let kills = mine.map { $0.kills[t.rawValue] ?? 0 }.reduce(0, +)
        let gold = mine.map { $0.spent[t.rawValue] ?? 0 }.reduce(0, +)
        lines.append(pad(t.name, 10) + pad(t.pathNames[path], 11) + pad(percent(wins, mine.count), 7)
          + pad(show(hearts), 8) + pad(show(gold == 0 ? nil : Double(kills) / Double(gold) * 100), 12))
      }
      for path in 0...1 {
        let gap = rate[1 - path] - rate[path]
        print(lines[path] + (gap >= 0.25 ? "trails its sibling by \(Int((gap * 100).rounded())) points" : ""))
      }
    }
    return runs
  }

  static func main() {
    setvbuf(stdout, nil, _IONBF, 0)
    var args = Array(CommandLine.arguments.dropFirst())
    func flag(_ name: String) -> Bool {
      guard let k = args.firstIndex(of: name) else { return false }
      args.remove(at: k)
      return true
    }
    func value(_ name: String) -> String? {
      guard let k = args.firstIndex(of: name), k + 1 < args.count else { return nil }
      let v = args[k + 1]
      args.removeSubrange(k...k + 1)
      return v
    }
    // A misspelt option must never look like a result: a lab that ran nothing scores a perfect zero.
    func refuse(_ why: String) -> Never {
      print(why)
      exit(2)
    }
    func number(_ name: String) -> Int? {
      guard let text = value(name) else { return nil }
      guard let n = Int(text), n >= 0 else { refuse("\(name) wants a whole number, not \(text)") }
      return n
    }
    func list<T>(_ name: String, _ known: (String) -> T?) -> [T]? {
      value(name)?.split(separator: ",").map { word in
        guard let found = known(String(word)) else { refuse("\(name) doesn't know \(word)") }
        return found
      }
    }
    if let file = value("--tuning") {
      do {
        try Tuning.load(URL(fileURLWithPath: file))
      } catch {
        print("Can't read \(file): \(error)")
        exit(2)
      }
    }
    if flag("--defaults") {
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
      print(String(decoding: try! encoder.encode(Tuning()), as: UTF8.self))
      return
    }
    let count = number("--runs") ?? 3
    let base = number("--seed-base") ?? 0
    let seeds = base..<base + count
    let long = flag("--long")
    let ids = list("--missions") { Int($0).flatMap { (0..<12).contains($0) ? $0 : nil } } ?? Array(long ? 0..<3 : 0..<12)
    let kits = list("--kits") { Kit(rawValue: $0) } ?? [.fresh, .geared]
    let chosen = list("--bots") { name in bots.first { $0.name == name } } ?? bots
    let json = value("--json")
    let vigil = number("--vigil") ?? 0
    let ascend = !flag("--no-ascend")
    let score = flag("--score")
    let byPath = flag("--paths")
    if !args.isEmpty { refuse("Unknown or unfinished option: " + args.joined(separator: " ")) }
    // The game only starts a Long Watch on a land's Pilgrimage, and never a Heroic one.
    if long && (kits.contains(.heroic) || ids.contains { $0 > 2 }) {
      refuse("A Long Watch is played on missions 0 to 2 with the fresh or geared kit")
    }
    if count == 0 || ids.isEmpty || kits.isEmpty || chosen.isEmpty { refuse("Nothing to play") }
    let started = Date()
    var all = [Run]()

    if byPath {
      all = paths(ids, kits.filter { $0 != .heroic }, seeds: seeds)
    } else if vigil > 0 {
      let jobs = ids.filter { $0 < 3 }.flatMap { id in
        chosen.flatMap { bot in seeds.map { Job(mission: id, kit: .geared, bot: bot, seed: $0, vigil: vigil, ascend: ascend) } }
      }
      all = parallel(jobs)
      print("\nEndless vigil, geared, to wave \(vigil): median wave reached (\(all.count) watches)")
      print(pad("land", 7) + chosen.map { pad($0.name, 10) }.joined())
      for id in Set(all.map(\.mission)).sorted() {
        print(pad(String(id), 7) + chosen.map { bot in
          pad(show(median(all.filter { $0.mission == id && $0.bot == bot.name }.map { Double($0.wave) }), 0), 10)
        }.joined())
      }
    } else {
      var jobs = [Job]()
      for kit in kits {
        for id in ids where kit != .heroic || id < 9 {
          for bot in chosen {
            for seed in seeds { jobs.append(Job(mission: id, kit: kit, bot: bot, seed: seed, long: long, ascend: ascend)) }
          }
        }
      }
      all = parallel(jobs)
      if score {
        print(long ? Vigil(all).line : Score(all).line)
      } else {
        for kit in kits {
          let mine = all.filter { $0.kit == kit }
          let label = (long ? "Long Watch, " : "") + kit.rawValue
          winTable(mine, chosen.map(\.name), title: "Wins, \(label) (\(mine.count) watches, seeds \(seeds.lowerBound) to \(seeds.upperBound - 1))", counts: long)
          if long {
            print("\nMedian wave reached, \(label)")
            for id in Set(mine.map(\.mission)).sorted() {
              print(pad(String(id), 7) + chosen.map { bot in
                pad(show(median(mine.filter { $0.mission == id && $0.bot == bot.name }.map { Double($0.wave) }), 0), 10)
              }.joined())
            }
          }
          pacing(mine, title: "Pacing of winning watches, \(label): medians")
          spikes(mine, title: "Where gate health is lost, \(label)")
        }
        let stalled = all.filter(\.stalled)
        print("\nStalled waves: \(stalled.count)" + stalled.prefix(5).map { " \($0.bot)@\($0.mission)w\($0.wave)" }.joined())
      }
    }
    if let json {
      let encoder = JSONEncoder()
      encoder.outputFormatting = [.sortedKeys]
      let lines = all.map { String(decoding: try! encoder.encode($0), as: UTF8.self) }.joined(separator: "\n")
      try? (lines + "\n").write(toFile: json, atomically: true, encoding: .utf8)
    }
    if !score {
      print(String(format: "\n%d watches in %.1f s", all.count, Date().timeIntervalSince(started)))
    }
  }

  /// The Long Watch's targets as one line of numbers. A Warden who has only just opened it should
  /// reach its second half and fall; one back from the end of the campaign should win with hearts
  /// lost along the way, in one sitting, with the Elder rite arriving mid-watch and no wave a wall.
  struct Vigil {
    var fresh = 0.0, geared = 0.0, lands = 0.0, hearts = 0.0, narrow = 0.0, novice = 0.0, minutes = 0.0
    var wall = 0.0, rite = 0.0
    var total: Double { fresh + geared + lands + hearts + narrow + novice + minutes + wall + rite }
    var line: String {
      String(format: "score %.4f fresh %.4f geared %.4f lands %.4f hearts %.4f narrow %.4f novice %.4f minutes %.4f wall %.4f rite %.4f",
        total, fresh, geared, lands, hearts, narrow, novice, minutes, wall, rite)
    }
    init(_ runs: [Run]) {
      let narrowBots: Set = ["Rush", "Splash"], outside: Set = ["Beginner", "Spam"]
      let able = runs.filter { !outside.contains($0.bot) && !narrowBots.contains($0.bot) }
      func rate(_ r: [Run]) -> Double { r.isEmpty ? 0 : Double(r.filter(\.won).count) / Double(r.count) }
      let waves = Double(runs.first?.waves ?? 40)
      let ids = Set(runs.map(\.mission)).sorted()
      let new = able.filter { $0.kit == .fresh }, old = able.filter { $0.kit == .geared }
      // A rounded defence wins about three in ten the day the watch opens and seven in ten from the
      // end of the campaign, on every land alike.
      if !new.isEmpty { fresh = abs(rate(new) - 0.3) }
      if !old.isEmpty {
        geared = abs(rate(old) - 0.7)
        let each = ids.map { id in rate(old.filter { $0.mission == id }) }
        lands = ((each.max() ?? 0) - (each.min() ?? 0)) * 0.4
        let won = old.filter(\.won)
        // A win should cost hearts along the way, won back or not: four or more in the middle watch.
        if !won.isEmpty { hearts = max(0, 4 - (median(won.map { Double($0.leaks.reduce(0, +)) }) ?? 0)) / 12 * 0.5 }
        if let first = median(won.compactMap { $0.firstElder.map(Double.init) }) {
          rite = (max(0, 18 - first) + max(0, first - 25)) / waves
        } else {
          rite = 0.25
        }
      }
      for mine in [new, old] where !mine.isEmpty {
        let cells = Double(ids.count * ([new, old].filter { !$0.isEmpty }.count))
        for id in ids {
          let here = mine.filter { $0.mission == id }
          // One sitting on every land, whoever wins it.
          if let m = median(here.filter(\.won).map { $0.seconds / 60 }) {
            minutes += (max(0, m - 25) / 25 + max(0, 15 - m) / 15) / cells
          }
          // No single wave should take most of the hearts, on any land, for either Warden. The last
          // wave is left out: its boss ends the watch at the gate by design.
          let short = here.map { r -> Run in
            var r = r
            if r.leaks.count == r.waves { r.leaks.removeLast() }
            return r
          }
          if let worst = Lab.wall(short) { wall += max(0, worst.share - 0.3) / cells }
        }
      }
      // A narrow defence, all height or all splash, should get past the second boss and rarely win.
      let thin = runs.filter { narrowBots.contains($0.bot) && $0.kit == .geared }
      if !thin.isEmpty {
        narrow = max(0, rate(thin) - 0.3) + max(0, 0.5 - (median(thin.map { Double($0.wave) }) ?? 0) / waves)
      }
      // A newcomer should see the Elder rite open before falling, on the first watch they can
      // play as much as on the last.
      for id in ids {
        let novices = runs.filter { $0.bot == "Beginner" && $0.kit == .fresh && $0.mission == id }
        if !novices.isEmpty {
          let reached = (median(novices.map { Double($0.wave) }) ?? 0) / waves
          novice += (max(0, 0.4 - reached) + max(0, reached - 0.75)) * 0.5 / Double(ids.count)
        }
      }
    }
  }

  /// One line of numbers an optimiser can steer by. Every term is a distance from a target, so
  /// lower is better and zero means every target holds.
  struct Score {
    var routes = 0.0, dominance = 0.0, beginner = 0.0, pace = 0.0, spikes = 0.0
    var total: Double { routes + dominance + beginner + pace + spikes }
    var line: String {
      String(format: "score %.4f routes %.4f dominance %.4f beginner %.4f pace %.4f spikes %.4f",
        total, routes, dominance, beginner, pace, spikes)
    }
    init(_ runs: [Run]) {
      let ids = Set(runs.map(\.mission)).sorted()
      let names = Set(runs.map(\.bot)).filter { $0 != "Beginner" }.sorted()
      guard !ids.isEmpty, !names.isEmpty else { return }
      func rate(_ pick: (Run) -> Bool) -> Double {
        let mine = runs.filter(pick)
        return mine.isEmpty ? 0 : Double(mine.filter(\.won).count) / Double(mine.count)
      }
      for id in ids {
        // Every road wants at least three ways to win it, and none that wins it for free.
        let won = names.filter { name in rate { $0.mission == id && $0.bot == name } > 0.5 }.count
        routes += Double(max(0, 3 - won)) / Double(ids.count)
        // A newcomer should win the early roads sometimes and the late ones rarely.
        let novice = rate { $0.mission == id && $0.bot == "Beginner" }
        let want = max(0.1, 0.7 - Double(id) * 0.08)
        beginner += abs(novice - want) / Double(ids.count) * 0.5
        // Rank 3 by the first 60% of the waves, with at least half the fight still to come.
        let wins = runs.filter { $0.mission == id && $0.won && $0.bot != "Beginner" }
        if let first = median(wins.compactMap { $0.firstMax.map(Double.init) }), let waves = wins.first?.waves {
          pace += max(0, first / Double(waves) - 0.6) / Double(ids.count)
          pace += max(0, 0.5 - (median(wins.map(\.maxShare)) ?? 0)) / Double(ids.count)
        }
        let mean = toll(runs.filter { $0.mission == id && $0.bot != "Beginner" })
        if !mean.isEmpty {
          let road = mean.reduce(0, +) / Double(mean.count)
          spikes += Double(mean.filter { $0 >= 1 && $0 > road * 2.5 }.count) / Double(mean.count) / Double(ids.count)
        }
      }
      // No way of playing should win everything, and none should win nothing.
      for name in names {
        let all = rate { $0.bot == name }
        dominance += (max(0, all - 0.9) + max(0, 0.25 - all)) / Double(names.count)
      }
    }
  }
}
