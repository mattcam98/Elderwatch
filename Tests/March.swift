import Foundation

/// Rules for the Long Watch: its forty waves and four bosses, the foes each ten waves bring, elite
/// traits, the Elder rite, late haste and grit, the Weak aim, its rewards, and the tuning file
/// that holds its numbers.
@main enum March {
  static func foe(_ b: inout Battle, _ kind: Foe, at distance: Double, hp: Double = 400, trait: Trait? = nil) -> Int {
    b.serial += 1
    var u = Unit(id: b.serial, kind: kind, maxHP: hp, hp: hp, lane: 0, distance: distance)
    u.tick = 9
    u.trait = trait
    b.units.append(u)
    return b.units.count - 1
  }
  static func fight(wave: Int = 20, long: Bool = true) -> Battle {
    var b = Battle(mission: long ? Mission(id: 0, march: true) : Mission(id: 3))
    b.phase = .fighting
    b.wave = wave
    b.gold = 5000
    b.pending = [.goblin]
    b.spawnIn = 1e9
    return b
  }
  /// Open ground close beside a lane, so a tower there reaches the road.
  static func spot(_ b: Battle, near distance: Double, _ kind: Tower = .archer) -> Point {
    let lane = b.layout.paths[0].at(distance)
    for r in stride(from: 70.0, through: 200, by: 10) {
      for k in 0..<24 {
        let a = Double(k) * .pi / 12
        let p = Point(lane.x + cos(a) * r, lane.y + sin(a) * r)
        if b.canPlace(kind, at: p) { return p }
      }
    }
    fatalError("No open ground near the lane")
  }
  static func run(_ b: inout Battle, _ p: Profile, seconds: Double) {
    for _ in 0..<Int(seconds / Battle.step) { _ = b.advance(p) }
  }
  /// Health a lone tower takes from a foe held in place, over a few seconds.
  static func harm(_ kind: Tower, ranks: [Int] = [0, 0], to trait: Trait?, foe: Foe = .goblin, elder: Bool = false, _ p: Profile) -> Double {
    var b = fight(wave: 12)
    precondition(b.build(kind, at: spot(b, near: 400, kind), profile: p))
    b.forts[0].ranks = ranks
    if elder { b.forts[0].elder = true }
    let i = Self.foe(&b, foe, at: 400, hp: 100_000, trait: trait)
    for _ in 0..<150 {
      b.units[i].distance = 400
      _ = b.advance(p)
    }
    return 100_000 - b.units[i].hp
  }

  static func main() throws {
    var p = Profile()
    p.clears = Set(0..<9)
    let m = Mission(id: 0, march: true)
    let t = Tuning.live.march

    // MARK: Tuning

    // The defaults are the numbers the game has always shipped.
    precondition(Tower.archer.cost == 45 && Tower.ballista.range == 370 && Tower.belfry.delay == 2.5)
    precondition(Tower.kiln.upgrades[1][2].cost == 240 && Tower.kiln.upgrades[1][2].name == "Meteor")
    precondition(Foe.boss.hp == 627 && Foe.ram.speed == 40 && Foe.golem.armour == 0.42 && Foe.ram.bounty == 10)
    precondition(Battle().gold == 140 && Battle.restTime == 7)
    // The whole table survives a round trip through JSON.
    let sorted = JSONEncoder()
    sorted.outputFormatting = [.sortedKeys]
    let saved = try sorted.encode(Tuning.live)
    let back = try JSONDecoder().decode(Tuning.self, from: saved)
    let again = try sorted.encode(back)
    precondition(again == saved)
    // A file may hold only what it changes. Costs, upgrade prices and curves follow at once.
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("elderwatch-tuning-\(getpid()).json")
    try #"{"towers":{"kiln":{"damage":30,"upgrades":[[50,100,220],[60,110,999]]}},"march":{"waves":30},"economy":{"gold":200}}"#
      .write(to: file, atomically: true, encoding: .utf8)
    try Tuning.load(file)
    precondition(Tower.kiln.damage == 30 && Tower.kiln.upgrades[1][2].cost == 999 && Tower.kiln.cost == 65)
    precondition(Tower.archer.damage == 12 && Mission(id: 0, march: true).waves == 30 && Battle().gold == 200)
    // A misspelt key or a number a battle can't run on is refused by name, and nothing changes.
    for (text, fault) in [
      (#"{"march":{"wavs":30}}"#, "unknown key march.wavs"), (#"{"towers":{"kiln":{"delay":0}}}"#, "kiln needs a positive range and delay"),
      (#"{"march":{"lands":[1,1]}}"#, "march.lands"), (#"{"towers":{"archer":{"upgrades":[[1,2,3]]}}}"#, "archer needs two paths"),
      // Numbers that would crash a siege wave, stop the road or never let an Elder fire.
      (#"{"march":{"waveCap":10}}"#, "siege wave"), (#"{"march":{"crowd":[1,1,0.3]}}"#, "siege wave"),
      (#"{"roads":{"waveCap":6}}"#, "siege wave"), (#"{"roads":{"wavePer":-3}}"#, "roads waves"),
      (#"{"roads":{"haste":0}}"#, "haste must be positive"), (#"{"march":{"elderHaste":0}}"#, "Elder and elite multipliers"),
      (#"{"march":{"eliteHealth":0}}"#, "Elder and elite multipliers"), (#"{"march":{"plate":-1}}"#, "march.plate"),
      (#"{"march":{"mend":-1}}"#, "march.mend"),
      // Numbers large enough to overflow a battle's sums, or the validator's own.
      (#"{"march":{"bossEvery":4611686018427387904}}"#, "march.bossEvery is beyond a million"),
      (#"{"economy":{"tithe":9223372036854775807}}"#, "economy.tithe is beyond a million"),
      (#"{"march":{"linear":1e308}}"#, "march.linear is beyond a million"),
    ] {
      try text.write(to: file, atomically: true, encoding: .utf8)
      do {
        try Tuning.load(file)
        preconditionFailure("Loaded \(text)")
      } catch let error as Tuning.Fault {
        precondition(error.description.contains(fault), "\(error)")
      }
      precondition(Tower.kiln.damage == 30, "A refused file leaves the numbers in force alone")
    }
    try FileManager.default.removeItem(at: file)
    precondition(Tuning().problems.isEmpty)
    Tuning.live = Tuning()
    precondition(Tower.kiln.damage == 26 && Tower.kiln.upgrades[1][2].cost == 240 && m.waves == t.waves)

    // MARK: The watch

    precondition(m.long && m.name == "Long Watch" && m.waves == 40 && !m.delve && !m.vigil && !m.hard)
    precondition((1...40).filter(m.isBoss) == [10, 20, 30, 40])
    // A mission saved before the Long Watch existed still decodes, and is not one.
    let old = try JSONDecoder().decode(Mission.self, from: Data(#"{"id":4,"vigil":false}"#.utf8))
    precondition(!old.long && old.waves == Mission(id: 4).waves)
    // Foes arrive as the watch goes on: the first ten waves field only what the first road does.
    for wave in 1...40 {
      let foes = m.lineup(wave)
      precondition(foes.count == m.totalArrivals(wave) && foes.count <= t.waveCap + 1, "wave \(wave) size")
      precondition(foes.contains(.boss) == m.isBoss(wave))
      if wave <= 10 { precondition(!foes.contains { [.warden, .wisp, .mender, .ram].contains($0) }, "wave \(wave) is too early for \(foes)") }
      if wave <= 20 { precondition(!foes.contains { $0 == .mender || $0 == .ram }, "wave \(wave) is too early for Menders and rams") }
    }
    precondition((11...20).contains { m.lineup($0).contains(.warden) } && (11...20).contains { m.lineup($0).contains(.wisp) })
    precondition((21...40).contains { m.lineup($0).contains(.mender) } && (21...40).contains { m.lineup($0).contains(.ram) })
    // Health never falls from one wave to the next, and each boss outgrows the curve.
    for wave in 2...40 { precondition(m.spawnHealth(.goblin, wave: wave) > m.spawnHealth(.goblin, wave: wave - 1)) }
    for (k, wave) in [10, 20, 30, 40].enumerated() {
      let curve = m.spawnHealth(.goblin, wave: wave) / Foe.goblin.hp
      precondition(abs(m.spawnHealth(.boss, wave: wave) / Foe.boss.hp / curve - t.boss[k]) < 1e-9)
    }
    // Only the last boss ends the watch at the gate. The three before it take a growing share of
    // the hearts, and a boss on any other road still takes them all.
    precondition((1...4).map { m.toll(.boss, wave: $0 * 10) } == t.breach && t.breach.last == 12)
    precondition(zip(t.breach, t.breach.dropFirst()).allSatisfy { $0 < $1 } && m.toll(.goblin, wave: 10) == Foe.goblin.leak)
    precondition(m.toll(.ram, wave: 22) == t.siege && t.siege < Foe.ram.leak && Mission(id: 6).toll(.ram, wave: 5) == Foe.ram.leak)
    // The same formation meets a different elite each time it comes round.
    precondition(Set([22, 26, 34, 38].map { m.elite($0) }).count >= 3 && (17...40).allSatisfy { m.elite($0) != m.elite($0 - 1) })
    precondition(Mission(id: 0).toll(.boss, wave: 8) == 12 && Mission(id: 0, vigil: true).toll(.boss, wave: 3) == 12)
    for (wave, left) in [(10, 12 - t.breach[0]), (40, 0)] {
      var b = fight(wave: wave)
      let i = foe(&b, .boss, at: b.layout.paths[0].length - 1, hp: 1e9)
      b.units[i].distance = b.layout.paths[0].length + 1
      _ = b.advance(p)
      precondition(b.lives == left && (b.phase == .lost) == (left == 0), "wave \(wave): \(b.lives) hearts, \(b.phase)")
    }
    // No road repeats a lesson back to back.
    for wave in 2...40 where !m.isBoss(wave) && !m.isBoss(wave - 1) {
      precondition(m.formation(wave) != m.formation(wave - 1), "waves \(wave - 1) and \(wave) repeat \(m.formation(wave))")
    }

    // MARK: Elites

    precondition((1..<t.eliteWave).allSatisfy { wave in (0..<40).allSatisfy { m.trait(wave, arrival: $0, .goblin) == nil } })
    precondition(Mission(id: 0).trait(30, arrival: t.eliteEvery / 2, .goblin) == nil, "Elites belong to the Long Watch")
    var met = Set<Trait>()
    for wave in t.eliteWave...40 {
      let elites = m.lineup(wave).enumerated().compactMap { k, kind in m.trait(wave, arrival: k, kind).map { ($0, kind) } }
      precondition(!elites.isEmpty || m.lineup(wave).allSatisfy { $0.heavy }, "wave \(wave) has no elite")
      for (trait, kind) in elites {
        precondition(!kind.heavy && !(trait == .veil && kind.veiled))
        met.insert(trait)
      }
      // Before the last ten waves, a wave fields one kind of elite, and its preview names it.
      if wave <= 30, let named = m.elite(wave) {
        precondition(elites.allSatisfy { $0.0 == named || ($0.1.veiled && $0.0 == .iron) }, "wave \(wave) mixes elites")
      }
    }
    precondition(met == Set(Trait.allCases) && m.elite(t.eliteWave - 1) == nil)
    // The last ten waves mix two kinds, and the preview names both.
    for wave in t.eliteWave...40 {
      let named = m.elites(wave)
      precondition(named.count == (wave > 30 ? 2 : 1) && Set(named).count == named.count && named.first == m.elite(wave))
      for (k, kind) in m.lineup(wave).enumerated() {
        if let trait = m.trait(wave, arrival: k, kind) { precondition(named.contains(trait) || (kind.veiled && trait == .iron)) }
      }
    }
    var pair = fight(wave: 30)
    pair.phase = .ready
    precondition(pair.preview.contains("Champions: " + m.elites(31).map(\.name).joined(separator: " and ")))
    // Haste and grit can be read for any wave, and a boss's hint tells the truth about its toll.
    precondition(m.haste(at: 1) == 1 && m.haste(at: 21) > m.haste(at: 20) && m.grit(at: 10) == 0 && m.grit(at: 40) <= t.gritCap)
    precondition(m.hint(.boss, wave: 10).contains("\(t.breach[0]) hearts") && m.hint(.boss, wave: 40) == Foe.boss.hint && Mission(id: 0).hint(.boss, wave: 8) == Foe.boss.hint)
    var herald = fight(wave: t.eliteWave - 1)
    herald.phase = .ready
    precondition(herald.preview.contains("Champion: " + m.elite(t.eliteWave)!.hint))
    // Arrivals carry their trait and its extra health.
    var gate = Battle(mission: m)
    precondition(gate.build(.archer, at: spot(gate, near: 300), profile: p))
    gate.wave = t.eliteWave - 1
    gate.start()
    for _ in 0..<600 { _ = gate.advance(p) }
    let elite = gate.units.first { $0.trait != nil }!
    let plain = gate.units.first { $0.trait == nil && $0.kind == elite.kind }
    if let plain { precondition(abs(elite.maxHP / plain.maxHP - t.eliteHealth) < 1e-9) }

    // Trollblood regrows unless blight or fire holds the wound open.
    var b = fight()
    let troll = foe(&b, .golem, at: 100, hp: 1000, trait: .troll)
    let wounded = foe(&b, .golem, at: 100, hp: 1000)
    b.units[troll].hp = 500
    b.units[wounded].hp = 500
    run(&b, p, seconds: 1)
    precondition(abs(b.units[troll].hp - (500 + 1000 * t.regrowth)) < 1 && b.units[wounded].hp == 500)
    b.units[troll].blightTime = 5
    let held = b.units[troll].hp
    run(&b, p, seconds: 1)
    precondition(b.units[troll].hp == held, "Blight stops the regrowth")
    b.units[troll].blightTime = 0
    b.units[troll].burn = 5
    run(&b, p, seconds: 1)
    precondition(b.units[troll].hp <= held, "Fire stops the regrowth")

    // Rimebound can't be chilled, and fire bites deeper.
    b = fight()
    precondition(b.build(.rime, at: spot(b, near: 400, .rime), profile: p))
    let rimed = foe(&b, .goblin, at: 400, hp: 5000, trait: .rime), bare = foe(&b, .goblin, at: 400, hp: 5000)
    for _ in 0..<60 {
      b.units[rimed].distance = 400
      b.units[bare].distance = 400
      _ = b.advance(p)
    }
    precondition(b.units[rimed].chill == 0 && b.units[bare].chill > 0)
    precondition(abs(harm(.kiln, to: .rime, p) / harm(.kiln, to: nil, p) - t.thaw) < 1e-6)
    precondition(harm(.storm, to: .rime, p) == harm(.storm, to: nil, p))

    // Veiled foes hide like Shades: Hawkeye and Dawn see them, a plain Archer does not.
    precondition(harm(.archer, to: .veil, p) == 0 && harm(.archer, ranks: [2, 0], to: .veil, p) > 0)
    precondition(harm(.sun, to: .veil, p) > 0 && harm(.archer, to: nil, p) > 0)

    // Ironbound turns arrows, bolts, barbs and bells unless they pierce. Fire, frost, lightning and light pass.
    precondition(abs(harm(.archer, to: .iron, p) / harm(.archer, to: nil, p) - t.plate) < 1e-6)
    precondition(harm(.archer, ranks: [1, 0], to: .iron, p) == harm(.archer, ranks: [1, 0], to: nil, p), "Bodkin pierces plate")
    precondition(abs(harm(.belfry, to: .iron, p) / harm(.belfry, to: nil, p) - t.plate) < 1e-6)
    precondition(harm(.ballista, to: .iron, p) < harm(.ballista, to: nil, p))
    precondition(harm(.ballista, ranks: [1, 0], to: .iron, p) == harm(.ballista, ranks: [1, 0], to: nil, p), "Iron Heads pierce plate")
    for magic in [Tower.kiln, .storm, .sun, .rime] {
      precondition(harm(magic, to: .iron, p) == harm(magic, to: nil, p), "\(magic) ignores plate")
    }
    // Elites pay a little more.
    b = fight()
    b.pending = [.goblin]
    let rich = foe(&b, .goblin, at: 100, hp: 10, trait: .iron)
    b.units[rich].hp = 0
    let purse = b.gold
    _ = b.advance(p)
    precondition(b.gold == purse + Foe.goblin.bounty + t.eliteBounty)

    // MARK: The Elder rite

    var road = fight(long: false)
    precondition(road.build(.archer, at: spot(road, near: 300), profile: p))
    road.forts[0].ranks = [3, 0]
    precondition(road.rite(0) == .closed && !road.ordain(0), "The rite belongs to the Long Watch")
    b = fight(wave: t.elderWave - 1)
    precondition(b.build(.archer, at: spot(b, near: 300), profile: p) && b.build(.archer, at: spot(b, near: 500), profile: p))
    precondition(b.build(.kiln, at: spot(b, near: 700, .kiln), profile: p))
    precondition(b.rite(0) == .needsPath && b.rite(9) == .closed)
    b.forts[0].ranks = [3, 1]
    b.forts[1].ranks = [0, 3]
    b.forts[2].ranks = [0, 3]
    precondition(b.rite(0) == .early(t.elderWave) && !b.ordain(0))
    b.wave = t.elderWave
    let cost = Tuning.live.towers[Tower.archer.index].elder
    b.gold = cost - 1
    precondition(b.rite(0) == .poor(cost) && !b.ordain(0))
    b.gold = cost + 5
    let spentBefore = b.forts[0].spent
    precondition(b.rite(0) == .ready(cost) && b.ordain(0))
    precondition(b.gold == 5 && b.forts[0].isElder && b.forts[0].spent == spentBefore + cost && b.forts[0].title == "Recruit", "The rite is not a rank")
    b.gold = 5000
    precondition(b.rite(0) == .taken && b.rite(1) == .rival && !b.ordain(1), "One Elder of each kind")
    precondition(b.ordain(2) && b.forts.filter(\.isElder).count == 2, "Another kind may take the rite")
    // The rite's cost comes back with the tower when it is sold.
    precondition(b.refund(b.forts[0], p) == Int(Double(spentBefore + cost) * Tuning.live.economy.refund))
    // An Elder survives a save.
    let kept = try JSONDecoder().decode(Battle.self, from: JSONEncoder().encode(b))
    precondition(kept.forts[0].isElder && kept.rite(1) == .rival && kept.edge == nil && kept.hand == nil)
    // It reaches farther, hits harder and works faster.
    var unraised = b
    unraised.forts[0].elder = nil
    precondition(abs(b.reach(0, p) / unraised.reach(0, p) - t.elderReach) < 1e-9)
    func volley(elder: Bool) -> Double {
      var b = fight(wave: 20)
      precondition(b.build(.storm, at: spot(b, near: 400, .storm), profile: p))
      b.forts[0].ranks = [0, 3]
      b.forts[0].elder = elder ? true : nil
      let i = foe(&b, .goblin, at: 400, hp: 1_000_000)
      for _ in 0..<900 {
        b.units[i].distance = 400
        _ = b.advance(p)
      }
      return 1_000_000 - b.units[i].hp
    }
    let gain = volley(elder: true) / volley(elder: false)
    precondition(gain > t.elderMight * t.elderHaste * 0.9 && gain < t.elderMight * t.elderHaste * 1.1, "Elder gain \(gain)")
    // The Elder's might reaches what its blows leave behind: fire, burning ground and rot.
    for (kind, ranks) in [(Tower.kiln, [3, 0]), (.thorn, [3, 0]), (.thorn, [0, 3])] {
      let plain = harm(kind, ranks: ranks, to: nil, foe: .golem, p), elder = harm(kind, ranks: ranks, to: nil, foe: .golem, elder: true, p)
      precondition(elder > plain * 1.6, "An Elder \(kind) \(ranks) deals \(elder / plain) times the harm")
    }
    // An Elder's fire and rot last as long as its own blow would have burned or rotted. Neither
    // is left behind on the foe, and a plain tower that refreshes them does not inherit them.
    for kind in [Tower.kiln, .thorn] {
      var b = fight(wave: 12)
      precondition(b.build(kind, at: spot(b, near: 400, kind), profile: p))
      b.forts[0].ranks = [3, 0]
      b.forts[0].elder = true
      let i = Self.foe(&b, .golem, at: 400, hp: 1e9)
      func hold(_ b: inout Battle, _ seconds: Double) {
        for _ in 0..<Int(seconds / Battle.step) {
          b.units[i].distance = 400
          _ = b.advance(p)
        }
      }
      hold(&b, 3)
      let share = kind == .kiln ? b.units[i].kindle : b.units[i].venom
      precondition(share == t.elderMight, "An Elder \(kind) marks its fire or rot: \(String(describing: share))")
      b.forts[0].elder = false
      if kind == .kiln {
        // The Elder gone, the burn runs out and takes the mark with it.
        b.forts.removeAll()
        hold(&b, 12)
        precondition(b.units[i].burn <= 0 && b.units[i].kindle == nil, "The Elder's fire outlived its burn")
      } else {
        // The Thorn, plain again, keeps the blight alive. The Elder's rot runs out all the same.
        hold(&b, 1)
        precondition(b.units[i].venom == t.elderMight, "The Elder's rot ended early")
        hold(&b, 5)
        precondition(b.units[i].blight > 0 && b.units[i].venom == nil, "A plain Thorn kept the Elder's rot")
      }
    }
    // The training yard opens the rite at once.
    var yard = Battle(mission: Mission(id: 0, vigil: true, trial: true))
    yard.gold = 50_000
    precondition(yard.build(.archer, at: spot(yard, near: 300), profile: p))
    yard.forts[0].ranks = [3, 0]
    precondition(yard.ordain(0))

    // The plain bell mends one heart, once a wave, on a Long Watch. A road keeps two a cast.
    var ringer = Profile()
    var kit = Gear.starter
    kit.worn[0].arm = .bell
    ringer.gear = kit
    func ring(long: Bool) -> [Int] {
      var b = fight(long: long)
      _ = foe(&b, .golem, at: 200, hp: 1e9)
      b.lives = 5
      var seen = [Int]()
      for _ in 0..<2 {
        b.cooldown = 0
        precondition(!b.cast(ringer).isEmpty)
        seen.append(b.lives)
      }
      b.wave += 1
      b.cooldown = 0
      _ = b.cast(ringer)
      return seen + [b.lives]
    }
    precondition(ring(long: true) == [5 + t.mend, 5 + t.mend, 5 + 2 * t.mend] && ring(long: false) == [7, 9, 11], "Bell mends \(ring(long: true)) \(ring(long: false))")

    // MARK: Haste, grit and the Bellsong

    precondition(fight(long: false).grit == 0 && fight(long: false).quickening == 1)
    precondition(fight(wave: 1).quickening == 1 && fight(wave: 10).grit == 0)
    precondition(fight(wave: 30).grit == min(t.gritCap, 20 * t.grit) && fight(wave: 400).grit == t.gritCap)
    func stride(wave: Int, chilled: Bool) -> Double {
      var b = fight(wave: wave)
      let i = foe(&b, .goblin, at: 100)
      if chilled {
        b.units[i].chill = 5
        b.units[i].slow = 0.5
      }
      _ = b.advance(p)
      return (b.units[i].distance - 100) / Battle.step
    }
    precondition(abs(stride(wave: 1, chilled: false) - Foe.goblin.speed) < 1e-6)
    precondition(abs(stride(wave: 31, chilled: false) - Foe.goblin.speed * (1 + 30 * t.haste)) < 1e-6)
    precondition(abs(stride(wave: 5, chilled: true) / stride(wave: 5, chilled: false) - 0.5) < 1e-6, "Chill holds in full early on")
    let late = stride(wave: 31, chilled: true) / stride(wave: 31, chilled: false)
    precondition(abs(late - (1 - 0.5 * (1 - fight(wave: 31).grit))) < 1e-6 && late > 0.5 && late < 1)
    // The Bellsong fills more slowly late in the watch.
    func song(wave: Int) -> Double {
      var b = fight(wave: wave)
      let i = foe(&b, .goblin, at: 100, hp: 10)
      b.units[i].hp = 0
      _ = b.advance(p)
      return b.bellsong
    }
    precondition(song(wave: 1) == 1 && abs(song(wave: 21) - 1 / (1 + 20 * t.songFade)) < 1e-9)

    // MARK: The Weak aim

    b = fight()
    precondition(b.build(.archer, at: spot(b, near: 400), profile: p))
    b.forts[0].aim = .weak
    let strong = foe(&b, .goblin, at: 410, hp: 5000), frail = foe(&b, .goblin, at: 390, hp: 5000)
    b.units[frail].hp = 3000
    for _ in 0..<90 {
      b.units[strong].distance = 410
      b.units[frail].distance = 390
      _ = b.advance(p)
    }
    precondition(b.units[strong].hp == 5000 && b.units[frail].hp < 3000, "Weak aims at the foe with the least health")
    precondition(Aim.allCases.map(\.name) == ["First", "Last", "Strong", "Close", "Weak"] && Aim(rawValue: 3) == .close)

    // MARK: Travel and rewards

    var c = Campaign()
    c.depart(0, march: true)
    precondition(!c.battle.mission.long, "A Long Watch opens with its land's Pilgrimage")
    c.profile.clears = [0]
    c.depart(1, march: true)
    precondition(!c.battle.mission.long)
    c.depart(0, march: true)
    precondition(c.battle.mission.long && c.battle.mission.land == .vale && c.battle.gold == 140 + c.profile.startGold)
    precondition(c.profile.long(.vale) && !c.profile.long(.abbey) && !c.profile.held(.vale))
    // The training yard can be restarted from inside itself before the Deep Choir is cleared.
    var green = Campaign()
    green.profile.clears = [0]
    green.depart(0, trial: true)
    precondition(green.battle.mission.sandbox)
    green.battle.wave = 7
    green.depart(0, vigil: green.battle.mission.vigil, trial: true)
    precondition(green.battle.mission.sandbox && green.battle.wave == 0, "Restarting the yard starts it afresh")
    green.depart(0, vigil: true)
    precondition(green.battle.mission.sandbox, "An endless vigil still waits for the Deep Choir")
    // A fallen watch pays for the waves it held and keeps the best.
    c.battle.phase = .lost
    c.battle.wave = 23
    c.battle.lives = 0
    let renown = c.profile.renown
    // Past the second boss a fallen watch rolls for a rune at a replay's odds: it is not a certainty.
    var unlucky = c
    unlucky.settle(roll: 99, chance: 99, pick: 0)
    precondition(unlucky.profile.renown - renown == 11 && unlucky.haul?.drops.contains { $0.detail.contains("rune") } != true)
    c.settle(roll: 99, chance: 10, pick: 0)
    precondition(c.profile.marches?[.vale] == 22 && c.reward.hasPrefix("22 of 40 waves held") && !c.profile.held(.vale))
    precondition(c.profile.renown - renown == 11 && c.haul?.drops.contains { $0.detail.contains("rune") } == true)
    // Settling twice pays once.
    let once = c.profile.renown
    c.settle(roll: 99, chance: 99, pick: 0)
    precondition(c.profile.renown == once)
    // A full watch is held, and the first on each land finds an epic rune or better.
    c.depart(0, march: true)
    c.battle.phase = .won
    c.battle.wave = 40
    let before = c.profile.renown
    c.settle(roll: 99, chance: 99, pick: 0)
    precondition(c.profile.held(.vale) && c.profile.marches?[.vale] == 40 && c.reward.hasPrefix("Long Watch held"))
    precondition(c.profile.renown - before >= 45 && c.haul?.drops.contains { $0.rarity >= .epic } == true)
    c.depart(0, march: true)
    c.battle.phase = .won
    c.battle.wave = 40
    c.settle(roll: 99, chance: 99, pick: 0)
    precondition(c.reward.hasPrefix("Long Watch held again"))
    // A shorter later watch never lowers the record.
    c.depart(0, march: true)
    c.battle.phase = .lost
    c.battle.wave = 5
    c.settle(roll: 99, chance: 99, pick: 0)
    precondition(c.profile.marches?[.vale] == 40)
    // The whole campaign survives a save with a Long Watch in progress.
    c.depart(0, march: true)
    let disk = try JSONDecoder().decode(Campaign.self, from: JSONEncoder().encode(c))
    precondition(disk.battle.mission.long && disk.profile.marches?[.vale] == 40)

    // MARK: A whole watch, twice

    /// A plain defence played the same way twice must end the same way, to the byte.
    func watch() throws -> (Battle, Data) {
      var b = Battle(mission: m)
      var seconds = 0.0
      while !b.finished {
        for d in Swift.stride(from: 250.0, to: 1500, by: 130) where b.forts.count < 12 && b.gold >= 100 {
          let kind: Tower = [.archer, .kiln, .rime, .storm, .sun][b.forts.count % 5]
          _ = b.build(kind, at: spot(b, near: d, kind), profile: p)
        }
        for i in b.forts.indices {
          while b.upgrade(i, i % 2) {}
          _ = b.ordain(i)
        }
        b.start()
        var ticks = 0
        while b.phase == .fighting {
          _ = b.advance(p)
          if b.songReady { _ = b.ascend(p) }
          _ = b.cast(p)
          ticks += 1
          seconds += Battle.step
          precondition(ticks < 18_000, "Wave \(b.wave) never ended")
        }
      }
      print("A plain defence", b.phase == .won ? "held all" : "fell on wave", b.wave, "of", m.waves, "with", b.lives,
        "hearts,", b.forts.filter(\.isElder).count, "Elders,", Int(seconds / 60), "minutes of combat")
      let encoder = JSONEncoder()
      encoder.outputFormatting = .sortedKeys
      return (b, try encoder.encode(b))
    }
    let (first, bytes) = try watch()
    let replay = try watch().1
    if replay != bytes {
      // Name the first thing that differs, so a failure here can be chased.
      func differ(_ a: Any, _ b: Any, _ path: String) -> String? {
        if let x = a as? [String: Any], let y = b as? [String: Any] {
          for key in Set(x.keys).union(y.keys).sorted() {
            guard let p = x[key], let q = y[key] else { return path + "." + key + " is missing from one" }
            if let found = differ(p, q, path + "." + key) { return found }
          }
          return nil
        }
        if let x = a as? [Any], let y = b as? [Any] {
          if x.count != y.count { return "\(path) holds \(x.count) and \(y.count)" }
          return zip(x, y).enumerated().lazy.compactMap { differ($1.0, $1.1, "\(path)[\($0)]") }.first
        }
        return "\(a)" == "\(b)" ? nil : "\(path): \(a) and \(b)"
      }
      let where_ = differ(try JSONSerialization.jsonObject(with: bytes), try JSONSerialization.jsonObject(with: replay), "battle")
      preconditionFailure("A Long Watch must replay identically: " + (where_ ?? "same values, different bytes"))
    }
    precondition(first.wave >= 10, "A plain defence should reach the first boss")
    print("March: the Long Watch, elites, the Elder rite, haste, grit, the Weak aim, rewards and tuning hold")
  }
}
