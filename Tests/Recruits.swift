import Foundation

/// Rules for the Thorn, Ballista and Belfry, the towers unlocked on the Night watch roads.
@main enum Recruits {
  static func foe(_ b: inout Battle, _ kind: Foe, at distance: Double, hp: Double = 400) -> Int {
    b.serial += 1
    b.units.append(Unit(id: b.serial, kind: kind, maxHP: hp, hp: hp, lane: 0, distance: distance))
    return b.units.count - 1
  }
  static func fight(_ id: Int = 3) -> Battle {
    var b = Battle(mission: Mission(id: id))
    b.phase = .fighting
    b.wave = 1
    b.gold = 2000
    return b
  }

  static func main() {
    // Unlocks follow the Night watch roads, and each first clear announces its tower.
    var c = Campaign()
    precondition(!c.profile.has(.thorn) && !c.profile.has(.ballista) && !c.profile.has(.belfry))
    c.profile.clears = [0, 1, 2]
    c.depart(3)
    c.battle.phase = .won
    c.battle.lives = 12
    c.settle(roll: 99, chance: 99, pick: 0)
    precondition(c.profile.has(.thorn) && !c.profile.has(.ballista))
    precondition(c.haul!.notes.contains { $0.hasPrefix("Thorn unlocked") })

    // The roster holds five towers. A full roster refuses a sixth, and the last tower stays.
    var p = Profile()
    p.clears = Set(0..<6)
    precondition(p.deck == [.archer, .kiln, .rime, .storm, .sun])
    p.enlist(.thorn)
    precondition(!p.deck.contains(.thorn))
    p.enlist(.storm)
    p.enlist(.thorn)
    precondition(p.deck == [.archer, .kiln, .rime, .sun, .thorn])
    for t in [Tower.archer, .kiln, .rime, .sun] { p.enlist(t) }
    p.enlist(.thorn)
    precondition(p.deck == [.thorn])
    // Locked towers can't join.
    var fresh = Profile()
    fresh.enlist(.belfry)
    precondition(!fresh.deck.contains(.belfry))

    let open = Profile()
    var unlocked = Profile()
    unlocked.clears = Set(0..<6)
    precondition(!fresh.has(.ballista))
    var refused = fight()
    precondition(!refused.build(.ballista, at: Point(330, 300), profile: open))

    // Blight stacks to three, deals damage over time and stops a Mender's heal.
    var b = fight()
    let spot = b.layout.paths[0].at(380)
    let tower = Point(spot.x + 120, spot.y)
    precondition(b.build(.thorn, at: tower, profile: unlocked) || b.canPlace(.thorn, at: tower) == false)
    if b.forts.isEmpty {
      b.forts.append(Fort(kind: .thorn, at: tower))
    }
    // Thorns aim at the strongest foe, so the goblin draws the blight and the Mender tries to heal it.
    let target = foe(&b, .goblin, at: 380, hp: 5000)
    let mender = foe(&b, .mender, at: 380, hp: 5000)
    b.units[target].hp = 3000
    b.units[mender].hp = 500
    b.units[mender].tick = 1.5  // as when a Mender spawns
    var stacks = 0
    for _ in 0..<150 {
      _ = b.advance(unlocked)
      stacks = max(stacks, b.units.map(\.stacks).max() ?? 0)
      b.units[0].distance = 380
      b.units[1].distance = 380
    }
    precondition(stacks == 3, "blight caps at three stacks, saw \(stacks)")
    // Unblighted, the Mender would restore about 600 in these five seconds.
    precondition(b.units[target].blight > 0 && b.units[target].hp < 3000, "heals reached a blighted foe")

    // A Ballista bolt pierces every foe on its line.
    var line = fight()
    let a = line.layout.paths[0].at(300), z = line.layout.paths[0].at(340)
    let dx = z.x - a.x, dy = z.y - a.y, n = (dx * dx + dy * dy).squareRoot()
    let back = Point(a.x - dx / n * 200, a.y - dy / n * 200)
    line.forts.append(Fort(kind: .ballista, at: back))
    for d in [300.0, 320, 340] { _ = foe(&line, .golem, at: d, hp: 1000) }
    var struck = Set<Int>()
    for _ in 0..<20 {
      for e in line.advance(unlocked) { if case .damage(let hit) = e, hit.amount > 0 { struck.insert(hit.id) } }
      for i in line.units.indices { line.units[i].distance = [300.0, 320, 340][i] }
    }
    precondition(struck.count >= 2, "a bolt should pierce foes standing in its line, hit \(struck.count)")

    // Stacked Belfries knock foes back, but a recovering foe always reaches the gate in time.
    // Grand Peal with Heavy Clapper is the most pushback a Belfry can give, without stuns or slows.
    var bells = fight(0)
    let road = bells.layout.paths[0]
    for d in stride(from: 200.0, through: road.length - 80, by: 140) {
      let q = road.at(d)
      for dx in [-110.0, 110] {
        var f = Fort(kind: .belfry, at: Point(q.x + dx, q.y))
        f.ranks = [3, 1]
        bells.forts.append(f)
      }
    }
    _ = foe(&bells, .golem, at: 0, hp: 1e9)
    var ticks = 0
    var pushed = false
    var last = 0.0
    while !bells.units.isEmpty && ticks < 30 * 240 {
      _ = bells.advance(unlocked)
      ticks += 1
      if let u = bells.units.first {
        if u.distance < last { pushed = true }
        last = u.distance
      }
    }
    precondition(pushed, "Belfries should knock foes back")
    precondition(bells.units.isEmpty, "stacked Belfries held a golem for four minutes")

    // Knell bells among Deep Chill frosts once undid more ground than a slowed foe could walk.
    var mire = fight(0)
    for k in 0..<14 {
      let q = road.at(150 + (road.length - 250) * Double(k) / 14)
      var f = Fort(kind: k % 2 == 0 ? .belfry : .rime, at: Point(q.x + (k % 2 == 0 ? -60 : 60), q.y))
      f.ranks = k % 2 == 0 ? [1, 3] : [3, 1]
      f.timer = Double(k) * 0.37
      mire.forts.append(f)
    }
    _ = foe(&mire, .golem, at: 0, hp: 1e9)
    ticks = 0
    while !mire.units.isEmpty && ticks < 30 * 600 {
      _ = mire.advance(unlocked)
      ticks += 1
    }
    precondition(mire.units.isEmpty, "bells and frost held a golem for ten minutes")

    // Vespers raises the crit chance of towers nearby.
    var vespers = fight()
    vespers.forts.append(Fort(kind: .archer, at: Point(300, 300)))
    var v = Fort(kind: .belfry, at: Point(380, 300))
    v.ranks = [2, 0]
    vespers.forts.append(v)
    precondition(vespers.aura(0).crit == 10 && vespers.aura(1).crit == 10)
    vespers.forts[1].at = Point(900, 900)
    precondition(vespers.aura(0).crit == 0)

    // New fields decode from battles saved before these towers existed.
    let saved = try! JSONEncoder().encode(Unit(id: 1, kind: .goblin, maxHP: 10, hp: 10))
    var json = try! JSONSerialization.jsonObject(with: saved) as! [String: Any]
    for key in ["blightTime", "blightStacks", "snareTime", "snareSlow", "ringTime", "steadyTime", "heldAt"] {
      json.removeValue(forKey: key)
    }
    let old = try! JSONDecoder().decode(Unit.self, from: JSONSerialization.data(withJSONObject: json))
    precondition(old.blight == 0 && old.stacks == 0 && old.snareFactor == 1 && old.steady == 0)
    print("Recruits: all rules hold")
  }
}
