import Foundation

enum Land: String, Codable, CaseIterable {
  case vale, abbey, vault
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Thornvale", "Cinder Abbey", "The Deep Choir"][index] }
  var boss: String { ["Grath the Tollkeeper", "Vesper, Ash Prior", "The Last Peal"][index] }
  var power: String {
    ["Armoured above half health", "Nearby allies march faster", "Immune to chill"][index]
  }
  var delve: String { ["The Toll Crypt", "Ashen Reliquary", "Choir Undercroft"][index] }
  var lord: String { ["Sexton Moll", "Cantor Ilse", "The Hollow Cantor"][index] }
  var hazard: String {
    [
      "Gloom • tower range −15%", "Cinders • unchilled foes regenerate",
      "Dirge • skill cooldowns +50%",
    ][index]
  }
  /// The extra rule on a Heroic replay.
  var heroic: String {
    ["Iron toll • arrows deal 40% less, Wardens doubled", "Ashfall • foes can’t burn, Menders doubled",
     "Silent choir • no Warden skill, Wisps doubled"][index]
  }
  /// The epic charms each delve guarantees.
  var loot: [Perk] { [[.lantern, .ossuary], [.censer, .brand], [.fork, .shard]][index] }
  var depths: String {
    [
      "Moll keeps a ledger of unpaid tolls. The names inside still whisper.",
      "Cantor Ilse sings the embers back to life. Only frost can quiet them.",
      "Something below the Choir sings a beat behind you. Each spell takes longer.",
    ][index]
  }
  var story: String {
    [
      "At dusk the bells guide travellers home. Tonight Mara saw the dead lining up to pay the toll.",
      "The briarfolk melted down their bell. Vesper is casting another from the coins of the dead.",
      "A riverborn child hears her grandmother singing in the crystals. She buried her last winter.",
    ][index]
  }
}

struct Mission: Codable, Equatable {
  var id = 0
  var vigil = false
  /// Heroic replays of a cleared road. Optional so older saves decode.
  var heroic: Bool?
  var hard: Bool { heroic == true }
  /// The training yard: an endless vigil with free gold, no lost hearts and no rewards,
  /// for comparing finished paths without replaying a run. Optional so older saves decode.
  var trial: Bool?
  var sandbox: Bool { trial == true }
  /// The Long Watch: forty waves on one land, a boss every tenth wave, new foes every ten waves,
  /// elite foes and the Elder rite from the middle of the watch. Optional so older saves decode.
  var march: Bool?
  var long: Bool { march == true }
  var land: Land { Land.allCases[id % 3] }
  var tier: Int { id / 3 }
  // Missions 9–11 are delves: two bosses, a hostile rule and a guaranteed epic charm.
  var delve: Bool { !vigil && tier == 3 }
  var place: String { delve ? land.delve : land.name }
  var lord: String { delve ? land.lord : land.boss }
  var name: String {
    sandbox ? "Training yard" : vigil ? "Endless vigil" : long ? "Long Watch" : (hard ? "Heroic " : "") + ["Pilgrimage", "Night watch", "Hollow oath", "Delve"][tier]
  }
  var rule: String {
    hard ? land.heroic + " • " + tierRule : tierRule
  }
  private var tierRule: String {
    sandbox
      ? "Free gold • no hearts lost • every foe"
      : long
      ? "\(waves) waves • a boss every \(Tuning.live.march.bossEvery) • Elder rite from wave \(Tuning.live.march.elderWave)"
      : vigil
      ? "Hold the gate. Boss every 3 waves."
      : [
        "Guard the gate for a bell shard.", "Haste • foes move 20% faster.",
        "Famine • −1 gold per kill.", land.hazard,
      ][tier]
  }
  /// Long enough that a path finished mid-run still fights for half the road.
  var waves: Int { vigil ? Int.max : long ? Tuning.live.march.waves : delve ? 12 : 8 + land.index + tier * 2 }
  // Each delve's hazard carries part of its difficulty, so health is set per delve.
  var hpScale: Double {
    // Night watch carries its difficulty in haste, so its health matches the Pilgrimage.
    let t = Tuning.live
    // The Long Watch runs on its own scale: it starts where a Pilgrimage does and outgrows every road.
    if long { return t.march.scale * t.march.lands[land.index] }
    return (delve
      ? t.roads.delves[land.index]
      : t.roads.scale + Double(land.index) * t.roads.perLand + (tier == 2 ? t.roads.oath : 0))
      // Silent choir removes the skill and doubles fliers, so scale its health more gently.
      * (hard ? (land == .vault ? t.roads.heroicVault : t.roads.heroic) : 1)
      * gearScale
  }
  /// Foes are tuned for the gear a Warden has found by this road: the starter kit on the first road,
  /// uncommon finds on the other Pilgrimages, a rare kit from the Night watches, epics beyond.
  /// Harder bands expect better gear. Tuned with Tests/Balance.swift.
  var gearScale: Double {
    id == 0 && !hard && !vigil ? 1 : 1 + Tuning.live.roads.gear * Tuning.live.roads.gearBands[band(1)]
  }
  /// New foes arrive in campaign order: Wardens on the second road, Wisps on the third,
  /// rams from the second Night watch and Menders from the fifth road. Vigils and delves field all of them.
  var stage: Int { vigil || delve || hard ? 9 : id }
  /// A Long Watch brings its foes in as it goes: Wardens and Wisps from wave 11, Menders and rams
  /// from wave 21, everything from wave 31. Every other road keeps one stage throughout.
  func stage(at wave: Int) -> Int { long ? [0, 2, 4, 9][min(3, act(wave))] : stage }
  /// Which stretch of a Long Watch a wave belongs to, counting from 0: each ends with a boss.
  private func act(_ wave: Int) -> Int { max(0, wave - 1) / Tuning.live.march.bossEvery }
  /// The last stretch of a Long Watch, after its last boss but one.
  private func closing(_ wave: Int) -> Bool { wave > waves - Tuning.live.march.bossEvery }
  func isBoss(_ wave: Int) -> Bool {
    if long { return wave % Tuning.live.march.bossEvery == 0 }
    return vigil ? wave % 3 == 0 : wave == waves || (delve && wave == 6)
  }
  /// Two packs per wave. Keep the endless road bounded even after hundreds of waves.
  func waveSize(_ wave: Int) -> Int {
    let t = Tuning.live
    let carrier = formation(wave) == .carrier ? 6 : 0
    // Long Watch waves start small and quick, so forty of them fit one sitting.
    if long {
      let full = Double(min(t.march.waveCap, t.march.waveBase + wave * t.march.wavePer)) * t.march.crowd[land.index]
      return Int(full.rounded()) - carrier
    }
    return min(vigil ? t.roads.vigilCap : t.roads.waveCap,
      t.roads.waveBase + min(wave, t.roads.waveGrowth) * t.roads.wavePer + min(tier, 2)) - carrier
  }
  func totalArrivals(_ wave: Int) -> Int { waveSize(wave) + (isBoss(wave) ? 1 : 0) }
  func secondPack(_ wave: Int) -> Int { totalArrivals(wave) - waveSize(wave) / 2 }

  func spawnHealth(_ kind: Foe, wave: Int) -> Double {
    // Income is roughly flat per wave while upgrades compound, so health grows with a gentle
    // square term. The first road keeps a softer curve. Tuned with Tests/Balance.swift.
    let w = Double(wave - 1)
    let t = Tuning.live
    if long {
      let m = t.march
      // Each boss of a Long Watch is tougher than the wave curve alone would make it.
      let lord = kind == .boss ? m.boss[min(m.boss.count - 1, max(0, wave / m.bossEvery - 1))] : 1
      return kind.hp * hpScale * lord * (1 + w * m.linear + w * w * m.square + w * w * w * m.cube)
    }
    let density = hard ? t.roads.heroicDensity : delve ? t.roads.delveDensity : 1
    return kind.hp * density * hpScale
      * (1 + w * t.roads.linear + w * w * (id == 0 ? t.roads.firstRoadSquare : t.roads.square))
  }
  /// Hearts a foe takes when it reaches the gate. Every boss ends a road or a vigil; on a Long Watch
  /// only the last does, and the three before it take a growing share.
  func toll(_ kind: Foe, wave: Int) -> Int {
    let m = Tuning.live.march
    // Two rams march together, and at full weight a pair would end the watch on their own.
    if long, kind == .ram { return min(kind.leak, m.siege) }
    guard long, kind == .boss else { return kind.leak }
    return m.breach[min(m.breach.count - 1, max(0, wave / m.bossEvery - 1))]
  }
  /// Elite foes march in the second half of a Long Watch. Each wave fields one kind of elite, so its
  /// preview can name the answer; the last ten waves mix two.
  func trait(_ wave: Int, arrival k: Int, _ kind: Foe) -> Trait? {
    let m = Tuning.live.march
    guard long, wave >= m.eliteWave, !kind.heavy, kind != .golemling, k % m.eliteEvery == m.eliteEvery / 2 else {
      return nil
    }
    let pick = Trait.allCases[(turn(wave) + (closing(wave) ? (k / m.eliteEvery) % 2 : 0)) % Trait.allCases.count]
    // A Shade is veiled already; it marches Ironbound instead.
    return pick == .veil && kind.veiled ? .iron : pick
  }
  /// The elite a wave fields, for its preview.
  func elite(_ wave: Int) -> Trait? {
    let m = Tuning.live.march
    return long && wave >= m.eliteWave ? Trait.allCases[turn(wave) % Trait.allCases.count] : nil
  }
  /// Every kind of elite in a wave: one, or two in the last ten waves.
  func elites(_ wave: Int) -> [Trait] {
    guard let first = elite(wave) else { return [] }
    return closing(wave) ? [first, Trait.allCases[(turn(wave) + 1) % Trait.allCases.count]] : [first]
  }
  /// How much faster the foes of a Long Watch march on a wave.
  func haste(at wave: Int) -> Double { long ? 1 + Double(max(0, wave - 1)) * Tuning.live.march.haste : 1 }
  /// The share of every slow, stun and push the foes of a Long Watch shrug off on a wave: nothing
  /// until the first boss falls, then a little more each wave, up to a cap. The silence of
  /// Ascension is the one exception and lands in full.
  func grit(at wave: Int) -> Double {
    guard long else { return 0 }
    let m = Tuning.live.march
    return min(m.gritCap, Double(max(0, wave - m.bossEvery)) * m.grit)
  }
  /// A foe's hint as it holds on this wave: a boss that only takes a share of the hearts says so.
  func hint(_ kind: Foe, wave: Int) -> String {
    let cost = toll(kind, wave: wave)
    return kind == .boss && cost < kind.leak ? "Boss • takes \(cost) hearts at the gate, only the last ends the watch" : kind.hint
  }
  /// Traits take turns, and the order slips one place every fourth wave. Formations come round
  /// every twelve waves, so without the slip a siege ram would always march with the same elite.
  private func turn(_ wave: Int) -> Int {
    let n = wave - Tuning.live.march.eliteWave
    return n + n / 4
  }
  // Shades arrive from the fifth wave, so the first road teaches armour before veils.
  private static let patterns: [[Foe]] = [
    [.goblin], [.wolf, .goblin, .wolf], [.golem, .goblin, .goblin],
    [.golem, .wolf, .goblin, .wolf], [.shade, .wolf, .shade, .goblin], [.shade, .golem, .wolf],
  ]
  func pattern(_ wave: Int) -> [Foe] {
    Self.patterns[vigil && wave > 5 ? (wave % 4) + 2 : min(wave - 1, Self.patterns.count - 1)]
  }
  /// The question each wave asks. Wave 1–4 teach coverage, speed, splash and armour in turn.
  private static let script: [Formation] = [
    .file, .rush, .packs, .column, .veil, .packs, .sky, .column, .escort, .carrier, .rush, .veil,
    .packs, .carrier, .sky, .escort,
  ]
  func formation(_ wave: Int) -> Formation {
    if isBoss(wave) { return .boss }
    let k = wave <= 4 ? wave - 1 : 4 + (wave - 5) % (Self.script.count - 4)
    let stage = self.stage(at: wave)
    switch Self.script[max(0, k)] {
    // Stand-ins differ from the waves beside them, so no road repeats a lesson back to back.
    case .sky where stage < 2: return .rush
    // Before Menders arrive, Shades come first and the column's bounty pays for the boss wave.
    case .column where stage < 4 && k == 7: return .veil
    case .escort where stage < 4: return .column
    case .carrier where stage < 3: return .rush
    case let f: return f
    }
  }
  func lineup(_ wave: Int) -> [Foe] {
    let count = waveSize(wave)
    let shape = formation(wave)
    let stage = self.stage(at: wave)
    let p: [Foe] =
      switch shape {
      case .rush: [.wolf, .wolf, .goblin]
      case .packs: [.goblin, .goblin, .wolf, .goblin, .goblin, .goblin]
      case .column: [.golem, .goblin, .goblin]
      // The first road sends a few Shades among goblins: a warning a defence can survive.
      case .veil: stage == 0 ? [.shade, .goblin, .goblin, .wolf, .goblin, .goblin, .wolf, .goblin] : [.shade, .wolf, .shade, .goblin]
      case .escort: [.golem, .mender, .goblin, .goblin]
      default: pattern(wave)
      }
    var foes = (0..<count).map { p[$0 % p.count] }
    let warden = stage >= 1 && wave >= 2, wisp = stage >= 2 && wave >= 2, mender = stage >= 4 && wave >= 3
    let doubled = hard ? land : nil
    // Packs stay plain so splash damage gets the crowd it was bought for.
    if shape != .packs {
      for k in foes.indices {
        if warden && (doubled == .vale ? k % 3 == 1 : k % 6 == 4) { foes[k] = .warden }
        if wisp && (doubled == .vault ? k % 3 == 2 : k % 5 == 2 || (shape == .sky && k % 3 == 0)) {
          foes[k] = .wisp
        }
        if mender && (doubled == .abbey ? k % 4 == 3 : k % 8 == 6) { foes[k] = .mender }
      }
    }
    if shape == .carrier {
      // Rams lead the second pack, with a decoy file ahead of them.
      let rams = wave >= 12 ? 2 : 1
      for r in 0..<rams { foes[count / 2 + r * 3] = .ram }
    }
    if isBoss(wave) { foes.insert(.boss, at: count / 2) }
    return foes
  }
  /// Seconds after the k-th arrival of a wave before the next one. Spacing is the lesson:
  /// tight packs reward splash and pierce, a steady file rewards coverage.
  func gap(_ wave: Int, after k: Int) -> Double {
    let file = max(0.7, 1.24 - Double(wave) * 0.05)
    switch formation(wave) {
    case .rush: return 0.55
    case .packs: return k % 6 == 5 ? 2.6 : 0.16
    case .column: return 1.25
    case .escort: return k % 4 == 3 ? 1.9 : 0.4
    default: return file
    }
  }
  /// How rich this road's loot is: 0 on a Pilgrimage up to 4 deep in a vigil.
  func band(_ wave: Int) -> Int {
    vigil ? min(4, wave / 6) : long ? min(3, land.index + act(wave)) : hard ? tier + 1 : tier
  }
  /// Item level of a drop: better rarities and stronger lines on harder roads and later lands.
  func itemLevel(_ wave: Int) -> Int { 10 + 5 * band(wave) + 2 * land.index }
  /// Bosses always drop. Lords, Heroic bosses and late vigil bosses drop epic or better.
  func lootFloor(_ foe: Foe, wave: Int) -> Rarity {
    guard foe == .boss else { return .uncommon }
    return (delve && wave == waves) || hard || (vigil && wave >= 12) || (long && wave >= waves - Tuning.live.march.bossEvery) ? .epic : .rare
  }
  var ending: String {
    if long {
      return [
        "The last toll fades, and the gate still stands. Thornvale sleeps with its lamps lit.",
        "The abbey bell rings out the whole watch. No ash answers it.",
        "The Choir holds its longest note, and nothing below sings back.",
      ][land.index]
    }
    if delve {
      return [
        "Moll’s ledger burns. The road fills with footsteps.",
        "The last ember fades. Ilse draws a breath and lets it go.",
        "The undercroft falls silent. Above you, the bells ring on their own.",
      ][land.index]
    }
    return [
      "Grath opens his fist. A warm bell shard rings out towards the abbey.",
      "A crystal rolls from Vesper’s mould. A child knows the voice inside.",
      "For the first time in a hundred winters, the dead find their way home.",
    ][land.index]
  }
}

/// The intended problem of a wave, shown before it starts.
enum Formation: Equatable {
  case file, rush, packs, column, veil, sky, escort, carrier, boss
  var hint: String {
    switch self {
    case .file: return "Single file • cover the road"
    case .rush: return "Wolf rush • slow them early"
    case .packs: return "Tight packs • blasts and bolts pay"
    case .column: return "Armoured column • blast or pierce golems"
    case .veil: return "Shades • bring Dawn or Hawkeye"
    case .sky: return "Wisps overhead • Ember and Frost can’t reach"
    case .escort: return "Menders in the column • strike them first"
    case .carrier: return "Siege ram • break it early, then catch its wolves"
    case .boss: return ""
    }
  }
}

/// What makes an elite foe of a Long Watch different. Each one asks for a different answer.
enum Trait: String, Codable, CaseIterable {
  case troll, rime, veil, iron
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Trollblood", "Rimebound", "Veiled", "Ironbound"][index] }
  var hint: String {
    [
      "Trollblood • regrows health unless blighted or burning",
      "Rimebound • can’t be chilled, and fire bites deeper",
      "Veiled • hidden like a Shade, bring Dawn or Hawkeye",
      "Ironbound • shrugs off arrows, bolts, barbs and bells unless they pierce",
    ][index]
  }
}

enum Foe: String, Codable, CaseIterable {
  case goblin, wolf, golem, shade, boss, golemling, warden, wisp, mender
  /// A carrier: a slow armoured shell that breaks into four wolves.
  case ram
  var index: Int { Self.allCases.firstIndex(of: self)! }
  // Health, speed, armour, leaks and bounties live in Tuning, so a balance search can vary them.
  var hp: Double { Tuning.live.foes[index].hp }
  /// Points per second. Lanes are shorter and split, so foes walk slower than on the old road.
  var speed: Double { Tuning.live.foes[index].speed }
  var name: String {
    ["Goblin", "Wolf", "Golem", "Shade", "Boss", "Golemling", "Warden", "Wisp", "Mender", "Siege Ram"][index]
  }
  var hint: String {
    [
      "Goblins • Ember can hit a whole pack", "Wolves • use Frost to slow them",
      "Golems • armoured, split in two", "Shades • Dawn and Hawkeye can spot them",
      "Boss • one breach ends the run", "Golemlings • light armour",
      "Wardens • Storm breaks their shields",
      "Wisps • use Archer, Storm or Dawn",
      "Menders • heal allies nearby",
      "Siege rams • crack them early, wolves spill out",
    ][index]
  }
  var leak: Int { Tuning.live.foes[index].leak }
  var art: String {
    switch self {
    case .golemling: return "golem"
    case .wisp: return "wings"
    default: return rawValue
    }
  }
  /// Veiled foes can only be targeted by towers that see them. Pulses and blasts still hit them.
  var veiled: Bool { self == .shade }
  var flies: Bool { self == .wisp }
  /// A Warden's shield, as a share of its health.
  var shield: Double { self == .warden ? 1.1 : 0 }
  /// Bosses and rams shrug off stuns and pushback.
  var heavy: Bool { self == .boss || self == .ram }
  /// Damage taken from arrows.
  var armour: Double { Tuning.live.foes[index].armour }
  var bounty: Int { Tuning.live.foes[index].bounty }
  /// Chance in a thousand to drop gear. A ten-wave road finds three or four items.
  var loot: Int { [5, 5, 12, 8, 1000, 2, 10, 8, 10, 150][index] }
}
