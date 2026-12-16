import Foundation

@main enum Rules {
  static func main() throws {
    var c = Campaign()
    c.depart(8)
    precondition(c.battle.mission.id == 0)
    let starter = c.profile
    precondition(!c.battle.build(.sun, at: 0, profile: starter))
    precondition(!c.battle.build(.archer, at: 9, profile: starter))
    c.battle.start()
    precondition(c.battle.phase == .ready)
    precondition(c.battle.build(.archer, at: 1, profile: starter))
    precondition(!c.battle.build(.archer, at: 1, profile: starter))
    c.battle.specialize(1, 1)
    c.battle.specialize(1, 2)
    precondition(c.battle.forts[1]?.branch == 1 && c.battle.gold == 45)
    c.battle.sell(1, starter)
    precondition(c.battle.gold == 140)
    c.battle.build(.archer, at: 1, profile: starter)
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
      precondition(land.road.sites.count == 9)
      precondition(land.road.at(land.road.length) == land.road.points.last)
    }
    c.depart(1, vigil: true)
    precondition(c.battle.mission.vigil && c.battle.mission.lineup(3).contains(.boss))
    precondition(c.battle.mission.lineup(300).count == 25)
    c.battle.build(.archer, at: 1, profile: c.profile)
    c.battle.build(.kiln, at: 4, profile: c.profile)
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
    c.battle.build(.archer, at: 1, profile: c.profile)
    c.battle.start()
    c.battle.sell(1, c.profile)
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
    // Signatures need a specialisation, cost 80, refund with the tower and change combat.
    c = Campaign()
    c.battle.gold = 1000
    c.battle.build(.archer, at: 1, profile: c.profile)
    c.battle.master(1)
    precondition(c.battle.forts[1]?.mastered == nil && c.battle.gold == 955)
    c.battle.specialize(1, 2)
    c.battle.master(1)
    c.battle.master(1)
    precondition(c.battle.forts[1]?.mastered == true && c.battle.gold == 825)
    c.battle.sell(1, c.profile)
    precondition(c.battle.gold == 1000)
    func duel(_ t: Tower, mastered: Bool, chill: Double = 0, hp: Double = 500) -> [Double] {
      var p = Profile()
      p.clears = [0, 1]
      var b = Battle()
      b.gold = 1000
      b.build(t, at: 4, profile: p)
      b.forts[4]?.branch = 1
      b.forts[4]?.mastered = mastered
      b.phase = .fighting
      b.wave = 1
      let site = b.road.sites[4]
      // Place two enemies on the road point closest to the tower.
      let best = stride(from: 0.0, to: b.road.length, by: 5).min {
        b.road.at($0).distance(site) < b.road.at($1).distance(site)
      }!
      b.units = [
        Unit(id: 1, kind: .goblin, maxHP: 1000, hp: hp, distance: best + 20, chill: chill),
        Unit(id: 2, kind: .goblin, maxHP: 1000, hp: 500, distance: best, chill: chill),
      ]
      b.pending = [.goblin]
      b.spawnIn = 100
      _ = b.advance(p)
      return b.units.map(\.hp)
    }
    precondition(duel(.archer, mastered: false) == [488, 500])
    precondition(duel(.archer, mastered: true) == [488, 488])
    precondition(duel(.rime, mastered: false, chill: 1, hp: 155) == [145, 500])
    precondition(duel(.rime, mastered: true, chill: 1, hp: 155).count == 1)
    precondition(duel(.kiln, mastered: true) == [466, 466])
    precondition(duel(.sun, mastered: true, hp: 600) == [568, 484])
    print("Rules, rewards, losses, idle cap and mid-wave restore passed")
  }
}
