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
  case elements = "Elementalist"
  case socket = "Runesmith"
  case heroic = "Heroic deed"
  case flawless = "Unbroken"
  case vigil = "Long night"
  case legend = "The stuff of legend"
  var goal: String {
    switch self {
    case .toll: return "Defeat 30 foes"
    case .trial: return "Win with 3 tower types"
    case .pilgrim: return "Clear the Deep Choir"
    case .craft: return "Commission gear at the forge"
    case .delve: return "Clear any delve"
    case .hoard: return "Wear a complete gear set"
    case .elements: return "Discover all 4 reactions"
    case .socket: return "Socket a rune"
    case .heroic: return "Clear a Heroic road"
    case .flawless: return "Clear 5 roads at full health"
    case .vigil: return "Hold 15 waves in a vigil"
    case .legend: return "Find a legendary rune"
    }
  }
  func met(_ p: Profile) -> Bool {
    switch self {
    case .toll: return p.kills >= 30
    case .trial: return p.diverse
    case .pilgrim: return p.clears.contains(2)
    case .craft: return p.crafts > 0
    case .delve: return p.clears.contains { (9...11).contains($0) }
    case .hoard: return GearSet.allCases.contains { p.pieces($0) == 3 }
    case .elements: return Reaction.allCases.allSatisfy { p.book.seen.contains("reaction." + $0.rawValue) }
    case .socket: return !p.book.sockets.isEmpty
    case .heroic: return !p.book.heroics.isEmpty
    case .flawless: return p.perfect.count >= 5
    case .vigil: return (p.records.values.max() ?? 0) >= 15
    case .legend: return p.book.runes.contains { $0.rarity == .legendary }
    }
  }
}

struct Profile: Codable {
  /// The Warden's gear and chosen name. Optional so older saves decode and migrate;
  /// see Campaign. New profiles start with the starter kit. Saves from before the single Warden
  /// also stored a `look` (heritage); decoding ignores it.
  var gear: Gear? = .starter
  var nickname: String?
  var clears = Set<Int>(), perfect = Set<Int>()
  var claimed = Set<Quest>()
  var ore = 0, renown = 0, kills = 0, crafts = 0
  var records: [Land: Int] = [:]
  /// The most waves held in each land's Long Watch. Optional so older saves decode.
  var marches: [Land: Int]?
  /// A land's Long Watch opens once its Pilgrimage is cleared.
  func long(_ land: Land) -> Bool { clears.contains(land.index) }
  /// Whether a land's Long Watch has been held to the end.
  func held(_ land: Land) -> Bool { (marches?[land] ?? 0) >= Mission(id: land.index, march: true).waves }
  var trade = Trade.mining
  var music = true
  var diverse = false, auto = false, sound = true, haptics = true, economy = false
  var showDamage: Bool?
  var damageNumbers: Bool {
    get { showDamage ?? true }
    set { showDamage = newValue }
  }
  var ledger: Ledger?
  /// Materials by kind. Optional so older saves decode.
  var stash: [Material: Int]?
  var book: Ledger {
    get { ledger ?? Ledger() }
    set { ledger = newValue }
  }
  var level: Int { Level.of(renown) }
  var startGold: Int { 5 * [3, 4, 5, 8, 11, 14].filter { level >= $0 }.count }
  /// Charm slots. Clearing any delve, or reaching level 7, opens the second.
  var slots: Int { clears.contains { $0 >= 9 } || level >= 7 ? 2 : 1 }
  var sockets: Int { Level.sockets.filter { level >= $0 }.count }
  func rune(_ t: Tower) -> Rune? { book.sockets[t] }
  func socketed(_ r: Rune) -> Bool { book.sockets[r.tower] == r }
  /// Sockets fill in tower order of use; a full set of sockets swaps within the tower's socket.
  mutating func socket(_ r: Rune) {
    guard book.runes.contains(r) else { return }
    if book.sockets[r.tower] == r {
      book.sockets[r.tower] = nil
      return
    }
    guard book.sockets[r.tower] != nil || book.sockets.count < sockets else { return }
    book.sockets[r.tower] = r
  }
  /// Records a first sighting. Discoveries pay a little renown.
  mutating func discover(_ key: String) -> Bool {
    guard book.seen.insert(key).inserted else { return false }
    renown += 5
    return true
  }
  func heroic(_ id: Int) -> Bool { id < 9 && level >= 4 && clears.contains(id) }
  func has(_ t: Tower) -> Bool { t.unlock.map { clears.contains($0) } ?? true }
  /// The five towers in the shop. Players choose them once more than five are unlocked.
  var roster: [Tower]?
  static let rosterSize = 5
  /// Until the player edits it, the roster is the first five towers unlocked.
  var deck: [Tower] {
    if let roster { return roster.filter(has) }
    return Array(Tower.allCases.filter(has).prefix(Self.rosterSize))
  }
  /// Adds a tower to the roster, or removes it. A full roster refuses new towers.
  mutating func enlist(_ t: Tower) {
    guard has(t) else { return }
    var list = deck
    if let k = list.firstIndex(of: t) {
      guard list.count > 1 else { return }
      list.remove(at: k)
    } else {
      guard list.count < Self.rosterSize else { return }
      list.append(t)
    }
    roster = list
  }
  func open(_ id: Int) -> Bool {
    if (9..<12).contains(id) { return clears.contains(id - 6) }
    return (0..<9).contains(id) && (id == 0 || clears.contains(id - 1))
  }
  mutating func claim(_ q: Quest) {
    guard q.met(self), claimed.insert(q).inserted else { return }
    ore += 10
    renown += 10
  }

  /// The item level a cleared road has shown the player, for gear made outside a battle.
  var reached: Int {
    let roads = clears.map { Mission(id: $0).itemLevel(1) }
    let heroics = book.heroics.map { Mission(id: $0, heroic: true).itemLevel(1) }
    return (roads + heroics + [10]).max()!
  }

  /// Turns a version 2 profile's heroes, talents and relics into gear, once.
  mutating func migrate(_ old: Legacy) {
    let hero = old.hero ?? .knight
    var gear = Gear(worn: [], serial: 0)
    var mix = Mix(state: UInt64(renown &+ kills))
    let ilvl = reached
    // Each unlocked hero becomes a weapon of that kind. Old talents become its effect.
    for h in Legacy.Hero.allCases where h == .knight || clears.contains(h.index - 1) {
      let tier = old.paths?[h]?.first ?? 0
      let perk = old.talents?[h] == 1 ? h.arm.form : level >= 3 ? h.arm.perks[1 + tier] : nil
      var item = Item.make(.weapon, perk == nil ? .rare : .epic, ilvl: ilvl, &mix, arm: h.arm, perk: perk)
      gear.serial += 1
      item.id = gear.serial
      if h == hero { gear.worn.append(item) } else { gear.bag.append(item) }
    }
    // Relics become charms with the same effect. Worn ones stay worn, the first slot first.
    let worn = [old.item ?? .compass] + (slots == 2 ? [old.second].compactMap { $0 } : [])
    for perk in Perk.allCases where (old.owned ?? [.compass]).union(worn).contains(perk) {
      var item = Item.make(.charm, perk.epic ? .epic : .rare, ilvl: ilvl, &mix, perk: perk)
      gear.serial += 1
      item.id = gear.serial
      if worn.contains(perk) { gear.worn.append(item) } else { gear.bag.append(item) }
    }
    gear.worn.sort { a, b in
      a.slot.index != b.slot.index ? a.slot.index < b.slot.index : worn.firstIndex(of: a.perk!)! < worn.firstIndex(of: b.perk!)!
    }
    self.gear = gear
  }
}

/// The parts of a version 2 profile that gear replaced.
struct Legacy: Decodable {
  /// A version 2 hero. Each becomes a weapon of the matching kind.
  enum Hero: String, Codable, CaseIterable {
    case knight, ranger, mage
    var index: Int { Self.allCases.firstIndex(of: self)! }
    var arm: Arm { Arm.allCases[index] }
  }
  var hero: Hero?
  var talents: [Hero: Int]?
  var paths: [Hero: [Int]]?
  var owned: Set<Perk>?
  var item: Perk?
  var second: Perk?
}

struct Campaign: Codable {
  var profile = Profile()
  var battle = Battle()
  var lastSeen = Date()
  var carriedTime = 0.0
  var reward = ""
  var haul: Haul?
  /// The save format this build writes. A save with a higher number came from a later build.
  static let format = 4
  var version = Campaign.format

  init() {}
  // Version 1 battles used fixed pedestals. Keep the profile and restart that road on migration.
  // Version 3 replaced heroes, talents and relics with gear. Older profiles migrate once.
  enum CodingKeys: String, CodingKey {
    case profile, battle, lastSeen, carriedTime, reward, haul, version
  }
  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    profile = try c.decode(Profile.self, forKey: .profile)
    lastSeen = try c.decode(Date.self, forKey: .lastSeen)
    carriedTime = try c.decode(Double.self, forKey: .carriedTime)
    reward = try c.decode(String.self, forKey: .reward)
    haul = try c.decodeIfPresent(Haul.self, forKey: .haul)
    let stored = try c.decodeIfPresent(Int.self, forKey: .version) ?? 1
    guard stored <= Self.format else {
      throw DecodingError.dataCorruptedError(forKey: .version, in: c, debugDescription: "Newer save format")
    }
    if profile.gear == nil {
      profile.migrate(try c.decode(Legacy.self, forKey: .profile))
    }
    if stored >= 2, let b = try? c.decode(Battle.self, forKey: .battle),
      b.forts.allSatisfy({ $0.ranks.count == 2 && $0.ranks.allSatisfy { (0...3).contains($0) } }),
      b.units.allSatisfy({ $0.lane >= 0 }), b.hazards.allSatisfy({ (0...3).contains($0.kind) })
    {
      battle = b
    } else {
      struct Old: Decodable { var mission: Mission }
      let mission = (try? c.decode(Old.self, forKey: .battle))?.mission ?? Mission()
      battle = Battle(mission: mission)
      battle.gold += profile.startGold
      reward = ""
      haul = nil
    }
    version = Self.format
  }

  // Only settle a finished encounter once, including when restoring from disk.
  // Independent percentiles for a rune drop and its rarity, plus a separate pool index.
  mutating func settle(roll: Int, chance: Int, pick: Int) {
    guard battle.finished, reward.isEmpty, !battle.mission.sandbox else { return }
    var haul = Haul()
    haul.before = profile.renown
    let ore = profile.ore
    let id = battle.mission.id
    let win = battle.phase == .won
    let flawless = win && battle.lives == 12
    let dustBefore = profile.book.dust
    profile.kills += battle.kills
    if battle.mission.vigil {
      let land = battle.mission.land
      let waves = max(0, battle.wave - 1)
      let best = max(waves, profile.records[land] ?? 0)
      profile.records[land] = best
      let payment = min(waves, 15)
      profile.ore += payment
      profile.renown += payment
      reward = "\(waves) waves held  •  Best \(best)"
      // Holding ten waves earns a rune roll.
      if waves >= 10, let drop = findRune(roll, pick: pick) { haul.drops.append(drop) }
    } else if battle.mission.long {
      // A Long Watch pays for the waves held, win or lose, and keeps the best per land.
      let land = battle.mission.land
      let waves = win ? battle.mission.waves : max(0, battle.wave - 1)
      let first = win && !profile.held(land)
      let best = max(waves, profile.marches?[land] ?? 0)
      profile.marches = (profile.marches ?? [:]).merging([land: best]) { $1 }
      profile.renown += win ? (first ? 45 : 18) : min(15, waves / 2)
      profile.ore += win ? (first ? 24 : 12) : min(8, waves / 4)
      reward = win ? (first ? "Long Watch held" : "Long Watch held again") : "\(waves) of \(battle.mission.waves) waves held  •  Best \(best)"
      if win && flawless { haul.notes.append("Flawless • not one heart lost in \(waves) waves") }
      if win && Set(battle.forts.map(\.kind)).count >= 3 { profile.diverse = true }
      // The first full watch on each land finds an epic rune or better, and later ones a rune. A
      // watch that falls past its second boss rolls for one at a replay's odds.
      if win || (waves >= 2 * Tuning.live.march.bossEvery && chance < 50), let drop = findRune(roll, pick: pick, floor: first ? .epic : .rare, boost: first) {
        haul.drops.append(drop)
      }
    } else if battle.mission.hard {
      let first = win && profile.book.heroics.insert(id).inserted
      reward = win ? "Heroic victory" : "Heroic defeat"
      profile.renown += win ? (first ? 30 : 12) : min(8, battle.kills / 4)
      profile.ore += win ? (first ? 15 : 8) : min(5, battle.kills / 6)
      if win && flawless { profile.perfect.insert(id) }
      if win && (first || profile.level >= 10 || chance < 60) {
        let floor: Rarity = first || profile.level >= 10 ? .epic : .rare
        if let drop = findRune(roll, pick: pick, floor: floor, boost: first) { haul.drops.append(drop) }
      }
    } else if battle.mission.delve {
      settleDelve(win, &haul)
      if win && chance < 50, let drop = findRune(roll, pick: pick) { haul.drops.append(drop) }
    } else {
      let first = win && profile.clears.insert(id).inserted
      profile.ore += win ? (first ? 12 : 6) : min(5, battle.kills / 6)
      profile.renown += win ? (first ? 20 : 8) : min(8, battle.kills / 4)
      reward = win ? (first ? "First clear" : "Road held") : "The gate fell"
      if win {
        if flawless { profile.perfect.insert(id) }
        if Set(battle.forts.map(\.kind)).count >= 3 { profile.diverse = true }
        if first && id < 2 { haul.notes.append(id == 0 ? "Storm unlocked" : "Dawn unlocked") }
        if first, let tower = Tower.allCases.first(where: { $0.unlock == id && $0.index >= 5 }) {
          // A roster with room takes the new tower straight away.
          if profile.deck.count < Profile.rosterSize {
            profile.roster = profile.deck + [tower]
            haul.notes.append(tower.name + " unlocked and added to your roster")
          } else {
            haul.notes.append(tower.name + " unlocked • add it to your roster in Warden › Towers")
          }
        }
        // First clears always find a rune. Replays sometimes do, more often when flawless.
        if first || chance < (flawless ? 50 : 35), let drop = findRune(roll, pick: pick) {
          haul.drops.append(drop)
        }
      }
    }
    // Gear found on the road is kept whether the gate held or fell.
    var spare = 0
    for item in battle.found ?? [] {
      if profile.stow(item) {
        haul.drops.append(Drop(name: item.name, detail: item.detail, symbol: item.art, rarity: item.rarity))
      } else {
        spare += item.rarity.salvage
      }
    }
    if spare > 0 { haul.notes.append("Bag full • finds salvaged for \(spare) ore") }
    // Foes leave their land's material: one per 10 kills, three more for a win.
    let mats = battle.kills / 10 + (win ? 3 : 0)
    if mats > 0 {
      let m = Material.allCases[battle.mission.land.index]
      profile.gather(m, mats)
      haul.notes.append("+\(mats) \(m.name) • reforge gear in the bag")
    }
    let dust = profile.book.dust - dustBefore
    if dust > 0 { haul.notes.append("Includes \(dust) ore from rune dust") }
    haul.after = profile.renown
    haul.ore = profile.ore - ore
    let from = Level.of(haul.before), to = Level.of(haul.after)
    if to > from {
      for level in (from + 1)...to {
        haul.notes.append("Level \(level) • " + Level.unlocks(level).joined(separator: ", "))
      }
    }
    self.haul = haul
    let gains = "+\(haul.ore) ore   •   +\(haul.after - haul.before) renown"
    reward = ([reward, gains] + haul.drops.map { $0.rarity.name + " find • " + $0.name } + haul.notes)
      .joined(separator: "\n")
  }

  /// Finds an unowned rune. Rolls are deterministic so tests can pin outcomes. Epics are guaranteed
  /// by the fourth find and legendaries by the ninth. Once all are found, drops become rune dust.
  mutating func findRune(_ roll: Int, pick: Int, floor: Rarity = .rare, boost: Bool = false) -> Drop? {
    var book = profile.book
    book.dry += 1
    book.sinceLegend += 1
    let legend = (profile.level >= 8 ? 8 : 4) + (boost ? 30 : 0)
    var rarity: Rarity = roll < legend ? .legendary : roll < legend + 22 ? .epic : .rare
    if book.sinceLegend >= Ledger.legendLimit {
      rarity = .legendary
    } else if rarity == .rare && book.dry >= Ledger.epicLimit {
      rarity = .epic
    }
    rarity = max(rarity, floor)
    let order = [rarity] + Rarity.allCases.filter { $0 > rarity }
      + Rarity.allCases.filter { $0 < rarity }.reversed()
    for tier in order {
      let unowned = Rune.allCases.filter { $0.rarity == tier && !book.runes.contains($0) }
      // Prefer runes for towers already unlocked.
      let usable = unowned.filter { profile.has($0.tower) }
      let pool = usable.isEmpty ? unowned : usable
      guard !pool.isEmpty else { continue }
      let rune = pool[pick % pool.count]
      book.runes.insert(rune)
      if tier >= .epic { book.dry = 0 }
      if tier == .legendary { book.sinceLegend = 0 }
      profile.book = book
      return Drop(
        name: rune.name, detail: rune.tower.name + " rune • " + rune.perk, symbol: rune.symbol,
        rarity: tier)
    }
    let dust = profile.level >= 13 ? 20 : 10
    book.dust += dust
    profile.book = book
    profile.ore += dust
    return nil
  }

  // Every delve clear awards the next epic charm from that delve, so two clears complete its table.
  private mutating func settleDelve(_ win: Bool, _ haul: inout Haul) {
    let land = battle.mission.land
    guard win else {
      profile.ore += min(6, battle.kills / 6)
      profile.renown += min(10, battle.kills / 4)
      reward = land.lord + " still waits below"
      return
    }
    let opened = profile.slots == 1
    let first = profile.clears.insert(battle.mission.id).inserted
    profile.ore += first ? 16 : 8
    profile.renown += first ? 25 : 10
    reward = "Delve cleared"
    if battle.lives == 12 { profile.perfect.insert(battle.mission.id) }
    if opened && profile.slots == 2 { haul.notes.append("Second charm slot unlocked") }
    if let epic = land.loot.first(where: { !profile.owns($0) }) {
      var mix = Mix(state: UInt64(battle.mission.id &* 7919 &+ profile.kills))
      let item = Item.make(.charm, .epic, ilvl: battle.mission.itemLevel(battle.wave), &mix, perk: epic)
      if profile.stow(item) {
        haul.drops.append(Drop(name: item.name, detail: item.detail, symbol: item.art, rarity: .epic))
      }
    } else {
      profile.ore += 6
    }
  }

  mutating func depart(_ id: Int, vigil: Bool = false, heroic: Bool = false, trial: Bool = false, march: Bool = false) {
    // The training yard is a vigil underneath, but it opens after Thornvale, not after the Deep Choir.
    guard profile.open(id), !vigil || trial || (id < 3 && profile.clears.contains(2)) else { return }
    guard !heroic || profile.heroic(id) else { return }
    guard !trial || (id < 3 && profile.clears.contains(0)) else { return }
    guard !march || (id < 3 && !vigil && !heroic && !trial && profile.long(Land.allCases[id])) else { return }
    var mission = Mission(id: id, vigil: vigil || trial)
    if heroic { mission.heroic = true }
    if trial { mission.trial = true }
    if march { mission.march = true }
    battle = Battle(mission: mission)
    battle.gold += trial ? 50_000 : profile.startGold
    // Each watch draws its own loot, so a replay finds different gear.
    battle.lootSeed = UInt64(truncatingIfNeeded: profile.kills &* 7919 &+ profile.renown &* 104_729 &+ id)
    reward = ""
    haul = nil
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
