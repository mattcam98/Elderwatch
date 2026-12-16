import Foundation

struct Unit: Codable {
  let id: Int
  let kind: Foe
  let maxHP: Double
  var hp: Double
  var distance = 0.0, chill = 0.0, stun = 0.0
}

struct Fort: Codable {
  var kind: Tower
  var branch = 0  // 1 = long range, 2 = rapid fire
  var timer = 0.0
  var strong = false
  var mastered: Bool?  // Optional so saves from before signatures still decode.
  var spent: Int {
    kind.cost + (branch == 0 ? 0 : 50) + (mastered == true ? Tower.signatureCost : 0)
  }
  func range(_ p: Profile, gloom: Bool = false) -> Double {
    kind.range * (branch == 1 ? 1.38 : 1) * (p.wears(.compass) ? 1.12 : 1) * (gloom ? 0.85 : 1)
  }
}

enum Effect {
  case shot(Int, Point, Point, Tower)
  case fall(Point, Foe)
  case breach(Point)
  case cast
}

enum Phase: Codable { case ready, fighting, won, lost }

struct Battle: Codable {
  var mission = Mission()
  var phase = Phase.ready
  var gold = 140, lives = 12, wave = 0, kills = 0
  var forts = [Int: Fort]()
  var units = [Unit]()
  var pending = [Foe]()
  var spawnIn = 0.0, cooldown = 0.0, rest = 4.0
  var serial = 0
  var road: Road { mission.land.road }
  var gloom: Bool { mission.delve && mission.land == .vale }
  func reach(_ f: Fort, _ p: Profile) -> Double { f.range(p, gloom: gloom) }
  var finished: Bool { phase == .won || phase == .lost }
  var next: Int { min(mission.waves, wave + (phase == .ready ? 1 : 0)) }
  var incoming: Foe { mission.isBoss(next) ? .boss : mission.lineup(next)[0] }
  var preview: String {
    incoming == .boss
      ? (next == mission.waves ? mission.lord : mission.land.boss) + " • " + mission.land.power
      : incoming.hint
  }

  @discardableResult
  mutating func build(_ kind: Tower, at site: Int, profile: Profile) -> Bool {
    guard !finished, road.sites.indices.contains(site), forts[site] == nil,
      gold >= kind.cost, profile.has(kind)
    else { return false }
    forts[site] = Fort(kind: kind)
    gold -= kind.cost
    return true
  }
  mutating func sell(_ site: Int, _ p: Profile) {
    guard !finished, let fort = forts.removeValue(forKey: site) else { return }
    gold += refund(fort, p)
  }
  func refund(_ f: Fort, _ p: Profile) -> Int {
    wave == 0 || p.wears(.ossuary) ? f.spent : f.spent * 3 / 4
  }
  mutating func specialize(_ site: Int, _ branch: Int) {
    guard !finished, gold >= 50, forts[site]?.branch == 0, (1...2).contains(branch) else { return }
    forts[site]?.branch = branch
    gold -= 50
  }
  mutating func master(_ site: Int) {
    guard !finished, gold >= Tower.signatureCost, let f = forts[site], f.branch != 0,
      f.mastered != true
    else { return }
    forts[site]?.mastered = true
    gold -= Tower.signatureCost
  }
  mutating func start() {
    guard phase == .ready, !forts.isEmpty else { return }
    phase = .fighting
    wave += 1
    pending = mission.lineup(wave)
    spawnIn = 0
  }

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
    let targets = units.indices.sorted { units[$0].distance > units[$1].distance }
    var struck = Set<Int>()
    for (rank, i) in targets.enumerated() {
      let boss = units[i].kind == .boss
      switch p.hero {
      case .knight:
        units[i].hp -= (first ? 30 : 60) + (boss && p.path(2, is: 0) ? 150 : 0)
        units[i].stun = p.path(1, is: 0) ? 3.5 : 2
        if p.path(2, is: 1) { units[i].chill = max(units[i].chill, 4) }
        if p.path(1, is: 1) { gold += 1 }
      case .ranger:
        guard !first || rank < 4 else { continue }
        units[i].hp -= !first ? 65 : boss ? 200 : 100
        struck.insert(units[i].id)
        if p.path(2, is: 0) { units[i].stun = max(units[i].stun, 1.5) }
        if p.path(2, is: 1) { units[i].chill = max(units[i].chill, 4) }
      case .mage:
        if units[i].chill > 0 || !first { units[i].hp -= 90 }
        if first { units[i].stun = 3 }
        units[i].chill = 6
        if p.path(1, is: 1) { units[i].distance = max(0, units[i].distance - 90) }
      }
    }
    if p.hero == .ranger && p.path(1, is: 1) {
      gold += 3 * units.filter { $0.hp <= 0 && struck.contains($0.id) }.count
    }
    var events = [Effect.cast]
    reap(&events)
    return events
  }

  private mutating func reap(_ events: inout [Effect]) {
    for u in units where u.hp <= 0 {
      events.append(.fall(road.at(u.distance), u.kind))
      kills += 1
      gold += mission.tier == 2 ? 2 : 3
    }
    units.removeAll { $0.hp <= 0 }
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
      units.append(Unit(id: serial, kind: kind, maxHP: hp, hp: hp))
      spawnIn += max(0.55, 1.08 - Double(wave) * 0.066)
    }
    let path = road
    let herald = mission.land == .abbey ? units.first { $0.kind == .boss }?.distance : nil
    let cinders = mission.delve && mission.land == .abbey
    for i in units.indices {
      if cinders && units[i].chill <= 0 && units[i].kind != .boss {
        units[i].hp = min(units[i].maxHP, units[i].hp + units[i].maxHP * 0.02 * dt)
      }
      let inspired =
        herald.map { abs($0 - units[i].distance) < 400 && units[i].kind != .boss } ?? false
      if units[i].kind == .boss && mission.land == .vault { units[i].chill = 0 }
      let speed = units[i].kind.speed * (mission.tier == 1 ? 1.2 : 1)
      let slow = units[i].chill > 0 ? (units[i].kind == .boss ? 0.8 : 0.5) : 1
      if units[i].stun <= 0 { units[i].distance += dt * speed * slow * (inspired ? 1.24 : 1) }
      units[i].chill = max(0, units[i].chill - dt)
      units[i].stun = max(0, units[i].stun - dt)
      if units[i].distance >= path.length {
        lives = max(0, lives - units[i].kind.leak)
        events.append(.breach(path.at(path.length)))
      }
    }
    units.removeAll { $0.distance >= path.length }
    if lives == 0 {
      phase = .lost
      return events
    }
    let positions = units.map { path.at($0.distance) }
    let deepCold = profile.hero == .mage && profile.path(1, is: 0)
    let frostbite = profile.hero == .mage && profile.path(2, is: 0)
    for site in path.sites.indices {
      guard var fort = forts[site] else { continue }
      fort.timer -= dt
      defer { forts[site] = fort }
      if fort.timer > 0 { continue }
      let t = fort.kind
      let origin = path.sites[site]
      let radius = reach(fort, profile)
      let strongest = fort.strong || t == .sun
      let inRange = units.indices.filter {
        units[$0].hp > 0 && origin.distance(positions[$0]) <= radius
      }
      guard
        let primary = inRange.max(by: {
          strongest ? units[$0].hp < units[$1].hp : units[$0].distance < units[$1].distance
        })
      else { continue }
      fort.timer = t.delay * (fort.branch == 2 ? 0.68 : 1)
      let mastered = fort.mastered == true
      var hits = [primary]
      var splash = Set<Int>()
      if t == .kiln {
        hits = units.indices.filter {
          positions[$0].distance(positions[primary]) <= (profile.wears(.resin) ? 222 : 148)
        }
      } else if t == .storm {
        let jumps = (profile.wears(.feather) ? 4 : 2) + (mastered ? 2 : 0)
        let pool =
          mastered
          ? units.indices.filter {
            $0 != primary && units[$0].hp > 0 && positions[$0].distance(positions[primary]) <= 220
          }.sorted {
            positions[$0].distance(positions[primary]) < positions[$1].distance(positions[primary])
          }
          : inRange.filter { $0 != primary }
        hits += pool.prefix(jumps)
      } else if t == .archer && mastered,
        let next = inRange.filter({ $0 != primary }).max(by: {
          units[$0].distance < units[$1].distance
        })
      {
        hits.append(next)
      } else if t == .sun && profile.wears(.fork),
        let other = inRange.filter({ $0 != primary }).max(by: { units[$0].hp < units[$1].hp })
      {
        hits.append(other)
      }
      if t == .sun && mastered {
        splash = Set(
          units.indices.filter {
            !hits.contains($0) && positions[$0].distance(positions[primary]) <= 120
          })
        hits += splash
      }
      let wildfire = t == .kiln && mastered ? Double(min(24, 8 * (hits.count - 1))) : 0
      events.append(.shot(site, origin, positions[primary], t))
      for i in hits {
        let foe = units[i].kind
        var damage = t.damage + wildfire
        if splash.contains(i) { damage *= 0.5 }
        let immune = foe == .boss && mission.land == .vault
        if t == .archer {
          if foe == .golem && !profile.wears(.brand) { damage *= 0.42 }
          if profile.wears(.prism), units[i].chill > 0 { damage *= 1.6 }
        } else if t == .sun {
          if profile.wears(.crown), foe == .boss { damage *= 2 }
        } else if foe == .shade {
          damage *= 0.65
        }
        if (t == .storm || t == .archer) && i != primary {
          events.append(.shot(-1, positions[primary], positions[i], t))
        }
        if foe == .boss && mission.land == .vale && units[i].hp > units[i].maxHP / 2 && t != .sun {
          damage *= 0.85
        }
        if deepCold && units[i].chill > 0 { damage *= 1.15 }
        if t == .rime && !immune { units[i].chill = max(units[i].chill, frostbite ? 4.8 : 2.4) }
        if t == .kiln && !immune && profile.wears(.lantern) {
          units[i].chill = max(units[i].chill, 1.5)
        }
        if t == .storm && foe != .boss && profile.wears(.censer) {
          units[i].stun = max(units[i].stun, 0.4)
        }
        units[i].hp -= damage
        if t == .rime && mastered && foe != .boss && units[i].chill > 0
          && units[i].hp < units[i].maxHP * 0.15
        {
          units[i].hp = 0
        }
      }
    }
    reap(&events)
    if pending.isEmpty && units.isEmpty {
      phase = wave == mission.waves ? .won : .ready
      rest = 4
      gold += profile.rank >= 2 && profile.training == 1 ? 58 : 50
      cooldown = max(0, cooldown - 6)
    }
    return events
  }
}
