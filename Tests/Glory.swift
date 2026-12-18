import Foundation

/// Rules for the Bellsong, kill chains, Ascension, veterancy, boss wrath and stagger, and the Last Stand.
@main enum Glory {
  static func foe(_ b: inout Battle, _ kind: Foe, at distance: Double, hp: Double = 400, lane: Int = 0) -> Int {
    b.serial += 1
    var u = Unit(id: b.serial, kind: kind, maxHP: hp, hp: hp, lane: lane, distance: distance)
    u.tick = 9
    b.units.append(u)
    return b.units.count - 1
  }
  static func fight(_ id: Int = 3) -> Battle {
    var b = Battle(mission: Mission(id: id))
    b.phase = .fighting
    b.wave = 1
    b.gold = 5000
    b.pending = [.goblin]
    b.spawnIn = 1e9
    return b
  }
  /// Open ground close beside a lane, so a tower there reaches the road.
  static func spot(_ b: Battle, near distance: Double) -> Point {
    let lane = b.layout.paths[0].at(distance)
    for r in stride(from: 70.0, through: 200, by: 10) {
      for k in 0..<24 {
        let a = Double(k) * .pi / 12
        let p = Point(lane.x + cos(a) * r, lane.y + sin(a) * r)
        if b.canPlace(.archer, at: p) { return p }
      }
    }
    fatalError("No open ground near the lane")
  }
  static func events(_ b: inout Battle, _ p: Profile, steps: Int) -> [Effect] {
    var all = [Effect]()
    for _ in 0..<steps { all += b.advance(p) }
    return all
  }

  static func main() throws {
    var p = Profile()
    p.clears = Set(0..<9)

    // Ascension needs a full Bellsong and a fight.
    var b = fight()
    _ = foe(&b, .goblin, at: 300)
    precondition(b.ascend(p).isEmpty && b.eclipse == nil)
    b.song = Battle.songMax
    var still = b
    still.phase = .ready
    precondition(still.ascend(p).isEmpty)

    // The Great Bell falls on the thickest pack, stuns the field and starts the Eclipse.
    for d in [310.0, 320, 330, 900] { _ = foe(&b, .goblin, at: d, hp: 1000) }
    let ram = foe(&b, .ram, at: 700, hp: 1000)
    let rung = b.ascend(p)
    precondition(rung.contains { if case .ascend = $0 { return true }; return false })
    precondition(b.ascendant && b.bellsong == 0 && b.ascensions == 1)
    precondition(b.units[1].hp < 1000 && b.units[1].stun >= 2, "Bell struck the pack")
    precondition(b.units[4].hp == 1000 && b.units[4].stun >= 1, "The far goblin was spared the bell but silenced")
    precondition(b.units[ram].stun == 0, "Rams shrug off the silence")
    // The Bellsong can't refill while the Eclipse burns, and a second Ascension is refused.
    b.song = Battle.songMax
    precondition(b.ascend(p).isEmpty)
    b.song = 0
    b.units[0].hp = 0
    _ = b.advance(p)
    precondition(b.bellsong == 0, "No song under the Eclipse")

    // Under the Eclipse every hit is critical and towers fire twice as fast.
    var calm = fight(), lit = fight()
    let tower = spot(calm, near: 380)
    for k in 0..<4 {
      _ = foe(&calm, .golem, at: 360 + Double(k) * 10, hp: 1e6)
      _ = foe(&lit, .golem, at: 360 + Double(k) * 10, hp: 1e6)
    }
    precondition(calm.build(.archer, at: tower, profile: p) && lit.build(.archer, at: tower, profile: p))
    lit.eclipse = 100
    var calmShots = 0, litShots = 0, litCrits = 0, litHits = 0
    for e in events(&calm, p, steps: 150) { if case .shot = e { calmShots += 1 } }
    for e in events(&lit, p, steps: 150) {
      if case .shot = e { litShots += 1 }
      if case .damage(let hit) = e, hit.delivery == .arrow, hit.result != .miss {
        litHits += 1
        if hit.result.critical { litCrits += 1 }
      }
    }
    precondition(litShots >= calmShots * 2 - 1, "Eclipse doubles the rate of fire: \(calmShots) → \(litShots)")
    precondition(litHits > 0 && litCrits == litHits, "Every hit under the Eclipse is critical")

    // The closing peal ends the Eclipse and strikes every foe.
    var peal = fight()
    let target = foe(&peal, .goblin, at: 200, hp: 1000)
    peal.eclipse = Battle.step * 1.5
    let ending = events(&peal, p, steps: 2)
    precondition(!peal.ascendant && ending.contains { if case .finale = $0 { return true }; return false })
    precondition(peal.units[target].hp < 1000)

    // Kills close together build a chain. The tenth rings out and the Bellsong fills.
    var chain = fight()
    for k in 0..<10 { _ = foe(&chain, .goblin, at: 100 + Double(k), hp: 1) }
    for k in 0..<10 { chain.units[k].hp = 0 }
    let rung10 = chain.advance(p)
    precondition(chain.chain == 10 && chain.bestChain == 10)
    precondition(rung10.contains { if case .streak(10, _) = $0 { return true }; return false })
    precondition(chain.bellsong > 10, "Ten kills and a Rampage sing: \(chain.bellsong)")
    // A chain lapses after a quiet spell.
    _ = foe(&chain, .goblin, at: 50, hp: 1e6)
    _ = events(&chain, p, steps: 60)
    precondition(chain.chain == 0 && chain.bestChain == 10)

    // A full Bellsong is announced once.
    var song = fight()
    song.song = Battle.songMax - 0.5
    _ = foe(&song, .goblin, at: 50, hp: 0)
    _ = foe(&song, .goblin, at: 900, hp: 1e6)
    let full = song.advance(p)
    precondition(song.songReady && full.contains { if case .songFull = $0 { return true }; return false })
    precondition(!song.advance(p).contains { if case .songFull = $0 { return true }; return false })

    // Towers earn kills and stars. Veterans aim truer.
    var vet = fight()
    precondition(vet.build(.archer, at: spot(vet, near: 380), profile: p))
    precondition(vet.forts[0].tag == 1 && vet.forts[0].kills == 0 && vet.forts[0].stars == 0)
    var promoted = [Int]()
    for wave in 0..<25 {
      _ = foe(&vet, .goblin, at: 380, hp: 5)
      for e in events(&vet, p, steps: 30) { if case .promote(_, let stars) = e { promoted.append(stars) } }
      if vet.forts[0].kills >= Fort.promotions[0] { break }
      precondition(wave < 24, "The Archer never earned its first star")
    }
    precondition(vet.forts[0].stars == 1 && promoted == [1] && vet.forts[0].title == "Veteran")
    precondition(vet.forts[0].veteranCrit > 0 && vet.forts[0].nextPromotion == Fort.promotions[1] - vet.forts[0].kills)
    var legend = Fort(kind: .archer, at: Point(0, 0))
    legend.slain = Fort.promotions[2]
    precondition(legend.stars == 3 && legend.title == "Legend" && legend.nextPromotion == nil)
    // A second tower keeps its own count, even after the first is sold.
    precondition(vet.build(.archer, at: spot(vet, near: 700), profile: p))
    precondition(vet.forts[1].tag == 2)
    vet.sell(0, p)
    precondition(vet.forts[0].tag == 2 && vet.forts[0].kills == 0)

    // Bosses rage at two thirds and one third of their health: a bulwark, a surge and escorts.
    var rage = fight(4)
    let boss = foe(&rage, .boss, at: 400, hp: 3000)
    _ = rage.advance(p)
    precondition(rage.units[boss].wrath == 0 && rage.units.count == 1)
    rage.units[boss].hp = 1900
    let first = rage.advance(p)
    precondition(first.contains { if case .wrath(_, 1) = $0 { return true }; return false })
    precondition(rage.units[boss].wrath == 1 && rage.units[boss].shield > 0 && rage.units[boss].surge > 0)
    precondition(rage.units.count == 3, "Two escorts answer the first roar")
    precondition(rage.units[1...].allSatisfy { $0.distance < rage.units[boss].distance && $0.guarding == rage.units[boss].id })
    // The guard marches in step behind its boss, then runs free once it falls.
    _ = events(&rage, p, steps: 150)
    precondition(rage.units[1...].allSatisfy { $0.distance <= rage.units[boss].distance - 18 + 1e-9 })
    _ = rage.advance(p)
    precondition(rage.units.count == 3, "Each threshold roars once")
    rage.units[boss].hp = 900
    _ = rage.advance(p)
    precondition(rage.units[boss].wrath == 2 && rage.units.count == 6)
    precondition(rage.units.contains { $0.kind == .warden }, "A Warden guards the boss past the first road")
    // Heroic bosses call a larger guard.
    var heroic = Battle(mission: Mission(id: 4, heroic: true))
    heroic.phase = .fighting
    heroic.wave = 1
    heroic.pending = [.goblin]
    heroic.spawnIn = 1e9
    _ = foe(&heroic, .boss, at: 400, hp: 3000)
    heroic.units[0].hp = 1900
    _ = heroic.advance(p)
    precondition(heroic.units.count == 4)

    // Stagger breaks a boss: it stands reeling for three seconds and takes half again as much.
    var stagger = fight(4)
    let lord = foe(&stagger, .boss, at: 400, hp: 1e6)
    stagger.units[lord].stagger = 100.5
    let broke = stagger.advance(p)
    precondition(broke.contains { if case .stagger = $0 { return true }; return false })
    precondition(stagger.units[lord].reeling > 2.9 && stagger.units[lord].stagger == 0)
    let held = stagger.units[lord].distance
    _ = events(&stagger, p, steps: 30)
    precondition(stagger.units[lord].distance == held, "A broken boss reels in place")
    var whole = fight(4), reeling = fight(4)
    let tw = foe(&whole, .boss, at: 300, hp: 1e6), tr = foe(&reeling, .boss, at: 300, hp: 1e6)
    reeling.units[tr].reeling = 5
    let mark = spot(whole, near: 300)
    precondition(whole.build(.kiln, at: mark, profile: p) && reeling.build(.kiln, at: mark, profile: p))
    _ = events(&whole, p, steps: 40)
    _ = events(&reeling, p, steps: 40)
    let (a, r) = (1e6 - whole.units[tw].hp, 1e6 - reeling.units[tr].hp)
    precondition(a > 0 && abs(r / a - 1.5) < 0.01, "Broken bosses take 50% more: \(a) → \(r)")

    // The first time the gate falls low, the bells answer once.
    var stand = fight()
    stand.lives = 5
    _ = foe(&stand, .goblin, at: stand.layout.paths[0].length, hp: 50)
    _ = foe(&stand, .goblin, at: 10, hp: 1e6)
    let answered = stand.advance(p)
    precondition(stand.lives == 4 && stand.songReady && stand.stood == true)
    precondition(answered.contains { if case .lastStand = $0 { return true }; return false })
    stand.song = 0
    stand.lives = 3
    _ = stand.advance(p)
    precondition(stand.bellsong == 0, "The Last Stand answers once a watch")

    // A watch saved mid-Eclipse replays exactly, and older saves decode without the new fields.
    var save = fight()
    precondition(save.build(.storm, at: spot(save, near: 400), profile: p))
    for k in 0..<6 { _ = foe(&save, .golem, at: 380 + Double(k) * 15, hp: 5000) }
    save.song = Battle.songMax
    _ = save.ascend(p)
    _ = events(&save, p, steps: 20)
    var restored = try JSONDecoder().decode(Battle.self, from: JSONEncoder().encode(save))
    for _ in 0..<200 {
      _ = save.advance(p)
      _ = restored.advance(p)
    }
    let exact = JSONEncoder()
    exact.outputFormatting = .sortedKeys
    let (left, right) = (try exact.encode(save), try exact.encode(restored))
    precondition(left == right)
    var old = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Battle())) as! [String: Any]
    for key in ["song", "chainCount", "chainClock", "bestChain", "eclipse", "ascensions", "stood", "forged"] {
      old.removeValue(forKey: key)
    }
    let decoded = try JSONDecoder().decode(Battle.self, from: JSONSerialization.data(withJSONObject: old))
    precondition(decoded.bellsong == 0 && !decoded.ascendant && decoded.chain == 0)
    let fort = try JSONDecoder().decode(Fort.self, from: JSONEncoder().encode(Fort(kind: .archer, at: Point(0, 0))))
    precondition(fort.tag == nil && fort.kills == 0)
    print("Glory: Bellsong, chains, Ascension, veterancy, wrath, stagger and the Last Stand hold")
  }
}
