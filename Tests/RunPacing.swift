import Foundation

/// A player saves for one path after placing a three-tower core. Buy during combat as soon as possible.
/// Counts simulation time only. Sockets are excluded; the Warden wears the starter kit on the first road
/// and the rare kit a player has found by the Night watch.
@main enum RunPacing {
  static func main() throws {
    setvbuf(stdout, nil, _IONBF, 0)  // unbuffered: the Windows CRT rejects a zero-size line buffer
    try checkDeliveries()
    for path in 0...1 { play(.archer, path, night: false) }
    for kind in Tower.allCases {
      for path in 0...1 { play(kind, path, night: true) }
      // Every reachable branch combination must have its own sprite.
      var builds = Set<[Int]>()
      func visit(_ fort: Fort) {
        guard builds.insert(fort.ranks).inserted else { return }
        for path in 0...1 where fort.next(path) != nil {
          var next = fort
          next.ranks[path] += 1
          visit(next)
        }
      }
      visit(Fort(kind: kind, at: Point(0, 0)))
      precondition(builds.count == Fort.rankPairs.count && builds == Set(Fort.rankPairs))
    }
  }

  /// Replay Thornvale at two stages. Night watch has all families unlocked.
  static func play(_ kind: Tower, _ path: Int, night: Bool) {
    var p = Profile()
    if night {
      // Newer towers need their own Night watch cleared before they can be built.
      p.clears = Set(0...max(2, kind.unlock ?? 0))
      p.renown = 60
      var worn = [
        Item(slot: .weapon, rarity: .rare, ilvl: p.reached, stats: [.focus, .might], arm: .bell),
        Item(slot: .charm, rarity: .rare, ilvl: p.reached, stats: [.haste, .precision], perk: .compass),
      ]
      for (slot, stats) in [(Slot.helm, [Stat.reach, .precision]), (.gloves, [.haste, .might])] where p.unlocked(slot) {
        worn.append(Item(slot: slot, rarity: .rare, ilvl: p.reached, stats: stats))
      }
      p.gear = Gear(worn: worn, serial: worn.count)
    }
    var b = Battle(mission: Mission(id: night ? 3 : 0))
    b.gold += p.startGold
    let deck: [(Tower, Point)] = [
      (kind, Point(376, 544)), (night ? .archer : .kiln, Point(520, 1000)),
      (night ? .kiln : .archer, Point(616, 1000)), (.storm, Point(304, 592)),
      (.archer, Point(496, 904)), (.rime, Point(420, 760)),
    ].filter { p.has($0.0) }
    for (tower, at) in deck.prefix(2) { precondition(b.build(tower, at: at, profile: p)) }
    var seconds = 0.0
    var first: Double?
    var wave = 0
    var times = [Int]()
    var income = [Int]()
    while !b.finished {
      let start = seconds
      let purse = b.gold + b.forts.map(\.spent).reduce(0, +)
      b.start()
      while b.phase == .fighting {
        if b.forts.count < 3 {
          let (tower, at) = deck[b.forts.count]
          _ = b.build(tower, at: at, profile: p)
        } else if first == nil {
          if b.upgrade(0, path) && b.forts[0].has(path, 3) {
            first = seconds
            wave = b.wave
          }
        } else if !b.forts[1].has(0, 2) {
          // Save for the second tower's rank 2 first: Hawkeye spots the Shades of wave 5.
          _ = b.upgrade(1, 0)
        } else if !b.forts.indices.dropFirst().contains(where: { b.upgrade($0, 0) }),
          b.forts.count < deck.count
        {
          // Then keep investing: the first path on each support tower, then the next tower.
          let (tower, at) = deck[b.forts.count]
          _ = b.build(tower, at: at, profile: p)
        }
        _ = b.advance(p)
        if b.units.count >= 6 || b.units.contains(where: { $0.kind == .boss }) { _ = b.cast(p) }
        seconds += Battle.step
        precondition(seconds < 600)
      }
      times.append(Int((seconds - start).rounded()))
      income.append(b.gold + b.forts.map(\.spent).reduce(0, +) - purse)
    }
    guard let first else { preconditionFailure("Never reached rank 3") }
    // The Belfry supports and can't hold a boss alone, so its rush checks pacing only.
    let carries = kind != .belfry
    // Two clocks: rank 3 by the first 60% of waves, then at least half the combat still to come.
    let share = (seconds - first) / seconds
    precondition(
      (b.phase == .won || !carries) && Double(wave) <= Double(b.mission.waves) * 0.6 && share >= 0.5,
      "\(kind) \(path) \(b.phase) wave \(wave) at \(Int(first)) of \(Int(seconds)) lives \(b.lives)")
    if !night { precondition(times.count == b.mission.waves && times.reduce(0, +) >= 240, "\(times)") }
    print(
      b.mission.name, kind.pathNames[path], "duration", times, "income", income, "rank 3 wave",
      wave,
      "at", Int(first), "seconds at rank 3", Int(seconds - first), "of", Int(seconds), "lives", b.lives)
  }

  static func checkDeliveries() throws {
    var p = Profile()
    p.auto = true
    var boosted = Battle()
    boosted.wave = 1
    var beacon = Fort(kind: .sun, at: Point(0, 0))
    beacon.ranks = [0, 3]
    boosted.forts = [beacon]
    precondition(boosted.clearGold(p) == 120)
    // Fortune on gear adds to the payment between waves.
    p.armory.worn.append(Item(slot: .helm, rarity: .rare, ilvl: 20, stats: [.fortune]))
    precondition(boosted.clearGold(p) == 124)
    p.armory.worn.removeLast()
    for id in 0..<12 {
      let m = Mission(id: id)
      for wave in 1...m.waves {
        var b = Battle()
        b.mission = m
        b.forts = [Fort(kind: .archer, at: Point(376, 544))]
        b.wave = wave - 1
        b.start()
        let count = b.pending.count
        let purse = b.gold
        var payouts = 0
        while !b.pending.isEmpty {
          // Remove each arrival to isolate income from kills and leaks.
          for event in b.advance(p) {
            if case .supplies(let amount) = event {
              payouts += 1
              precondition(amount == (wave <= 2 ? 40 : 25))
              precondition(count - b.pending.count == m.waveSize(wave) / 2)
              if m.isBoss(wave) { precondition(b.pending.first == .boss) }
              precondition(b.betweenPacks && b.spawnIn > 3.9)
              let save = try JSONEncoder().encode(b)
              b = try JSONDecoder().decode(Battle.self, from: save)
              precondition(b.betweenPacks && b.gold == purse + amount && b.spawnIn > 3.9)
            }
          }
          b.units.removeAll()
        }
        precondition(payouts == 1 && b.gold == purse + b.supplies)
        _ = b.advance(p)
        if wave == m.waves {
          precondition(b.phase == .won && b.gold == purse + b.supplies)
        } else {
          precondition(b.phase == .ready && b.gold == purse + b.supplies + (wave <= 2 ? 75 : 55))
          for _ in 0..<Int(6.9 / Battle.step) { _ = b.advance(p) }
          precondition(b.phase == .ready)
          for _ in 0..<Int(0.2 / Battle.step) { _ = b.advance(p) }
          precondition(b.phase == .fighting && b.wave == wave + 1)
        }
      }
    }
  }
}
