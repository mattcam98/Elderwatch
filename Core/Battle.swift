import Foundation

struct Unit: Codable {
  let id: Int
  let kind: Foe
  let maxHP: Double
  var hp: Double
  var lane = 0
  var distance = 0.0, chill = 0.0, stun = 0.0
  /// Speed multiplier while chilled.
  var slow = 0.5
  var burn = 0.0, burnDPS = 0.0
  /// Shocked and brittle foes take extra damage while the timer runs.
  var shock = 0.0, brittle = 0.0
}

/// Burning ground left by Cinderfield.
struct Hazard: Codable {
  var at: Point
  var radius, time, dps: Double
}

enum Strike { case arrows, meteor, freeze, flare, skybolt }

enum Effect {
  case shot(Int, Point, Point, Tower, Bool)  // fort, from, to, kind, heavy
  case chain(Int, [Point])
  case pulse(Int, Point, Double)
  case blast(Point, Double)
  case strike(Point, Double, Strike)
  case shatter(Point)
  case fall(Point, Foe)
  case breach(Point)
  case cast
}

enum Phase: Codable { case ready, fighting, won, lost }

struct Battle: Codable {
  var mission = Mission()
  var phase = Phase.ready
  var gold = 140, lives = 12, wave = 0, kills = 0
  var forts = [Fort]()
  var units = [Unit]()
  var pending = [Foe]()
  var hazards = [Hazard]()
  var spawnIn = 0.0, cooldown = 0.0, rest = 4.0
  var serial = 0
  var layout: Layout { mission.land.layout }
  var finished: Bool { phase == .won || phase == .lost }
  var next: Int { min(mission.waves, wave + (phase == .ready ? 1 : 0)) }
  var incoming: Foe { mission.isBoss(next) ? .boss : mission.lineup(next)[0] }
  var preview: String {
    incoming == .boss
      ? (next == mission.waves ? mission.lord : mission.land.boss) + " • " + mission.land.power
      : incoming.hint
  }
  var gloom: Bool { mission.delve && mission.land == .vale }

  func position(_ u: Unit) -> Point { layout.paths[min(u.lane, layout.paths.count - 1)].at(u.distance) }
  func remaining(_ u: Unit) -> Double {
    layout.paths[min(u.lane, layout.paths.count - 1)].length - u.distance
  }

  // MARK: Placement and upgrades

  /// Range for a tower of this kind standing here, before support auras.
  func reach(_ kind: Tower, at p: Point, ranks: [Int] = [0, 0], _ profile: Profile) -> Double {
    var r = kind.range
    if kind == .archer && ranks[0] >= 2 { r *= 1.3 }
    if kind == .rime && ranks[1] >= 1 { r *= 1.3 }
    if profile.wears(.compass) { r *= 1.12 }
    if gloom { r *= 0.85 }
    if layout.ground(p) == .rise { r *= 1.15 }
    return r
  }
  func reach(_ i: Int, _ profile: Profile) -> Double {
    let f = forts[i]
    return reach(f.kind, at: f.at, ranks: f.ranks, profile) * (aura(i).sight ? 1.1 : 1)
  }

  /// Support from nearby Dawn Beacons and Stormcallers.
  func aura(_ i: Int) -> (haste: Double, sight: Bool) {
    var inspire = false
    var caller = false
    var sight = false
    let here = forts[i].at
    for f in forts {
      let d = f.at.distance(here)
      if f.kind == .sun && d <= 200 {
        if f.has(1, 1) { inspire = true }
        if f.has(1, 2) { sight = true }
      }
      if f.kind == .storm && f.has(1, 3) && d <= 220 { caller = true }
    }
    return ((inspire ? 1.15 : 1) * (caller ? 1.2 : 1), sight)
  }

  func canPlace(_ kind: Tower, at p: Point) -> Bool {
    switch layout.ground(p) {
    case .blocked: return false
    case .water: if kind != .rime { return false }
    default: break
    }
    return !forts.contains { $0.at.distance(p) < Layout.footprint * 2 }
  }

  @discardableResult
  mutating func build(_ kind: Tower, at p: Point, profile: Profile) -> Bool {
    guard !finished, gold >= kind.cost, profile.has(kind), canPlace(kind, at: p) else {
      return false
    }
    forts.append(Fort(kind: kind, at: p))
    gold -= kind.cost
    return true
  }
  mutating func sell(_ i: Int, _ p: Profile) {
    guard !finished, forts.indices.contains(i) else { return }
    gold += refund(forts.remove(at: i), p)
  }
  func refund(_ f: Fort, _ p: Profile) -> Int {
    wave == 0 || p.wears(.ossuary) ? f.spent : f.spent * 3 / 4
  }
  @discardableResult
  mutating func upgrade(_ i: Int, _ path: Int) -> Bool {
    guard !finished, forts.indices.contains(i), let u = forts[i].next(path), gold >= u.cost else {
      return false
    }
    gold -= u.cost
    forts[i].ranks[path] += 1
    forts[i].spent += u.cost
    return true
  }
  mutating func start() {
    guard phase == .ready, !forts.isEmpty else { return }
    phase = .fighting
    wave += 1
    pending = mission.lineup(wave)
    spawnIn = 0
  }

  // MARK: Status effects

  private mutating func chill(_ i: Int, _ time: Double, _ power: Double = 0.5, full: Bool = false) {
    let boss = units[i].kind == .boss
    if boss && mission.land == .vault { return }
    let factor = boss && !full ? max(power, 0.8) : power
    units[i].slow = units[i].chill > 0 ? min(units[i].slow, factor) : factor
    units[i].chill = max(units[i].chill, time)
  }
  private mutating func stun(_ i: Int, _ time: Double) {
    guard units[i].kind != .boss else { return }
    units[i].stun = max(units[i].stun, time)
  }

  /// Applies resistances and vulnerabilities. Kinds: archer = arrows, sun = holy.
  private mutating func hurt(
    _ i: Int, _ amount: Double, _ source: Tower?, _ p: Profile, pierce: Bool = false
  ) {
    let foe = units[i].kind
    var d = amount
    if source == .archer && !pierce && !p.wears(.brand) { d *= foe.armour }
    if foe == .shade && source != .archer && source != .sun { d *= 0.65 }
    if foe == .boss && mission.land == .vale && units[i].hp > units[i].maxHP / 2 && source != .sun {
      d *= 0.85
    }
    if units[i].chill > 0 {
      if units[i].brittle > 0 { d *= 1.2 }
      if p.hero == .mage && p.path(1, is: 0) { d *= 1.15 }
      if source == .archer && p.wears(.prism) { d *= 1.6 }
    }
    if units[i].shock > 0 { d *= 1.15 }
    units[i].hp -= d
  }

  // MARK: Hero skills

  mutating func cast(_ p: Profile) -> [Effect] {
    guard phase == .fighting, cooldown <= 0, !units.isEmpty else { return [] }
    var wait = (p.wears(.echo) ? 15.0 : 20) - (p.rank >= 2 && p.training == 0 ? 2 : 0)
    if p.hero == .ranger && p.path(1, is: 0) { wait -= 5 }
    if p.hero == .mage && p.path(2, is: 1) { wait -= 4 }
    if mission.delve && mission.land == .vault { wait *= 1.5 }
    cooldown = wait
    let first = p.choice == 0
    if p.hero == .knight && first { lives = min(12, lives + 2) }
    if p.wears(.shard) { gold += 15 }
    let targets = units.indices.sorted { remaining(units[$0]) < remaining(units[$1]) }
    var struck = Set<Int>()
    for (rank, i) in targets.enumerated() {
      let boss = units[i].kind == .boss
      switch p.hero {
      case .knight:
        units[i].hp -= (first ? 30 : 60) + (boss && p.path(2, is: 0) ? 150 : 0)
        stun(i, p.path(1, is: 0) ? 3.5 : 2)
        if p.path(2, is: 1) { chill(i, 4) }
        if p.path(1, is: 1) { gold += 1 }
      case .ranger:
        guard !first || rank < 4 else { continue }
        units[i].hp -= !first ? 65 : boss ? 200 : 100
        struck.insert(units[i].id)
        if p.path(2, is: 0) { stun(i, 1.5) }
        if p.path(2, is: 1) { chill(i, 4) }
      case .mage:
        if units[i].chill > 0 || !first { units[i].hp -= 90 }
        if first { stun(i, 3) }
        chill(i, 6)
        if p.path(1, is: 1) { units[i].distance = max(0, units[i].distance - 90) }
      }
    }
    if p.hero == .ranger && p.path(1, is: 1) {
      gold += 3 * units.filter { $0.hp <= 0 && struck.contains($0.id) }.count
    }
    var events = [Effect.cast]
    reap(&events, p)
    return events
  }

  private mutating func reap(_ events: inout [Effect], _ p: Profile) {
    var born = [Unit]()
    let tithes = forts.indices.filter { forts[$0].kind == .sun && forts[$0].has(1, 3) }
    for u in units where u.hp <= 0 {
      let at = position(u)
      events.append(.fall(at, u.kind))
      kills += 1
      gold += mission.tier == 2 ? max(1, u.kind.bounty - 1) : u.kind.bounty
      if tithes.contains(where: { forts[$0].at.distance(at) <= reach($0, p) }) { gold += 1 }
      if u.kind == .golem {
        // Golems break into two golemlings, so area damage and pierce both matter.
        for offset in [-14.0, 14.0] {
          serial += 1
          let hp = Foe.golemling.hp * u.maxHP / Foe.golem.hp
          born.append(
            Unit(id: serial, kind: .golemling, maxHP: hp, hp: hp, lane: u.lane,
              distance: max(0, u.distance + offset), chill: u.chill, stun: 0.3, slow: u.slow))
        }
      }
    }
    units.removeAll { $0.hp <= 0 }
    units += born
  }

  // MARK: Simulation

  /// Picks a target for a tower using its aim, among foes it can see within reach.
  private func target(_ f: Fort, _ pool: [Int], _ positions: [Point]) -> Int? {
    switch f.aim {
    case .first: return pool.min { remaining(units[$0]) < remaining(units[$1]) }
    case .last: return pool.max { remaining(units[$0]) < remaining(units[$1]) }
    case .strong: return pool.max { units[$0].hp < units[$1].hp }
    case .close: return pool.min { positions[$0].distance(f.at) < positions[$1].distance(f.at) }
    }
  }

  // Fixed steps keep targeting and rewards independent of display refresh rate.
  static let step = 1.0 / 30
  mutating func advance(_ profile: Profile) -> [Effect] {
    let dt = Self.step
    if phase == .ready, profile.auto, wave > 0, !forts.isEmpty {
      rest -= dt
      if rest <= 0 { start() }
    }
    guard phase == .fighting else { return [] }
    var events = [Effect]()
    cooldown = max(0, cooldown - dt)
    spawnIn -= dt
    if spawnIn <= 0, !pending.isEmpty {
      let kind = pending.removeFirst()
      serial += 1
      let hp = kind.hp * mission.hpScale * (1 + Double(wave - 1) * 0.10)
      // Packs of three alternate between lanes.
      let lane = ((serial - 1) / 3) % layout.paths.count
      units.append(Unit(id: serial, kind: kind, maxHP: hp, hp: hp, lane: lane))
      spawnIn += max(0.55, 1.08 - Double(wave) * 0.066)
    }
    let heraldAt = mission.land == .abbey ? units.first { $0.kind == .boss }.map(position) : nil
    let cinders = mission.delve && mission.land == .abbey
    for i in units.indices {
      if cinders && units[i].chill <= 0 && units[i].kind != .boss {
        units[i].hp = min(units[i].maxHP, units[i].hp + units[i].maxHP * 0.02 * dt)
      }
      if units[i].burn > 0 {
        units[i].hp -= units[i].burnDPS * dt
        units[i].burn -= dt
      }
      let inspired =
        heraldAt.map { position(units[i]).distance($0) < 360 && units[i].kind != .boss } ?? false
      let speed = units[i].kind.speed * (mission.tier == 1 ? 1.2 : 1)
      let slow = units[i].chill > 0 ? units[i].slow : 1
      if units[i].stun <= 0 { units[i].distance += dt * speed * slow * (inspired ? 1.24 : 1) }
      units[i].chill = max(0, units[i].chill - dt)
      units[i].stun = max(0, units[i].stun - dt)
      units[i].shock = max(0, units[i].shock - dt)
      units[i].brittle = max(0, units[i].brittle - dt)
    }
    for u in units where remaining(u) <= 0 {
      lives = max(0, lives - u.kind.leak)
      events.append(.breach(position(u)))
    }
    let lanes = layout.paths
    units.removeAll { $0.distance >= lanes[min($0.lane, lanes.count - 1)].length }
    if lives == 0 {
      phase = .lost
      return events
    }
    var positions = units.map(position)
    for h in hazards.indices {
      hazards[h].time -= dt
      for i in units.indices where positions[i].distance(hazards[h].at) <= hazards[h].radius {
        units[i].hp -= hazards[h].dps * dt
      }
    }
    hazards.removeAll { $0.time <= 0 }

    let frostbite = profile.hero == .mage && profile.path(2, is: 0)
    for f in forts.indices {
      forts[f].timer -= dt
      forts[f].ability -= dt
      let fort = forts[f]
      let support = aura(f)
      let radius = reach(f, profile)
      let near = units.indices.filter {
        units[$0].hp > 0 && positions[$0].distance(fort.at) <= radius
      }
      let sees = fort.kind == .sun || (fort.kind == .archer && fort.has(0, 2)) || support.sight
      let visible = near.filter { sees || !units[$0].kind.veiled }
      if near.isEmpty { continue }
      // Signature abilities fire on their own cooldowns.
      if fort.has(0, 3) || fort.has(1, 3) { ability(f, near, visible, positions, radius, profile, &events) }
      guard fort.timer <= 0 else { continue }
      let delay = fort.kind.delay / support.haste
      switch fort.kind {
      case .archer:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay * (fort.has(1, 2) ? 0.65 : 1)
        forts[f].shots += 1
        let crit = fort.has(0, 3) && forts[f].shots % 4 == 0
        var hits = [primary]
        if fort.has(1, 1), let second = target(fort, visible.filter { $0 != primary }, positions) {
          hits.append(second)
        }
        for i in hits {
          events.append(.shot(f, fort.at, positions[i], .archer, crit))
          let base = fort.kind.damage + (fort.has(0, 1) ? 4 : 0)
          hurt(i, base * (crit ? 6 : 1), .archer, profile, pierce: fort.has(0, 1))
          if profile.wears(.brand) {
            units[i].burn = max(units[i].burn, 2)
            units[i].burnDPS = max(units[i].burnDPS, 6)
          }
        }
      case .kiln:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay
        var blast = 120.0 * (fort.has(0, 2) ? 1.4 : 1) * (profile.wears(.resin) ? 1.5 : 1)
        blast = min(blast, 240)
        let at = positions[primary]
        events.append(.shot(f, fort.at, at, .kiln, false))
        events.append(.blast(at, blast))
        for i in units.indices where positions[i].distance(at) <= blast {
          let tough = [.golem, .golemling, .boss].contains(units[i].kind)
          hurt(i, fort.kind.damage * (tough && fort.has(1, 1) ? 1.6 : 1), .kiln, profile)
          if fort.has(0, 1) {
            units[i].burn = 3
            units[i].burnDPS = max(units[i].burnDPS, 8)
          }
          if fort.has(1, 2) { stun(i, 0.5) }
          if profile.wears(.lantern) { chill(i, 1.5) }
        }
        if fort.has(0, 3) {
          hazards.append(Hazard(at: at, radius: blast * 0.8, time: 3, dps: 24))
        }
      case .rime:
        forts[f].timer = delay
        events.append(.pulse(f, fort.at, radius))
        let time = 2.4 * (fort.has(1, 2) ? 2 : 1) * (frostbite ? 2 : 1)
        for i in near {
          hurt(i, fort.kind.damage, .rime, profile)
          chill(i, time, fort.has(0, 1) ? 0.35 : 0.5, full: fort.has(1, 2))
          if fort.has(0, 2) { units[i].brittle = time }
          if fort.has(0, 3), units[i].kind != .boss, units[i].chill > 0,
            units[i].hp > 0, units[i].hp < units[i].maxHP * 0.15
          {
            units[i].hp = 0
            events.append(.shatter(positions[i]))
            for j in units.indices where j != i && positions[j].distance(positions[i]) <= 90 {
              hurt(j, 40, .rime, profile)
            }
          }
        }
      case .storm:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay
        forts[f].shots += 1
        let sky = fort.has(0, 3) && forts[f].shots % 3 == 0
        let jumps = 2 + (fort.has(0, 1) ? 2 : 0) + (profile.wears(.feather) ? 2 : 0)
        var struck = [primary]
        var last = primary
        for _ in 0..<jumps {
          // Lightning hops to the nearest unstruck foe, veiled or not.
          let pool = units.indices.filter {
            !struck.contains($0) && units[$0].hp > 0
              && (fort.has(0, 2)
                ? positions[$0].distance(positions[last]) <= 220
                : positions[$0].distance(fort.at) <= radius
                  && positions[$0].distance(positions[last]) <= 260)
          }
          guard
            let hop = pool.min(by: {
              positions[$0].distance(positions[last]) < positions[$1].distance(positions[last])
            })
          else { break }
          struck.append(hop)
          last = hop
        }
        events.append(.chain(f, [fort.at] + struck.map { positions[$0] }))
        if sky { events.append(.strike(positions[primary], 60, .skybolt)) }
        for i in struck {
          hurt(i, fort.kind.damage * (fort.has(1, 1) ? 1.4 : 1) * (sky ? 2 : 1), .storm, profile)
          if fort.has(1, 2) { units[i].shock = 3 }
          if sky { stun(i, 0.5) }
          if profile.wears(.censer) { stun(i, 0.4) }
        }
      case .sun:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay
        var hits = [primary]
        if profile.wears(.fork),
          let other = visible.filter({ $0 != primary }).max(by: { units[$0].hp < units[$1].hp })
        {
          hits.append(other)
        }
        for i in hits {
          let at = positions[i]
          events.append(.shot(f, fort.at, at, .sun, fort.has(0, 2)))
          let boss = units[i].kind == .boss
          let bonus = (boss && fort.has(0, 1) ? 1.6 : 1) * (boss && profile.wears(.crown) ? 2 : 1)
          hurt(i, fort.kind.damage * bonus, .sun, profile)
          if fort.has(0, 2) {
            events.append(.blast(at, 120))
            for j in units.indices where j != i && positions[j].distance(at) <= 120 {
              hurt(j, fort.kind.damage * 0.5, .sun, profile)
            }
          }
        }
      }
    }
    positions = units.map(position)
    reap(&events, profile)
    if pending.isEmpty && units.isEmpty {
      phase = wave == mission.waves ? .won : .ready
      rest = 4
      hazards.removeAll()
      gold += profile.rank >= 2 && profile.training == 1 ? 58 : 50
      gold += 30 * forts.filter { $0.kind == .sun && $0.has(1, 3) }.count
      cooldown = max(0, cooldown - 6)
    }
    return events
  }

  private mutating func ability(
    _ f: Int, _ near: [Int], _ visible: [Int], _ positions: [Point], _ radius: Double,
    _ p: Profile, _ events: inout [Effect]
  ) {
    let fort = forts[f]
    guard fort.ability <= 0 else { return }
    switch (fort.kind, fort.has(0, 3)) {
    case (.archer, false):
      // Arrowstorm: the point with the most foes around it.
      guard
        let centre = near.max(by: { a, b in
          near.filter { positions[$0].distance(positions[a]) <= 130 }.count
            < near.filter { positions[$0].distance(positions[b]) <= 130 }.count
        })
      else { return }
      let at = positions[centre]
      forts[f].ability = 7
      events.append(.strike(at, 130, .arrows))
      for i in units.indices where positions[i].distance(at) <= 130 { hurt(i, 45, .archer, p) }
    case (.kiln, false):
      guard let strongest = visible.max(by: { units[$0].hp < units[$1].hp }) else { return }
      let at = positions[strongest]
      forts[f].ability = 10
      events.append(.strike(at, 120, .meteor))
      hurt(strongest, 320, .kiln, p)
      for i in units.indices where i != strongest && positions[i].distance(at) <= 120 {
        hurt(i, 90, .kiln, p)
      }
    case (.rime, false):
      forts[f].ability = 8
      events.append(.strike(fort.at, radius, .freeze))
      for i in near {
        if units[i].kind == .boss {
          if mission.land != .vault { units[i].stun = max(units[i].stun, 0.5) }
        } else {
          stun(i, 1.5)
        }
      }
    case (.sun, true):
      forts[f].ability = 12
      events.append(.strike(fort.at, radius, .flare))
      for i in near { hurt(i, 160, .sun, p) }
    default:
      // Deadshot, Cinderfield, Shatter, Thunderhead, Stormcaller and Tithe are passive.
      forts[f].ability = 1e9
    }
  }
}
