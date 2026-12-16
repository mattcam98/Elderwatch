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
    precondition(vale.ground(Point(330, 520)) == .rise)
    // Locked towers, roads, water and crowding are refused.
    precondition(!c.battle.build(.sun, at: open, profile: starter))
    precondition(!c.battle.build(.archer, at: road, profile: starter))
    precondition(!c.battle.build(.archer, at: river, profile: starter))
    c.battle.start()
    precondition(c.battle.phase == .ready)
    precondition(c.battle.build(.archer, at: open, profile: starter))
    precondition(!c.battle.build(.archer, at: Point(open.x + 40, open.y), profile: starter))
    precondition(c.battle.canPlace(.archer, at: Point(open.x + 80, open.y)))
    // High ground adds reach.
    precondition(c.battle.reach(.archer, at: Point(330, 520), starter) > c.battle.reach(.archer, at: open, starter))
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
    for _ in 0..<900 {
      _ = c.battle.advance(starter)
      _ = restored.battle.advance(starter)
    }
    precondition(restored.battle.lives == c.battle.lives && restored.battle.gold == c.battle.gold)
    precondition(c.battle.phase == .ready)
    c.profile.auto = true
    for _ in 0..<10000 { _ = c.battle.advance(c.profile) }
    precondition(c.battle.phase == .lost)
    c.settle(roll: 0)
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
      c.settle(roll: 99)
      let ore = c.profile.ore
      c.settle(roll: 99)
      precondition(c.profile.ore == ore && c.profile.clears.count == id + 1)
    }
    precondition(c.profile.owned.count == 2 && c.profile.has(.sun) && c.profile.has(.mage))
    let missing = Relic.allCases.first { !c.profile.owned.contains($0) }!
    c.profile.equip(missing)
    let ore = c.profile.ore
    c.profile.equip(missing)
    precondition(c.profile.ore == ore && c.profile.crafts == 1)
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
    c.settle(roll: 5)
    precondition(c.profile.records[.abbey] == c.battle.wave - 1)
    // Delves: locked until that road's Night watch, two guaranteed epics, then a second slot.
    c = Campaign()
    c.profile.clears = Set(0..<9)
    precondition(c.profile.open(9) && c.profile.open(11) && !c.profile.open(12))
    c.profile.clears = [0, 1, 2]
    precondition(!c.profile.open(9))
    c.profile.clears.insert(3)
    c.depart(9)
    precondition(c.battle.mission.delve && c.battle.mission.waves == 7)
    precondition(c.battle.mission.lineup(4).contains(.boss) && !c.battle.mission.lineup(5).contains(.boss))
    precondition(c.profile.slots == 1 && !c.profile.wears(.lantern))
    c.profile.equip(.lantern)
    precondition(c.profile.item == .compass)
    c.battle.phase = .won
    c.settle(roll: 99)
    precondition(c.profile.owned.contains(.lantern) && c.profile.slots == 2 && c.profile.claimed.isEmpty)
    c.depart(9)
    c.battle.phase = .won
    c.settle(roll: 99)
    precondition(c.profile.owned.isSuperset(of: [.lantern, .ossuary]))
    c.profile.equip(.lantern)
    c.profile.equip(.ossuary)
    precondition(c.profile.wears(.lantern) && c.profile.wears(.ossuary) && !c.profile.wears(.compass))
    c.profile.claim(.delve)
    precondition(c.profile.claimed.contains(.delve))
    c.depart(9)
    c.battle.build(.archer, at: open, profile: c.profile)
    c.battle.start()
    c.battle.sell(0, c.profile)
    precondition(c.battle.gold == 140)
    // Talent tiers have no effect until their rank, and choices are kept per hero.
    c.profile.choose(1, 1)
    precondition(c.profile.path(1) == nil)
    c.profile.renown = 100
    precondition(c.profile.path(1, is: 1) && c.profile.path(2, is: 0))
    c.profile.hero = .ranger
    precondition(c.profile.path(1, is: 0))
    let saved = try JSONDecoder().decode(Campaign.self, from: JSONEncoder().encode(c))
    precondition(saved.profile.second == .lantern && saved.profile.paths?[.knight] == [1, 0])
    // Combat: each tower's identity, upgrade and status effect, at point-blank range.
    func duel(
      _ t: Tower, _ ranks: [Int] = [0, 0], kinds: [Foe] = [.goblin, .goblin], chill: Double = 0,
      hp: Double = 500, steps: Int = 1, aim: Aim? = nil
    ) -> Battle {
      var p = Profile()
      p.clears = [0, 1]
      var b = Battle()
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
      return b
    }
    // Arrows: one target, armour halves them against golems; Bodkin pierces.
    precondition(duel(.archer).units.map(\.hp) == [488, 500])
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
      looter.settle(roll: 50)
      let drops = looter.haul!.drops.filter { $0.detail.contains("rune") }
      precondition(drops.count == 1, "mission \(id)")
      precondition(found.insert(Rune.allCases.first { $0.name == drops[0].name }!).inserted)
    }
    precondition(found.contains { $0.rarity == .epic })
    var lucky = Campaign()
    lucky.profile.book.sinceLegend = 11
    precondition(lucky.findRune(50)?.rarity == .legendary && lucky.profile.book.sinceLegend == 0)
    lucky.profile.book.runes = Set(Rune.allCases)
    let purse = lucky.profile.ore
    precondition(lucky.findRune(3) == nil && lucky.profile.ore == purse + 10 && lucky.profile.book.dust == 10)
    // The haul records renown before and after, and the levels gained.
    precondition(looter.haul!.after > looter.haul!.before)
    var climber = Campaign()
    climber.profile.renown = 20
    climber.depart(0)
    climber.battle.phase = .won
    climber.settle(roll: 50)
    precondition(climber.haul!.notes.contains { $0.hasPrefix("Level 2") })
    // Heroic roads: need the clear and level 4; the first win guarantees an epic or better.
    var hero = Campaign()
    hero.profile.clears = [0]
    hero.depart(0, heroic: true)
    precondition(!hero.battle.mission.hard)
    hero.profile.renown = 80
    hero.depart(0, heroic: true)
    precondition(hero.battle.mission.hard && hero.battle.mission.hpScale > Mission(id: 0).hpScale)
    precondition(hero.battle.mission.lineup(3).filter { $0 == .warden }.count
      > Mission(id: 0, vigil: true).lineup(3).filter { $0 == .warden }.count)
    hero.battle.phase = .won
    hero.settle(roll: 50)
    precondition(hero.profile.book.heroics == [0])
    precondition(hero.haul!.drops.contains { $0.rarity >= .epic })
    // New foes arrive in campaign order.
    precondition(!Mission(id: 0).lineup(4).contains(.warden))
    precondition(Mission(id: 1).lineup(2).contains(.warden) && !Mission(id: 1).lineup(5).contains(.wisp))
    precondition(Mission(id: 2).lineup(2).contains(.wisp) && !Mission(id: 3).lineup(5).contains(.mender))
    precondition(Mission(id: 4).lineup(3).contains(.mender) && Mission(id: 9).lineup(3).contains(.mender))

    // Reactions and new foes, at point-blank range.
    func arena(
      _ t: Tower, _ ranks: [Int] = [0, 0], kinds: [Foe] = [.goblin, .goblin],
      profile: Profile? = nil, mission: Mission = Mission(), steps: Int = 1,
      setup: (inout Unit) -> Void = { _ in }
    ) -> (Battle, [Effect]) {
      var p = profile ?? Profile()
      p.clears.formUnion([0, 1])
      var b = Battle(mission: mission)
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
      return (b, effects)
    }
    func reacted(_ effects: [Effect], _ r: Reaction) -> Bool {
      effects.contains { if case .reaction(let x, _) = $0 { x == r } else { false } }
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
      _ = b.advance(p)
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
    // Profiles written before the ledger existed still decode.
    var bare = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Profile())) as! [String: Any]
    bare["ledger"] = nil
    let restoredProfile = try JSONDecoder().decode(Profile.self, from: JSONSerialization.data(withJSONObject: bare))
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
    precondition(migrated.version == 2 && migrated.profile.ore == 77)
    precondition(migrated.battle.mission.id == 4 && migrated.battle.forts.isEmpty && migrated.battle.gold == 140)
    print("Levels, runes, reactions, new foes, heroics, placement, paths, combat, rewards, losses, idle cap and mid-wave restore passed")
  }
}
