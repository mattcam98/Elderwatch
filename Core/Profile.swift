import Foundation

enum Trade: String, Codable, CaseIterable {
  case mining = "Mining"
  case lore = "Inscription"
  var benefit: String { self == .mining ? "2 ore per 10 min" : "1 ore + 1 renown per 10 min" }
}
enum Quest: String, CaseIterable, Codable {
  case toll = "Collect the toll"
  case trial = "Three colours"
  case pilgrim = "Homecoming"
  case craft = "Guild artisan"
  case delve = "Into the dark"
  case hoard = "Curator"
  var goal: String {
    switch self {
    case .toll: return "Defeat 30 enemies"
    case .trial: return "Win with 3 tower types"
    case .pilgrim: return "Clear the Choir"
    case .craft: return "Forge a relic"
    case .delve: return "Clear any delve"
    case .hoard: return "Own nine relics"
    }
  }
  func met(_ p: Profile) -> Bool {
    switch self {
    case .toll: return p.kills >= 30
    case .trial: return p.diverse
    case .pilgrim: return p.clears.contains(2)
    case .craft: return p.crafts > 0
    case .delve: return p.slots == 2
    case .hoard: return p.owned.count >= 9
    }
  }
}

struct Profile: Codable {
  var hero = Hero.knight
  var training = 0
  var talents = [Hero: Int]()
  var choice: Int { talents[hero] ?? 0 }
  var item = Relic.compass
  // Optional so that saves written before delves still decode.
  var second: Relic?
  var paths: [Hero: [Int]]?
  var owned: Set<Relic> = [.compass]
  var clears = Set<Int>(), perfect = Set<Int>()
  var claimed = Set<Quest>()
  var ore = 0, renown = 0, kills = 0, crafts = 0, misses = 0
  var records: [Land: Int] = [:]
  var trade = Trade.mining
  var music = true
  var diverse = false, auto = false, sound = true, haptics = true, economy = false
  var rank: Int { min(5, 1 + renown / 25) }
  /// Clearing any delve opens a second relic slot.
  var slots: Int { clears.contains { $0 >= 9 } ? 2 : 1 }
  func wears(_ r: Relic) -> Bool { item == r || (slots == 2 && second == r) }
  /// Talent tier 1 opens at rank 3 and tier 2 at rank 5. Locked tiers have no effect.
  func path(_ tier: Int) -> Int? {
    guard rank >= (tier == 1 ? 3 : 5) else { return nil }
    return paths?[hero]?[tier - 1] ?? 0
  }
  func path(_ tier: Int, is choice: Int) -> Bool { path(tier) == choice }
  mutating func choose(_ tier: Int, _ choice: Int) {
    var list = paths?[hero] ?? [0, 0]
    list[tier - 1] = choice
    paths = (paths ?? [:]).merging([hero: list]) { $1 }
  }
  func has(_ t: Tower) -> Bool {
    switch t {
    case .storm: return clears.contains(0)
    case .sun: return clears.contains(1)
    default: return true
    }
  }
  func has(_ h: Hero) -> Bool { h == .knight || clears.contains(h.index - 1) }
  func open(_ id: Int) -> Bool {
    if (9..<12).contains(id) { return clears.contains(id - 6) }
    return (0..<9).contains(id) && (id == 0 || clears.contains(id - 1))
  }
  mutating func claim(_ q: Quest) {
    guard q.met(self), claimed.insert(q).inserted else { return }
    ore += 10
  }
  mutating func equip(_ r: Relic) {
    guard !wears(r) else { return }
    if !owned.contains(r) {
      guard !r.epic, ore >= r.cost else { return }
      ore -= r.cost
      crafts += 1
      owned.insert(r)
    }
    // With two slots the newest relic is worn first and the previous one moves to the second slot.
    if slots == 2 { second = item }
    item = r
  }
}

struct Campaign: Codable {
  var profile = Profile()
  var battle = Battle()
  var lastSeen = Date()
  var carriedTime = 0.0
  var reward = ""
  var version = 2

  init() {}
  // Version 1 battles used fixed pedestals. Keep the profile and restart that road on migration.
  enum CodingKeys: String, CodingKey { case profile, battle, lastSeen, carriedTime, reward, version }
  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    profile = try c.decode(Profile.self, forKey: .profile)
    lastSeen = try c.decode(Date.self, forKey: .lastSeen)
    carriedTime = try c.decode(Double.self, forKey: .carriedTime)
    reward = try c.decode(String.self, forKey: .reward)
    let stored = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
    if stored >= 2, let b = try? c.decode(Battle.self, forKey: .battle) {
      battle = b
    } else {
      struct Old: Decodable { var mission: Mission }
      let mission = (try? c.decode(Old.self, forKey: .battle))?.mission ?? Mission()
      battle = Battle(mission: mission)
      battle.gold += max(0, profile.rank - 2) * 5
      reward = ""
    }
    version = 2
  }

  // Only settle a finished encounter once, including when restoring from disk.
  mutating func settle(roll: Int) {
    guard battle.finished, reward.isEmpty else { return }
    let id = battle.mission.id
    profile.kills += battle.kills
    if battle.mission.vigil {
      let land = battle.mission.land
      let waves = max(0, battle.wave - 1)
      let best = max(waves, profile.records[land] ?? 0)
      profile.records[land] = best
      let payment = min(waves, 15)
      profile.ore += payment
      profile.renown += payment
      reward = "\(waves) waves held  •  Best \(best)\n+\(payment) ore  •  +\(payment) renown"
      return
    }
    let win = battle.phase == .won
    if battle.mission.delve { return settleDelve(win) }
    let first = win && profile.clears.insert(id).inserted
    let amount = win ? (first ? 12 : 6) : min(5, battle.kills / 6)
    let xp = win ? (first ? 20 : 8) : min(8, battle.kills / 4)
    profile.ore += amount
    profile.renown += xp
    reward = "+\(amount) ore   •   +\(xp) renown"
    guard win else { return }
    if battle.lives == 12 { profile.perfect.insert(id) }
    if Set(battle.forts.map(\.kind)).count >= 3 { profile.diverse = true }
    if first && id < 2 { reward += id == 0 ? "\nOrrin & Storm unlocked" : "\nNima & Dawn unlocked" }
    profile.misses += 1
    let pool = Relic.allCases.filter { !$0.epic && !profile.owned.contains($0) }
    if !pool.isEmpty && (roll < 20 || profile.misses >= 3) {
      let item = pool[(id + roll) % pool.count]
      profile.owned.insert(item)
      profile.misses = 0
      reward += "\nRare find • " + item.name
    }
  }

  // Every delve clear awards the next epic relic from that delve, so two clears complete its table.
  private mutating func settleDelve(_ win: Bool) {
    let land = battle.mission.land
    guard win else {
      let ore = min(6, battle.kills / 6)
      profile.ore += ore
      profile.renown += min(10, battle.kills / 4)
      reward = "+\(ore) ore  •  \(land.lord) still waits below"
      return
    }
    let opened = profile.slots == 1
    let first = profile.clears.insert(battle.mission.id).inserted
    let ore = first ? 16 : 8
    profile.ore += ore
    profile.renown += first ? 25 : 10
    reward = "+\(ore) ore   •   +\(first ? 25 : 10) renown"
    if battle.lives == 12 { profile.perfect.insert(battle.mission.id) }
    if opened { reward += "\nSecond relic slot unlocked" }
    if let epic = land.loot.first(where: { !profile.owned.contains($0) }) {
      profile.owned.insert(epic)
      reward += "\nEpic find • " + epic.name
    } else {
      profile.ore += 6
      reward += "\nDelve cleared • +6 ore"
    }
  }

  mutating func depart(_ id: Int, vigil: Bool = false) {
    guard profile.open(id), !vigil || (id < 3 && profile.clears.contains(2)) else { return }
    battle = Battle(mission: Mission(id: id, vigil: vigil))
    battle.gold += max(0, profile.rank - 2) * 5
    reward = ""
  }

  mutating func returnToCamp(now: Date) -> String? {
    let elapsed = now.timeIntervalSince(lastSeen)
    guard elapsed > 0 else { return nil }
    lastSeen = now
    let credited = min(elapsed + carriedTime, 8 * 3600)
    let rounds = Int(credited / 600)
    carriedTime = credited.truncatingRemainder(dividingBy: 600)
    guard rounds > 0 else { return nil }
    let lore = profile.trade == .lore ? rounds : 0
    profile.renown += lore
    profile.ore += 2 * rounds - lore
    return
      "\(profile.trade.rawValue) • \(rounds * 10) min\n+\(2*rounds-lore) ore   •   +\(lore) renown"
  }
}
