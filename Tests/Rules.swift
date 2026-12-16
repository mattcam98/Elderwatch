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
    print("Placement, paths, combat, rewards, losses, idle cap and mid-wave restore passed")
  }
}
