import Foundation

@main enum Rules {
  static func main() throws {
    var c = Campaign()
    c.depart(8)
    precondition(c.battle.mission.id == 0)
    let starter = c.profile
    let vale = Land.vale.layout
    let open = Point(330, 300), river = Point(150, 660), road = vale.paths[0].at(400)
    precondition(vale.ground(open) == .open && vale.ground(river) == .water)
    precondition(vale.ground(road) == .blocked && vale.ground(Point(5, 700)) == .blocked)
    precondition(Land.allCases.allSatisfy { $0.layout.rises.isEmpty })
    // Locked towers, roads, water and crowding are refused.
    precondition(!c.battle.build(.sun, at: open, profile: starter))
    precondition(!c.battle.build(.archer, at: road, profile: starter))
    precondition(!c.battle.build(.archer, at: river, profile: starter))
    c.battle.start()
    precondition(c.battle.phase == .ready)
    precondition(c.battle.build(.archer, at: open, profile: starter))
    precondition(!c.battle.build(.archer, at: Point(open.x + 40, open.y), profile: starter))
    precondition(c.battle.canPlace(.archer, at: Point(open.x + 80, open.y)))
    // Only one path may pass rank 1.
    c.battle.gold = 500
    precondition(c.battle.upgrade(0, 0) && c.battle.upgrade(0, 1) && c.battle.gold == 400)
    precondition(c.battle.upgrade(0, 0) && !c.battle.upgrade(0, 1) && c.battle.gold == 310)
    precondition(c.battle.forts[0].ranks == [2, 1] && c.battle.forts[0].next(1) == nil)
    precondition(c.battle.forts[0].next(0)?.name == "Deadshot")
    // Before the first wave, selling refunds everything spent.
    c.battle.sell(0, starter)
    precondition(c.battle.gold == 310 + 45 + 40 + 60 + 90 && c.battle.forts.isEmpty)
    c.battle.gold = 140
    precondition(c.battle.build(.archer, at: open, profile: starter))
    c.battle.start()
    for _ in 0..<97 { _ = c.battle.advance(starter) }
    precondition(!c.battle.cast(starter).isEmpty)
    precondition(c.battle.cast(starter).isEmpty)
    let data = try JSONEncoder().encode(c)
    var restored = try JSONDecoder().decode(Campaign.self, from: data)
    for _ in 0..<1800 {
      _ = c.battle.advance(starter)
      _ = restored.battle.advance(starter)
    }
    precondition(restored.battle.lives == c.battle.lives && restored.battle.gold == c.battle.gold)
    // A restored save replays identically: every timer, roll and position matches.
    let exact = JSONEncoder()
    exact.outputFormatting = .sortedKeys
    let (left, right) = (try exact.encode(restored.battle), try exact.encode(c.battle))
    precondition(left == right)
    precondition(c.battle.phase == .ready)
    c.profile.auto = true
    for _ in 0..<10000 { _ = c.battle.advance(c.profile) }
    precondition(c.battle.phase == .lost)
    precondition(c.battle.breach != nil && c.battle.diagnosis.contains("gate"), c.battle.diagnosis)
    c.settle(roll: 0, chance: 99, pick: 0)
    precondition(c.profile.clears.isEmpty)
    c = Campaign()
    let now = c.lastSeen
    precondition(c.returnToCamp(now: now - 600) == nil)
    precondition(c.returnToCamp(now: now + 599) == nil)
    _ = c.returnToCamp(now: now + 100000)
    precondition(c.profile.ore == 96)
    precondition(c.returnToCamp(now: now + 100000) == nil)
    c.profile.trade = .lore
    _ = c.returnToCamp(now: now + 100600)
    precondition(c.profile.ore == 97 && c.profile.renown == 1)
    for id in 0..<3 {
      c.depart(id)
      c.battle.phase = .won
      c.battle.kills = 20
      c.settle(roll: 99, chance: 99, pick: 99)
      let ore = c.profile.ore
      c.settle(roll: 99, chance: 99, pick: 99)
      precondition(c.profile.ore == ore && c.profile.clears.count == id + 1)
    }
    precondition(c.profile.has(.sun) && c.profile.armory.worn.count == 2 && c.profile.armory.bag.isEmpty)
    // The forge commissions a rare at the best item level owned. Delve charms can't be commissioned.
    let wallet = c.profile.ore
    let made = c.profile.commission(.charm, perk: .prism)!
    precondition(made.rarity == .rare && made.perk == .prism && made.ilvl == 10 && made.stats.count == 2)
    precondition(c.profile.ore == wallet - 20 && c.profile.crafts == 1 && c.profile.armory.bag.count == 1)
    precondition(c.profile.commission(.charm, perk: .lantern) == nil && c.profile.crafts == 1)
    precondition(c.profile.commission(.weapon, arm: .staff)?.arm == .staff && c.profile.ore == wallet - 50)
    let ore = c.profile.ore
    c.profile.claim(.craft)
    c.profile.claim(.craft)
    precondition(c.profile.ore == ore + 10)
    for land in Land.allCases {
      let l = land.layout
      precondition(l.paths.count == 2 && l.paths.allSatisfy { $0.length > 1500 })
      for road in l.paths {
        precondition(road.at(road.length) == road.points.last)
        let start = road.at(0)
        precondition(start.x < 0 || start.y < 0 || start.x > Layout.width)
        precondition(road.points.last!.y > Layout.height)
      }
      // Enough open ground for a real choice of placements.
      var spots = 0
      for y in stride(from: 0.0, to: Layout.height, by: 40) {
        for x in stride(from: 0.0, to: Layout.width, by: 40) where l.ground(Point(x, y)) != .blocked {
          spots += 1
        }
      }
      precondition(spots > 250, "\(land) has only \(spots) open spots")
    }
    c.depart(1, vigil: true)
    precondition(c.battle.mission.vigil && c.battle.mission.lineup(3).contains(.boss))
    precondition(c.battle.mission.lineup(300).count == 25)
    c.battle.build(.archer, at: Point(543, 455), profile: c.profile)
    c.battle.build(.kiln, at: Point(100, 700), profile: c.profile)
    precondition(c.battle.forts.count == 2)
    c.profile.auto = true
    c.battle.start()
    for _ in 0..<16000 where !c.battle.finished { _ = c.battle.advance(c.profile) }
    precondition(c.battle.phase == .lost)
    c.settle(roll: 5, chance: 99, pick: 5)
    precondition(c.profile.records[.abbey] == c.battle.wave - 1)
    // Delves: locked until that road's Night watch, two guaranteed epics, then a second slot.
    c = Campaign()
    c.profile.clears = Set(0..<9)
    precondition(c.profile.open(9) && c.profile.open(11) && !c.profile.open(12))
    c.profile.clears = [0, 1, 2]
    precondition(!c.profile.open(9))
    c.profile.clears.insert(3)
    c.depart(9)
    precondition(c.battle.mission.delve && c.battle.mission.waves == 12)
    precondition(c.battle.mission.lineup(6).contains(.boss) && !c.battle.mission.lineup(7).contains(.boss))
    precondition(c.profile.slots == 1 && !c.profile.wears(.lantern))
    c.battle.phase = .won
    c.settle(roll: 99, chance: 99, pick: 99)
    precondition(c.profile.owns(.lantern) && c.profile.slots == 2 && c.profile.claimed.isEmpty)
    precondition(c.haul!.drops.contains { $0.name == "Sexton’s Lantern" && $0.rarity == .epic })
    c.depart(9)
    c.battle.phase = .won
    c.settle(roll: 99, chance: 99, pick: 99)
    precondition(c.profile.owns(.lantern) && c.profile.owns(.ossuary))
    // A new charm is worn first; the previous one moves to the second slot.
    for perk in [Perk.lantern, .ossuary] {
      let id = c.profile.armory.bag.first { $0.perk == perk }!.id
      c.profile.equip(id)
    }
    precondition(c.profile.wears(.lantern) && c.profile.wears(.ossuary) && !c.profile.wears(.compass))
    precondition(c.profile.armory.worn.filter { $0.slot == .charm }.map(\.perk) == [.ossuary, .lantern])
    c.profile.claim(.delve)
    precondition(c.profile.claimed.contains(.delve))
    c.depart(9)
    c.battle.build(.archer, at: open, profile: c.profile)
    c.battle.start()
    c.battle.sell(0, c.profile)
    precondition(c.battle.gold == 140)
    // Gear: slots open by level, the weapon only swaps, and replaced items return to the bag.
    var kit = Profile()
    var mix = Mix(state: 1)
    let helm = Item.make(.helm, .epic, ilvl: 20, &mix)
    precondition(helm.set != nil && helm.stats.count == 2 && Set(helm.stats).count == 2)
    kit.stow(helm)
    kit.equip(kit.armory.bag[0].id)
    precondition(kit.armory.worn.count == 2 && kit.armory.bag.count == 1)  // helms open at level 2
    kit.renown = 25
    kit.equip(kit.armory.bag[0].id)
    precondition(kit.armory.worn.count == 3 && kit.armory.bag.isEmpty)
    kit.stow(Item.make(.weapon, .epic, ilvl: 20, &mix, arm: .bow, perk: .fletching))
    kit.equip(kit.armory.bag[0].id)
    precondition(kit.arm == .bow && kit.wears(.fletching) && kit.armory.bag.map(\.arm) == [.bell])
    kit.unequip(kit.armory.worn.first { $0.slot == .weapon }!.id)
    precondition(kit.arm == .bow)
    kit.unequip(kit.armory.worn.first { $0.slot == .helm }!.id)
    precondition(kit.armory.bag.count == 2 && kit.pieces(helm.set!) == 0)
    let scrap = kit.ore
    kit.salvage(kit.armory.bag.first { $0.slot == .weapon }!.id)
    precondition(kit.ore == scrap + 1 && kit.armory.bag.count == 1)
    let saved = try JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(kit))
    precondition(saved.armory.worn == kit.armory.worn && saved.armory.bag == kit.armory.bag && saved.armory.serial == 4)
    // Stat lines scale with item level and rarity. Affinity helps only its own family.
    let grips = Item(slot: .gloves, rarity: .legendary, ilvl: 34, stats: [.might, .affinity, .haste], school: .kiln)
    precondition([grips.value(.might), grips.value(.affinity), grips.value(.haste), grips.value(.reach)] == [5, 14, 5, 0])
    precondition(grips.name == "Elder Grips of Might" && grips.lines[1] == "+14% Ember damage")
    kit.armory.worn.append(grips)
    precondition(kit.stat(.affinity, .kiln) == 14 && kit.stat(.affinity, .archer) == 0)
    // Combat: each tower's identity, upgrade and status effect, at point-blank range.
    func duel(
      _ t: Tower, _ ranks: [Int] = [0, 0], kinds: [Foe] = [.goblin, .goblin], chill: Double = 0,
      hp: Double = 500, steps: Int = 1, aim: Aim? = nil
    ) -> Battle {
      var p = Profile()
      p.clears = [0, 1]
      var b = Battle()
      b.attackState = 1  // Ordinary hits for the fixed-damage comparisons.
      let road = b.layout.paths[0]
      let along = 700.0
      let spot = Point(road.at(along).x + 110, road.at(along).y)
      precondition(b.canPlace(t, at: spot), "\(spot)")
      b.gold = 5000
      b.build(t, at: spot, profile: p)
      b.forts[0].ranks = ranks
      if let aim { b.forts[0].aim = aim }
      b.phase = .fighting
      b.wave = 1
      b.units = kinds.enumerated().map { k, kind in
        Unit(id: k + 1, kind: kind, maxHP: 1000, hp: k == 0 ? hp : 500, distance: along + 20 - Double(k) * 20,
          chill: chill)
      }
      b.pending = [.goblin]
      b.spawnIn = 100
      for _ in 0..<steps { _ = b.advance(p) }
      // Blows land when their shots arrive.
      while b.flights?.list.isEmpty == false { _ = b.advance(p) }
      return b
    }
    // Arrows: one target, armour halves them against golems; Bodkin pierces.
    precondition(duel(.archer).units.map(\.hp) == [488, 500])
    // An arrow hurts when it lands, not when it leaves the bow.
    var loosed = duel(.archer, steps: 0)
    _ = loosed.advance(Profile())
    precondition(loosed.units[0].hp == 500 && loosed.flights?.list.count == 1)
    while loosed.units[0].hp == 500 { _ = loosed.advance(Profile()) }
    precondition(loosed.units[0].hp == 488 && loosed.flights?.list.isEmpty == true)
    precondition(duel(.archer, kinds: [.golem]).units[0].hp > 494)
    precondition(duel(.archer, [1, 0], kinds: [.golem]).units[0].hp == 484)
    precondition(duel(.archer, [0, 1]).units.map(\.hp) == [488, 488])
    // Aim: Last picks the rearmost foe.
    precondition(duel(.archer, aim: .last).units.map(\.hp) == [500, 488])
    // Veiled shades are invisible to plain archers but not to Hawkeye.
    precondition(duel(.archer, kinds: [.shade]).units[0].hp == 500)
    precondition(duel(.archer, [2, 0], kinds: [.shade]).units[0].hp < 500)
    // Ember splashes; Pitch burns over time.
    precondition(duel(.kiln).units.allSatisfy { $0.hp < 500 })
    let burnt = duel(.kiln, [1, 0], steps: 30)
    precondition(burnt.units.allSatisfy { $0.burn > 0 } && burnt.units[0].hp < duel(.kiln).units[0].hp)
    // Frost chills everything in reach; Brittle makes foes take more.
    let cold = duel(.rime)
    precondition(cold.units.allSatisfy { $0.chill > 0 && $0.hp < 500 })
    precondition(duel(.rime, [2, 0]).units.allSatisfy { $0.brittle > 0 })
    // The field's frost overlay follows the strongest Frost rank behind the chill, and old saves lack it.
    precondition(cold.units.allSatisfy { $0.frostRank == 0 } && duel(.rime, [0, 2]).units.allSatisfy { $0.frostRank == 2 })
    var crusted = duel(.rime, [3, 1])
    precondition(crusted.units[0].frostRank == 3)
    crusted.units[0].frostRank = nil
    let thawed = try JSONDecoder().decode(Battle.self, from: JSONEncoder().encode(crusted))
    precondition(thawed.units[0].frostRank == nil && thawed.units[0].chill > 0)
    // Lightning hops between foes.
    precondition(duel(.storm).units.allSatisfy { $0.hp < 500 })
    precondition(duel(.storm, [0, 2]).units.allSatisfy { $0.shock > 0 })
    // Golems break into two golemlings.
    let split = duel(.kiln, kinds: [.golem], hp: 1)
    precondition(split.units.filter { $0.kind == .golemling }.count == 2)
    // A rank-3 ability fires on its own cooldown.
    var volley = duel(.archer, [1, 3], kinds: Array(repeating: .goblin, count: 6))
    volley.forts[0].ability = 0
    let before = volley.units.map(\.hp).reduce(0, +)
    let effects = volley.advance(Profile())
    precondition(effects.contains { if case .strike(_, _, .arrows) = $0 { true } else { false } })
    precondition(volley.units.map(\.hp).reduce(0, +) > before - 200)  // The arrows are still falling.
    while volley.flights?.list.isEmpty == false { _ = volley.advance(Profile()) }
    precondition(volley.units.map(\.hp).reduce(0, +) < before - 200)
    // Dawn Inspire hastens neighbours.
    var camp = duel(.sun, [0, 1])
    camp.gold = 1000
    let beside = Point(camp.forts[0].at.x + 90, camp.forts[0].at.y)
    if camp.canPlace(.archer, at: beside) {
      camp.build(.archer, at: beside, profile: Profile())
      precondition(camp.aura(1).haste > 1)
    }
    // Watch levels: quick early, longer later, sockets and unlocks on schedule.
    precondition(Level.of(0) == 1 && Level.of(24) == 1 && Level.of(25) == 2 && Level.of(800) == 15)
    var veteran = Profile()
    precondition(veteran.sockets == 0 && veteran.startGold == 0 && veteran.slots == 1)
    veteran.renown = 185
    precondition(veteran.level == 7 && veteran.sockets == 2 && veteran.startGold == 15 && veteran.slots == 2)
    precondition((2...15).allSatisfy { !Level.unlocks($0).isEmpty })
    // Sockets: one rune per tower type, limited by level, swapping within a tower.
    veteran.book.runes = [.ricochet, .seeker, .pitch, .glacial]
    veteran.socket(.ricochet)
    veteran.socket(.pitch)
    veteran.socket(.glacial)
    precondition(veteran.book.sockets.count == 2 && veteran.rune(.rime) == nil)
    veteran.socket(.seeker)
    precondition(veteran.rune(.archer) == .seeker && veteran.book.sockets.count == 2)
    veteran.socket(.seeker)
    precondition(veteran.rune(.archer) == nil)
    veteran.socket(.galeheart)
    precondition(veteran.rune(.archer) == nil)
    // Rune drops: first clears always find one, never a duplicate, with bad-luck protection.
    var looter = Campaign()
    var found = Set<Rune>()
    for id in 0..<9 {
      looter.profile.clears = Set(0..<id)
      looter.depart(id)
      looter.battle.phase = .won
      looter.battle.lives = 5
      looter.settle(roll: 50, chance: 99, pick: 50)
      let drops = looter.haul!.drops.filter { $0.detail.contains("rune") }
      precondition(drops.count == 1, "mission \(id)")
      precondition(found.insert(Rune.allCases.first { $0.name == drops[0].name }!).inserted)
    }
    precondition(found.contains { $0.rarity == .epic })
    var lucky = Campaign()
    lucky.profile.book.sinceLegend = 11
    precondition(lucky.findRune(50, pick: 0)?.rarity == .legendary && lucky.profile.book.sinceLegend == 0)
    lucky.profile.book.runes = Set(Rune.allCases)
    let purse = lucky.profile.ore
    precondition(lucky.findRune(3, pick: 0) == nil && lucky.profile.ore == purse + 10 && lucky.profile.book.dust == 10)
    // The haul records renown before and after, and the levels gained.
    precondition(looter.haul!.after > looter.haul!.before)
    var climber = Campaign()
    climber.profile.renown = 20
    climber.depart(0)
    climber.battle.phase = .won
    climber.settle(roll: 50, chance: 99, pick: 50)
    precondition(climber.haul!.notes.contains { $0.hasPrefix("Level 2") })
    // Heroic roads: need the clear and level 4; the first win guarantees an epic or better.
    var hero = Campaign()
    hero.profile.clears = [0]
    hero.depart(0, heroic: true)
    precondition(!hero.battle.mission.hard)
    hero.profile.renown = 80
    hero.depart(0, heroic: true)
    precondition(hero.battle.mission.hard && hero.battle.mission.hpScale > Mission(id: 0).hpScale)
    precondition(hero.battle.mission.lineup(4).filter { $0 == .warden }.count
      > Mission(id: 0, vigil: true).lineup(4).filter { $0 == .warden }.count)
    hero.battle.phase = .won
    hero.settle(roll: 50, chance: 99, pick: 50)
    precondition(hero.profile.book.heroics == [0])
    precondition(hero.haul!.drops.contains { $0.rarity >= .epic })
    // New foes arrive in campaign order.
    precondition(!Mission(id: 0).lineup(4).contains(.warden))
    precondition(Mission(id: 1).lineup(2).contains(.warden) && !Mission(id: 1).lineup(5).contains(.wisp))
    precondition(Mission(id: 2).lineup(2).contains(.wisp) && !Mission(id: 3).lineup(5).contains(.mender))
    precondition(Mission(id: 4).lineup(4).contains(.mender) && Mission(id: 9).lineup(4).contains(.mender))
    // Rams join from the first Night watch. Tight packs stay plain for splash damage.
    precondition((1...10).allSatisfy { !Mission(id: 2).lineup($0).contains(.ram) })
    precondition(Mission(id: 4).lineup(10).filter { $0 == .ram }.count == 1)
    precondition(Mission(id: 9).lineup(3).allSatisfy { [.goblin, .wolf].contains($0) })
    // Every mission opens with the same four lessons and ends on its boss.
    for id in 0..<12 {
      let m = Mission(id: id)
      precondition((1...4).map(m.formation) == [.file, .rush, .packs, .column])
      precondition(m.formation(m.waves) == .boss && m.waves >= 8)
      for wave in 1...m.waves {
        precondition(m.lineup(wave).count == m.totalArrivals(wave))
        precondition((0..<m.totalArrivals(wave)).allSatisfy { m.gap(wave, after: $0) > 0.1 })
      }
    }

    // Reactions and new foes, at point-blank range.
    func arena(
      _ t: Tower, _ ranks: [Int] = [0, 0], kinds: [Foe] = [.goblin, .goblin],
      profile: Profile? = nil, mission: Mission = Mission(), steps: Int = 1,
      setup: (inout Unit) -> Void = { _ in }
    ) -> (Battle, [Effect]) {
      var p = profile ?? Profile()
      p.clears.formUnion([0, 1])
      var b = Battle(mission: mission)
      b.attackState = 1  // Ordinary hits for the fixed-damage comparisons.
      let road = b.layout.paths[0]
      let along = 700.0
      let spot = Point(road.at(along).x + 110, road.at(along).y)
      b.gold = 5000
      precondition(b.build(t, at: spot, profile: p))
      b.forts[0].ranks = ranks
      b.phase = .fighting
      b.wave = 1
      b.units = kinds.enumerated().map { k, kind in
        var u = Unit(id: k + 1, kind: kind, maxHP: 1000, hp: 500, distance: along + 20 - Double(k) * 20)
        setup(&u)
        return u
      }
      b.pending = [.goblin]
      b.spawnIn = 100
      var effects = [Effect]()
      for _ in 0..<steps { effects += b.advance(p) }
      while b.flights?.list.isEmpty == false { effects += b.advance(p) }
      return (b, effects)
    }
    func reacted(_ effects: [Effect], _ r: Reaction) -> Bool {
      effects.contains { if case .reaction(let x, _) = $0 { x == r } else { false } }
    }
    // All percentile pairs, including boundaries. Crit chance is conditional on a successful hit.
    for kind in Tower.allCases {
      var tower = Fort(kind: kind, at: open)
      for ranks in [[0, 0], [1, 0], [1, 3], [3, 1]] {
        tower.ranks = ranks
        let results = (0..<10_000).map { tower.result(roll: $0) }
        precondition(tower.critChance == kind.critChance + ranks.reduce(0, +))
        precondition(results.filter { $0 == .miss }.count == (100 - kind.hitChance) * 100)
        precondition(results.filter { $0 == .critical }.count == kind.hitChance * tower.critChance)
      }
    }
    func damage(_ effects: [Effect]) -> [Damage] {
      effects.compactMap { if case .damage(let hit) = $0 { return hit }; return nil }
    }
    // Known SplitMix64 states force a crit, a miss and an ordinary hit on consecutive test runs.
    var crit = duel(.archer, kinds: [.goblin], steps: 0)
    crit.attackState = 29
    let yellow = damage(crit.land(starter))
    precondition(yellow.count == 1 && yellow[0].result == .critical && yellow[0].delivery == .arrow)
    precondition(yellow[0].amount == 18 && crit.units[0].hp == 482)
    var missed = duel(.archer, kinds: [.warden], steps: 0)
    missed.units[0].shield = 100
    missed.attackState = 33
    var brand = Profile()
    brand.armory.worn.append(Item(slot: .charm, rarity: .epic, ilvl: 10, stats: [], perk: .brand))
    let miss = damage(missed.land(brand))
    precondition(miss.count == 1 && miss[0].result == .miss && miss[0].amount == 0)
    precondition(missed.units[0].burn == 0 && missed.units[0].last == nil && missed.units[0].shield == 100)
    precondition(missed.forts[0].timer > 0 && missed.forts[0].shots == 1)
    var fourth = duel(.archer, [3, 1], steps: 0)
    fourth.forts[0].shots = 3
    fourth.attackState = 33
    let guaranteed = damage(fourth.land(starter))
    precondition(guaranteed.count == 2 && guaranteed.allSatisfy { $0.result == .deadshot && $0.amount == 96 })
    precondition(!fourth.forts[0].deadshotReady)
    // Each target rolls independently. Death caps the number at the loss of remaining health.
    var blast = duel(.kiln, steps: 0)
    blast.attackState = 0
    blast.units[0].hp = 3
    let comets = damage(blast.land(starter))
    precondition(comets.map(\.amount) == [3, 39] && comets.map(\.result) == [.hit, .critical])
    precondition(comets.allSatisfy { $0.delivery == .ember })
    let shieldHit = damage(arena(.archer, kinds: [.warden]) { $0.shield = 100 }.1)
    precondition(shieldHit.first?.amount == 6)
    let overflow = damage(arena(.storm, kinds: [.warden]) { $0.shield = 10 }.1)
    precondition(overflow.first?.amount == 24) // 10 shield and 14 health.
    let armour = damage(arena(.archer, kinds: [.golem]).1)
    precondition(abs(armour[0].amount - 12 * Foe.golem.armour) < 0.001)
    var burning = arena(.kiln, [1, 0]).0
    let periodic = damage(burning.advance(starter)).filter { $0.delivery == .ongoing }
    precondition(periodic.count == 2 && periodic.allSatisfy { $0.result == .hit })
    var skill = duel(.archer, steps: 0)
    let castHits = damage(skill.cast(starter))
    // The starter bell and compass each carry 3 Focus, so the skill hits 6% harder.
    precondition(castHits.count == 2 && castHits.allSatisfy { $0.result == .hit && abs($0.amount - 31.8) < 1e-9 })
    precondition(abs(skill.cooldown - 20 * 0.94) < 1e-9 && skill.lives == 12)
    precondition(skill.attackState == 1)
    var resumedHits = try JSONDecoder().decode(Battle.self, from: JSONEncoder().encode(crit))
    var hidden = Profile()
    hidden.damageNumbers = false
    for _ in 0..<120 {
      let a = damage(crit.land(starter))
      let b = damage(resumedHits.land(hidden))
      precondition(a == b && crit.attackState == resumedHits.attackState)
    }
    // Ember on a chilled foe: Thermal Shock consumes both and bursts.
    let (thermal, steam) = arena(.kiln, [1, 0]) { $0.chill = 2 }
    precondition(reacted(steam, .thermal) && thermal.units[0].burn == 0 && thermal.units[0].chill == 0)
    precondition(thermal.units[0].hp < arena(.kiln, [1, 0]).0.units[0].hp)
    // Lightning through flame: Overload blows foes back.
    let (overload, bang) = arena(.storm) { $0.burn = 2; $0.burnDPS = 1 }
    precondition(reacted(bang, .overload) && overload.units[0].distance < 720)
    // Lightning through ice: Superconduct leaves the crowd brittle.
    let (iced, crackle) = arena(.storm) { $0.chill = 2 }
    precondition(reacted(crackle, .superconduct) && iced.units.allSatisfy { $0.brittle > 0 })
    // Dawn sears; arrows on seared foes hit harder and reveal shades.
    let plain = arena(.archer).0.units[0].hp
    let seared = arena(.archer) { $0.sear = 2 }
    precondition(reacted(seared.1, .pinpoint) && seared.0.units[0].hp < plain)
    precondition(arena(.archer, kinds: [.shade]) { $0.sear = 2 }.0.units[0].hp < 500)
    precondition(arena(.sun).0.units.contains { $0.sear > 0 })
    // Ashfall: a Heroic Abbey can't burn, so no fire reactions.
    var ashfall = Mission(id: 1)
    ashfall.heroic = true
    precondition(arena(.kiln, [1, 0], mission: ashfall).0.units.allSatisfy { $0.burn == 0 })
    // Wardens: shields soak damage; lightning breaks them faster than arrows.
    let shielded = arena(.storm, kinds: [.warden]) { $0.shield = 100 }.0.units[0]
    let arrowed = arena(.archer, kinds: [.warden]) { $0.shield = 100 }.0.units[0]
    precondition(shielded.hp == 500 && shielded.shield < arrowed.shield && arrowed.hp == 500)
    let (broken, shards) = arena(.storm, kinds: [.warden]) { $0.shield = 5 }
    precondition(broken.units[0].hp < 500 && shards.contains { if case .shieldBreak = $0 { true } else { false } })
    // Wisps fly: Ember can't touch them, arrows can, and they take the short way.
    func skyshot(_ t: Tower) -> Double {
      var p = Profile()
      p.clears = [0, 1]
      var b = Battle()
      b.gold = 5000
      let above = b.layout.skies[0].at(700)
      let spot = [(0.0, 120.0), (120, 0), (0, -120), (-120, 0), (90, 90), (-90, -90)]
        .map { Point(above.x + $0.0, above.y + $0.1) }.first { b.canPlace(t, at: $0) }!
      b.build(t, at: spot, profile: p)
      b.phase = .fighting
      b.wave = 1
      b.units = [Unit(id: 1, kind: .wisp, maxHP: 1000, hp: 500, distance: 700)]
      b.pending = [.goblin]
      b.spawnIn = 100
      _ = b.land(p)
      return b.units[0].hp
    }
    precondition(skyshot(.kiln) == 500 && skyshot(.rime) == 500 && skyshot(.archer) < 500)
    let sky = Battle(mission: Mission(id: 2))
    let wisp = Unit(id: 1, kind: .wisp, maxHP: 1, hp: 1)
    let goblin = Unit(id: 2, kind: .goblin, maxHP: 1, hp: 1)
    precondition(sky.remaining(wisp) < sky.remaining(goblin) - 400)
    // Menders heal neighbours every 2.5 seconds.
    let (mended, glow) = arena(.rime, kinds: [.mender, .goblin], steps: 2) { $0.tick = 0.01 }
    precondition(glow.contains { if case .heal = $0 { true } else { false } } && mended.units[1].hp > 490)
    // Runes change towers: Ricochet bounces, Phoenix spreads fire on burning deaths.
    var rune = Profile()
    rune.renown = 30
    rune.book.runes = [.ricochet, .phoenix]
    rune.socket(.ricochet)
    precondition(arena(.archer, profile: rune).0.units.allSatisfy { $0.hp < 500 })
    rune.renown = 150
    rune.socket(.phoenix)
    let (pyre, wings) = arena(.kiln, profile: rune, steps: 2) { $0.burn = 3; $0.burnDPS = 5; $0.hp = 1 }
    precondition(wings.contains { if case .strike(_, _, .phoenix) = $0 { true } else { false } })
    _ = pyre
    // Bronze is separate from golem armour. Seared targets take full, amplified arrow damage.
    let bronze = arena(.archer, [1, 0], kinds: [.warden]) { $0.shield = 100 }
    precondition(bronze.0.units[0].shield == 92)
    let marked = arena(.archer, [1, 0], kinds: [.warden]) { $0.shield = 100; $0.sear = 2 }
    precondition(abs(marked.0.units[0].shield - 79.2) < 0.001)
    // Galeheart fires once across the whole field, survives saving and rearms after eight seconds.
    var gale = duel(.archer, kinds: [.goblin], hp: 10000)
    var quiver = Profile()
    quiver.renown = 25
    quiver.book.runes = [.galeheart]
    quiver.socket(.galeheart)
    gale.forts[0].charge = 0
    gale.forts.append(gale.forts[0])
    gale.units[0].stun = 20
    func lances(_ events: [Effect]) -> Int {
      events.filter { if case .line(_, _, .gale) = $0 { return true }; return false }.count
    }
    precondition(lances(gale.advance(quiver)) == 1)
    gale = try JSONDecoder().decode(Battle.self, from: JSONEncoder().encode(gale))
    precondition(gale.galeCooldown == 8)
    for _ in 0..<239 { precondition(lances(gale.advance(quiver)) == 0) }
    precondition(lances(gale.advance(quiver)) + lances(gale.advance(quiver)) == 1)
    // A fatal burn on the last step cannot heal the pack or damage the gate.
    var gate = Battle()
    gate.phase = .fighting
    gate.wave = 1
    gate.units = [Unit(id: 1, kind: .mender, maxHP: 100, hp: 1,
      distance: gate.layout.paths[0].length - 0.01, burn: 1, burnDPS: 60)]
    let lastStep = gate.advance(starter)
    precondition(gate.kills == 1 && gate.lives == 12)
    precondition(lastStep.contains { if case .fall(1, _, .mender) = $0 { true } else { false } })
    precondition(!lastStep.contains { if case .heal = $0 { true } else { false } })
    gate.phase = .fighting
    gate.pending = [.golem]
    precondition(gate.advance(starter).contains { if case .arrival(.golem) = $0 { true } else { false } })
    gate.units[0].hp = 0
    precondition(gate.advance(starter).contains { if case .arrival(.golemling) = $0 { true } else { false } })
    let silent = Battle(mission: Mission(id: 5, heroic: true))
    precondition(silent.silenced && silent.mission.gearScale > Mission(id: 5).gearScale)
    precondition(abs(silent.mission.hpScale / silent.mission.gearScale - Mission(id: 5).hpScale / Mission(id: 5).gearScale * 1.08) < 1e-9)
    precondition(!Quest.delve.met(veteran))
    for (i, threshold) in Level.thresholds.enumerated() where i > 0 {
      precondition(Level.of(threshold - 1) == i && Level.of(threshold) == i + 1)
    }
    precondition(Level.of(690) == 15)
    var streak = Campaign()
    for i in 1...9 {
      if i == 9 { precondition(streak.profile.book.nextFind.contains("Next find")) }
      let tier = streak.findRune(99, pick: 0)!.rarity
      if i <= 3 { precondition(tier == .rare) }
      if i == 4 { precondition(tier == .epic) }
      if i == 9 { precondition(tier == .legendary) }
    }
    for level in [1, 8] {
      var totals = [0, 0, 0]
      for roll in 0..<100 {
        var test = Campaign()
        test.profile.renown = Level.thresholds[level - 1]
        totals[test.findRune(roll, pick: 0)!.rarity.rawValue] += 1
      }
      precondition(totals == (level == 1 ? [74, 22, 4] : [70, 22, 8]))
    }
    hero.depart(0, heroic: true)
    hero.battle.phase = .won
    hero.settle(roll: 99, chance: 60, pick: 0)
    precondition(hero.haul!.drops.isEmpty)
    hero.profile.renown = 350
    hero.depart(0, heroic: true)
    hero.battle.phase = .won
    hero.settle(roll: 99, chance: 99, pick: 0)
    precondition(hero.haul!.drops.first?.rarity == .epic)
    hero.profile.book.runes = Set(Rune.allCases)
    hero.profile.renown = 545
    hero.depart(0, heroic: true)
    hero.battle.phase = .won
    hero.settle(roll: 99, chance: 99, pick: 0)
    precondition(hero.haul!.ore == 28 && hero.profile.book.dust == 20)
    precondition(hero.haul!.notes.contains { $0.contains("dust") })
    // A save from before the shared charge can resume in combat without any optional keys.
    var prior = try JSONSerialization.jsonObject(with: JSONEncoder().encode(gale)) as! [String: Any]
    prior["galeCooldown"] = nil
    prior["attackState"] = nil
    let resumed = try JSONDecoder().decode(Battle.self, from: JSONSerialization.data(withJSONObject: prior))
    precondition(resumed.phase == .fighting && resumed.galeCooldown == nil && resumed.attackState == nil && resumed.forts.count == 2)
    // Each collection forecast tightens as tiers run out, then becomes ore.
    var book = Ledger()
    book.runes = Set(Rune.allCases.filter { $0.rarity != .legendary })
    precondition(book.nextFind.contains("Next find"))
    book.runes = Set(Rune.allCases.filter { $0.rarity == .legendary })
    precondition(book.nextFind.contains("All legendary"))
    book.runes = Set(Rune.allCases)
    precondition(book.nextFind.contains("complete"))
    // Check replay chance independently of rarity, including the flawless bonus.
    for (lives, limit) in [(12, 50), (8, 35)] {
      for chance in [limit - 1, limit] {
        var replay = Campaign()
        replay.profile.clears = [0]
        replay.battle.phase = .won
        replay.battle.lives = lives
        replay.settle(roll: 0, chance: chance, pick: 0)
        precondition(replay.profile.book.runes.contains(.galeheart) == (chance < limit))
      }
    }
    // Malformed rank arrays must restart just the battle and discard its stale report.
    var invalid = try JSONSerialization.jsonObject(with: JSONEncoder().encode(hero)) as! [String: Any]
    var brokenBattle = invalid["battle"] as! [String: Any]
    var malformed = try JSONSerialization.jsonObject(with: JSONEncoder().encode(gale.forts[0])) as! [String: Any]
    malformed["ranks"] = [0]
    brokenBattle["forts"] = [malformed]
    invalid["battle"] = brokenBattle
    let reset = try JSONDecoder().decode(Campaign.self, from: JSONSerialization.data(withJSONObject: invalid))
    precondition(reset.battle.mission.hard && reset.battle.forts.isEmpty && reset.profile.ore == hero.profile.ore)
    precondition(reset.haul == nil && reset.reward.isEmpty)
    invalid["version"] = Campaign.format + 1
    let future = try JSONSerialization.data(withJSONObject: invalid)
    precondition((try? JSONDecoder().decode(Campaign.self, from: future)) == nil)
    // Profiles written before the ledger existed still decode.
    var bare = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Profile())) as! [String: Any]
    bare["ledger"] = nil
    bare["showDamage"] = nil
    let restoredProfile = try JSONDecoder().decode(Profile.self, from: JSONSerialization.data(withJSONObject: bare))
    precondition(restoredProfile.damageNumbers)
    precondition(restoredProfile.book.runes.isEmpty && restoredProfile.level == 1)

    // A version 1 save keeps its profile and mission but restarts the battle on the new map.
    var old = Campaign()
    old.profile.ore = 77
    old.profile.clears = [0, 1, 2, 3]
    old.depart(4)
    var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as! [String: Any]
    var oldBattle = json["battle"] as! [String: Any]
    oldBattle["forts"] = ["1": ["kind": "archer", "branch": 2]]
    oldBattle["gold"] = 3
    json["battle"] = oldBattle
    json["version"] = 1
    let migrated = try JSONDecoder().decode(
      Campaign.self, from: JSONSerialization.data(withJSONObject: json))
    precondition(migrated.version == Campaign.format && migrated.profile.ore == 77)
    precondition(migrated.battle.mission.id == 4 && migrated.battle.forts.isEmpty && migrated.battle.gold == 140)
    // A Siege Ram breaks into four wolves where it falls, and shrugs off stuns and pushback.
    let (rammed, rammedFx) = arena(.kiln, [0, 2], kinds: [.ram], steps: 2) { $0.hp = 1 }
    precondition(rammed.units.filter { $0.kind == .wolf }.count == 4 && !rammed.units.contains { $0.kind == .ram })
    precondition(rammedFx.contains { if case .fall(_, _, .ram) = $0 { return true } else { return false } })
    let (shell, _) = arena(.kiln, [0, 2], kinds: [.ram], steps: 2)
    precondition(shell.units[0].kind == .ram && shell.units[0].stun == 0)
    // The training yard opens after Thornvale: free gold, no hearts lost and nothing to settle.
    var yard = Campaign()
    yard.depart(0, trial: true)
    precondition(!yard.battle.mission.sandbox)
    yard.profile.clears = [0]
    yard.depart(1, trial: true)
    precondition(yard.battle.mission.sandbox && yard.battle.mission.vigil && yard.battle.gold >= 50_000)
    precondition(yard.battle.mission.name == "Training yard" && yard.battle.mission.waves == Int.max)
    yard.battle.forts = [Fort(kind: .archer, at: Point(0, 0))]
    yard.battle.start()
    yard.battle.units = [Unit(id: 99, kind: .boss, maxHP: 50, hp: 50, distance: yard.battle.layout.paths[0].length)]
    _ = yard.battle.advance(Profile())
    precondition(yard.battle.lives == 12 && yard.battle.breach?.foe == .boss && !yard.battle.finished)
    yard.battle.phase = .lost
    let renown = yard.profile.renown
    yard.settle(roll: 0, chance: 0, pick: 0)
    precondition(yard.profile.renown == renown && yard.haul == nil)
    // An older save can restore a longer queue than the current lineup; spawning must stay on the road.
    var stale = Battle(mission: Mission(id: 0, vigil: true))
    stale.forts = [Fort(kind: .archer, at: Point(0, 0))]
    stale.wave = 9; stale.start()
    precondition(stale.wave == 10 && stale.mission.formation(10) == .carrier)
    stale.pending = [Foe](repeating: .goblin, count: stale.mission.totalArrivals(10) + 6)
    for _ in 0..<60 { _ = stale.advance(Profile()) }
    precondition(!stale.units.isEmpty && stale.units.allSatisfy { $0.lane >= 0 })
    // A ram broken at the gate does not spill wolves past it.
    var brink = Battle(mission: Mission(id: 4))
    brink.forts = [Fort(kind: .archer, at: Point(0, 0))]
    brink.wave = 9; brink.start(); brink.pending = []
    let end = brink.layout.paths[0].length
    brink.units = [Unit(id: 1, kind: .ram, maxHP: 1, hp: 0, lane: 0, distance: end - 5)]
    _ = brink.advance(Profile())
    precondition(brink.units.contains { $0.kind == .wolf } && brink.units.allSatisfy { $0.distance < end } && brink.lives == 12)
    // No road repeats a formation back to back.
    for id in 0..<12 {
      let m = Mission(id: id)
      for wave in 2...m.waves { precondition(m.formation(wave) != m.formation(wave - 1), "road \(id) wave \(wave) repeats") }
    }
    // Rank 2 is the commitment: the preview warns that it caps the other path.
    var fork = Fort(kind: .archer, at: Point(0, 0))
    precondition(!fork.locks(0))
    fork.ranks = [1, 1]
    precondition(fork.locks(0) && fork.locks(1))
    fork.ranks = [2, 1]
    precondition(!fork.locks(0) && !fork.locks(1))
    // The shell cracks once, as it drops below half health, before it breaks.
    let (_, crackFx) = arena(.archer, kinds: [.ram], steps: 60) { $0.hp = 520 }
    precondition(crackFx.filter { if case .crack = $0 { return true } else { return false } }.count == 1)
    precondition(Battle(mission: Mission(id: 4)).mission.formation(10) == .carrier)
    var preview = Battle(mission: Mission(id: 4))
    preview.wave = 9
    precondition(preview.incoming == .ram && preview.preview.hasPrefix("Siege ram"))
    // Defeat reports name a hypothesis: an unseen Shade points at detection.
    var veil = Battle()
    veil.forts = [Fort(kind: .kiln, at: Point(0, 0))]
    veil.phase = .fighting
    veil.wave = 5
    veil.units = [Unit(id: 1, kind: .shade, maxHP: 50, hp: 50, distance: veil.layout.paths[0].length)]
    _ = veil.advance(Profile())
    precondition(veil.breach?.unseen == true && veil.diagnosis.contains("Hawkeye"), veil.diagnosis)
    try gear(open, duel, damage)
    stash(open)
    print("Levels, runes, reactions, new foes, heroics, placement, paths, combat, rewards, losses, idle cap and mid-wave restore passed")
  }
  /// Gear in battle, loot drops, settlement and the version 2 migration.
  static func gear(
    _ open: Point, _ duel: (Tower, [Int], [Foe], Double, Double, Int, Aim?) -> Battle,
    _ damage: ([Effect]) -> [Damage]
  ) throws {
    func fight(_ t: Tower, _ ranks: [Int] = [0, 0], kinds: [Foe] = [.goblin]) -> Battle {
      duel(t, ranks, kinds, 0, 500, 0, nil)
    }
    func wearing(_ items: [Item]) -> Profile {
      var p = Profile()
      p.armory.worn += items
      return p
    }
    func armour(_ set: GearSet, _ count: Int) -> [Item] {
      [Slot.helm, .gloves, .mantle].prefix(count).map { Item(slot: $0, rarity: .epic, ilvl: 10, stats: [], set: set) }
    }
    let plain = Profile()
    // Might and the family's affinity multiply tower damage.
    let strong = wearing([Item(slot: .gloves, rarity: .legendary, ilvl: 34, stats: [.might, .affinity], school: .archer)])
    var a = fight(.archer), b = fight(.archer)
    let (base, boosted) = (damage(a.land(plain))[0], damage(b.land(strong))[0])
    precondition(base.result == boosted.result && abs(boosted.amount - base.amount * 1.19) < 1e-9)
    // Reach, haste and fortune.
    let rich = wearing([Item(slot: .helm, rarity: .rare, ilvl: 20, stats: [.fortune, .reach])])
    precondition(Battle().clearGold(rich) == Battle().clearGold(plain) + 4)
    precondition(abs(Battle().reach(.archer, at: open, rich) / Battle().reach(.archer, at: open, plain) - 1.02) < 1e-9)
    let quick = wearing([Item(slot: .gloves, rarity: .legendary, ilvl: 34, stats: [.haste])])
    var hasted = fight(.archer)
    _ = hasted.advance(quick)
    precondition(abs(hasted.forts[0].timer - Tower.archer.delay / 1.05) < 1e-9)
    // Precision adds critical points to every attack.
    let precise = wearing([Item(slot: .helm, rarity: .uncommon, ilvl: 10, stats: [.precision])])
    precondition(precise.stat(.precision) == 1)
    // Huntsman: 175% criticals with two pieces, and 5 more critical points for Archers and Ballistae with three.
    var hunted = fight(.archer)
    hunted.attackState = 29
    let sure = damage(hunted.land(wearing(armour(.huntsman, 3))))
    precondition(sure[0].result == .critical && abs(sure[0].amount - 12 * 1.75) < 1e-9)
    precondition(Quest.hoard.met(wearing(armour(.huntsman, 3))) && !Quest.hoard.met(wearing(armour(.huntsman, 2))))
    // Rimeward lengthens chill; Pyre strengthens burns and blight.
    var cold = fight(.rime)
    _ = cold.advance(wearing(armour(.rimeward, 2)))
    precondition(abs(cold.units[0].chill - 2.4 * 1.3) < 1e-9)
    var pyre = fight(.kiln, [1, 0])
    _ = pyre.land(wearing(armour(.pyre, 2)))
    precondition(pyre.units[0].burnDPS == 10)
    // Bellwarden: 2 s off the skill with two pieces; 30% harder with three.
    let starterFocus = 0.94
    var ward = fight(.archer, kinds: [.goblin, .goblin])
    ward.lives = 5
    let rung = damage(ward.cast(wearing(armour(.bellwarden, 3))))
    precondition(abs(ward.cooldown - 18 * starterFocus) < 1e-9 && ward.lives == 7)
    precondition(rung.allSatisfy { abs($0.amount - 30 * 1.06 * 1.3) < 1e-9 })
    // The weapon sets the skill: a bow volleys the first four foes; Fletching hits every foe for less.
    var bowman = Profile()
    bowman.armory.worn[0] = Item(id: 1, slot: .weapon, rarity: .rare, ilvl: 10, stats: [], arm: .bow)
    let six = [Foe](repeating: .goblin, count: 6)
    var volley = fight(.archer, kinds: six)
    precondition(damage(volley.cast(bowman)).map(\.amount).filter { $0 > 100 }.count == 4)
    bowman.armory.worn[0].perk = .fletching
    var fletched = fight(.archer, kinds: six)
    precondition(damage(fletched.cast(bowman)).count == 6 && volley.lives == 12)
    // Focus recharge stops at half.
    let sage = wearing((0..<4).map { _ in Item(slot: .helm, rarity: .legendary, ilvl: 34, stats: [.focus]) })
    var calm = fight(.archer)
    _ = calm.cast(sage)
    precondition(sage.stat(.focus) > 50 && abs(calm.cooldown - 10) < 1e-9)

    // Loot: drops come from the watch's own seed, never the combat stream, and bosses always drop.
    var spoils = Battle(mission: Mission(id: 2))
    spoils.phase = .fighting
    spoils.wave = 10
    spoils.units = [Unit(id: 5, kind: .boss, maxHP: 10, hp: 0, distance: 10)]
    let fx = spoils.advance(plain)
    let item = spoils.found!.first!
    precondition(spoils.found!.count == 1 && item.rarity >= .rare && item.ilvl == 14 && spoils.attackState == nil)
    precondition(fx.contains { if case .loot(_, let r) = $0 { r == item.rarity } else { false } })
    // Past the Pilgrimages a boss drops set armour that completes the set closest to finished.
    let closest = wearing(armour(.huntsman, 2)).setPiece(9, ilvl: 15, rarity: .rare)
    precondition(closest.set == .huntsman && closest.slot == .mantle && closest.rarity == .epic)
    let pending = wearing(armour(.pyre, 1)).setPiece(9, ilvl: 15, rarity: .legendary, pending: [closest])
    precondition(pending.set == .huntsman && pending.rarity == .legendary)
    var lord = Battle(mission: Mission(id: 3))
    lord.phase = .fighting
    lord.wave = 10
    lord.units = [Unit(id: 5, kind: .boss, maxHP: 10, hp: 0, distance: 10)]
    _ = lord.advance(wearing(armour(.rimeward, 1)))
    precondition(lord.found!.first!.set == .rimeward && lord.found!.first!.slot != .helm)
    // Replays find different gear; the same seed finds the same gear.
    func haul(_ seed: UInt64) -> [Item] {
      var b = Battle(mission: Mission(id: 3))
      b.lootSeed = seed
      b.phase = .fighting
      b.wave = 4
      b.pending = [.goblin]
      b.spawnIn = 100
      b.units = (1...600).map { Unit(id: $0, kind: .goblin, maxHP: 10, hp: 0, distance: 10) }
      _ = b.advance(plain)
      return b.found ?? []
    }
    precondition(haul(7) == haul(7) && haul(7) != haul(8))
    precondition((1...10).contains(haul(7).count) && haul(7).allSatisfy { $0.ilvl == 15 })
    // Rarity odds by band, and what each rarity carries.
    var tally = [Rarity: Int]()
    for s in 0..<10_000 {
      let it = Item.roll(UInt64(s), ilvl: 10, band: 0)
      tally[it.rarity, default: 0] += 1
      precondition(it.stats.count == it.rarity.lines && Set(it.stats).count == it.stats.count)
      precondition(it.stats.contains(.affinity) == (it.school != nil) && !it.name.isEmpty)
      switch it.slot {
      case .charm: precondition(it.perk != nil && (it.rarity >= .epic || !it.perk!.epic))
      case .weapon: precondition(it.arm != nil && (it.perk == nil) == (it.rarity < .epic) && (it.perk.map { $0.arm == it.arm } ?? true))
      default: precondition((it.set != nil) == (it.rarity >= .epic) && it.perk == nil)
      }
    }
    precondition(tally[.legendary] == nil && abs(tally[.uncommon]! - 7000) < 250 && abs(tally[.epic]! - 400) < 80, "\(tally)")
    precondition(Item.roll(3, ilvl: 30, band: 4, floor: .epic).rarity >= .epic)
    precondition(Mission(id: 9).lootFloor(.boss, wave: 12) == .epic && Mission(id: 9).lootFloor(.boss, wave: 6) == .rare)
    precondition(Mission(id: 9).itemLevel(1) == 25 && Mission(id: 8, heroic: true).itemLevel(1) == 29)
    precondition(Mission(id: 0, vigil: true).itemLevel(30) == 30)

    // Settlement keeps finds even in defeat, and salvages them once the bag is full.
    var trip = Campaign()
    trip.depart(0)
    trip.battle.found = [item]
    trip.battle.phase = .lost
    trip.settle(roll: 99, chance: 99, pick: 0)
    precondition(trip.profile.armory.bag.count == 1 && trip.haul!.drops.map(\.name) == [item.name])
    precondition(trip.reward.contains(item.rarity.name + " find • " + item.name))
    trip.profile.armory.bag += [Item](repeating: item, count: Gear.capacity - 1)
    trip.depart(0)
    trip.battle.found = [item, item]
    trip.battle.phase = .lost
    let ore = trip.profile.ore
    trip.settle(roll: 99, chance: 99, pick: 0)
    precondition(trip.profile.armory.bag.count == Gear.capacity && trip.profile.ore == ore + 2 * item.rarity.salvage)
    precondition(trip.haul!.notes.contains { $0.hasPrefix("Bag full") })
    // The training yard drops nothing.
    var yard = Battle(mission: Mission(id: 0, vigil: true, trial: true))
    yard.phase = .fighting
    yard.units = [Unit(id: 1, kind: .boss, maxHP: 1, hp: 0, distance: 1)]
    _ = yard.advance(plain)
    precondition(yard.found == nil)

    // A version 2 save: the Mage selected with her second talent, the Knight's Tithe, three relics.
    var legacy = Campaign()
    legacy.profile.clears = [0, 1, 9]
    legacy.profile.renown = 60
    var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(legacy)) as! [String: Any]
    var profile = json["profile"] as! [String: Any]
    profile["gear"] = nil
    profile["hero"] = "mage"
    profile["talents"] = ["mage", 1]
    profile["paths"] = ["knight", [1, 0]]
    profile["owned"] = ["compass", "prism", "lantern"]
    profile["item"] = "prism"
    profile["second"] = "lantern"
    profile["training"] = 1
    profile["misses"] = 2
    json["profile"] = profile
    json["version"] = 2
    let moved = try JSONDecoder().decode(Campaign.self, from: JSONSerialization.data(withJSONObject: json)).profile
    let g = moved.armory
    precondition(moved.wardenName == "Mara" && moved.arm == .staff && moved.wears(.thaw))
    precondition(g.worn.map(\.slot) == [.weapon, .charm, .charm] && moved.wears(.prism) && moved.wears(.lantern))
    precondition(g.worn[1].perk == .prism && g.worn[2].rarity == .epic && g.worn[1].rarity == .rare)
    precondition(g.bag.contains { $0.arm == .bell && $0.perk == .tithe && $0.rarity == .epic })
    precondition(g.bag.contains { $0.arm == .bow && $0.perk == .quickdraw } && g.bag.contains { $0.perk == .compass })
    precondition(g.worn.allSatisfy { $0.ilvl == 25 } && Set((g.worn + g.bag).map(\.id)).count == 6 && g.serial == 6)
    // Migration runs once: the next load keeps the gear as saved.
    let again = try JSONDecoder().decode(Campaign.self, from: JSONEncoder().encode(
      try JSONDecoder().decode(Campaign.self, from: JSONSerialization.data(withJSONObject: json))))
    precondition(again.profile.armory.worn == g.worn && again.version == Campaign.format)

    // A version 3 save from before the single Warden stored a heritage. It loads, and the skill
    // still follows the equipped weapon, not the old heritage.
    var heritage = Campaign()
    heritage.profile.armory.worn[0].arm = .bow
    heritage.profile.nickname = "Orrin"
    var old = try JSONSerialization.jsonObject(with: JSONEncoder().encode(heritage)) as! [String: Any]
    var oldProfile = old["profile"] as! [String: Any]
    oldProfile["look"] = "mage"
    old["profile"] = oldProfile
    let kept = try JSONDecoder().decode(Campaign.self, from: JSONSerialization.data(withJSONObject: old)).profile
    precondition(kept.arm == .bow && kept.wardenName == "Orrin" && kept.armory.worn == heritage.profile.armory.worn)
    precondition(Profile().wardenName == "Mara" && Profile().arm == .bell)
  }

}

extension Battle {
  /// One tick, then on until every shot fired in it has landed.
  mutating func land(_ p: Profile) -> [Effect] {
    var effects = advance(p)
    while flights?.list.isEmpty == false { effects += advance(p) }
    return effects
  }
}

extension Rules {
  /// Materials from the road, reforging and the Warden's tower sheet.
  static func stash(_ open: Point) {
    // A win pays one material per 10 kills plus 3, in the road's land. A loss pays only for kills.
    var c = Campaign()
    c.depart(0)
    c.battle.phase = .won
    c.battle.kills = 34
    c.settle(roll: 99, chance: 99, pick: 99)
    precondition(c.profile.held(.vale) == 6 && c.profile.held(.abbey) == 0)
    precondition(c.haul?.notes.contains { $0.hasPrefix("+6 Briar Resin") } == true)
    c.profile.clears.insert(2)
    c.depart(3)
    c.battle.phase = .lost
    c.battle.kills = 9
    c.settle(roll: 99, chance: 99, pick: 99)
    precondition(c.profile.held(.abbey) == 0 && c.haul?.notes.contains { $0.contains("Cinder Ash") } == false)
    // Every stat has a material, so no stat is out of reach.
    precondition(Set(Material.allCases.flatMap(\.stats)) == Set(Stat.allCases))
    // A new profile carries no materials.
    var p = Profile()
    let rare = Item(id: 7, slot: .helm, rarity: .rare, ilvl: 20, stats: [.might, .fortune])
    p.armory.bag.append(rare)
    precondition(!p.reforge(7, line: 1, to: .reach))  // No resin yet.
    p.gather(.vale, 5)
    precondition(!p.reforge(7, line: 1, to: .might))  // Already on the item.
    precondition(!p.reforge(7, line: 2, to: .reach))  // No third line.
    precondition(!p.reforge(7, line: 1, to: .affinity))  // Affinity names a tower.
    precondition(p.reforge(7, line: 1, to: .reach) && p.held(.vale) == 2)
    precondition(p.armory.bag[0].stats == [.might, .reach] && p.armory.bag[0].value(.reach) == 2)
    // Affinity costs silver and names a tower; retuning it to another tower is a reforge too.
    p.gather(.vault, 6)
    precondition(p.reforge(7, line: 0, to: .affinity, school: .kiln) && p.armory.bag[0].school == .kiln)
    precondition(!p.reforge(7, line: 0, to: .affinity, school: .kiln))
    precondition(p.reforge(7, line: 0, to: .affinity, school: .storm) && p.held(.vault) == 0)
    // Worn items reforge in place and the battle sees the change.
    p.gather(.abbey, 3)
    p.renown = 25  // The helm slot opens at level 2.
    p.equip(7)
    precondition(p.reforge(7, line: 0, to: .might) && p.armory.worn.last?.school == nil && p.stat(.might) == 2)
    let roundTrip = try! JSONDecoder().decode(Profile.self, from: JSONEncoder().encode(p))
    precondition(roundTrip.held(.abbey) == 0 && roundTrip.held(.vale) == 2)
    // The sheet matches the battle's own range and damage formulas.
    let geared = Item(id: 8, slot: .gloves, rarity: .legendary, ilvl: 34, stats: [.might, .affinity, .reach], school: .archer)
    p.armory.worn.append(geared)
    let s = p.sheet(.archer)
    let b = Battle(mission: Mission(id: 0))
    precondition(abs(s.range - b.reach(.archer, at: open, p)) < 1e-9)
    precondition(abs(s.damage - 12 * (1 + Double(p.stat(.might) + p.stat(.affinity, .archer)) / 100)) < 1e-9)
    precondition(p.sheet(.kiln).damage < 26 * (1 + Double(p.stat(.might) + 20) / 100))
    print("Materials, reforging and the gear sheet passed")
  }
}
