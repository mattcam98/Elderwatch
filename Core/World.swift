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
     "Silent choir • no hero skills, Wisps doubled"][index]
  }
  var loot: [Relic] { [[.lantern, .ossuary], [.censer, .brand], [.fork, .shard]][index] }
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
  var land: Land { Land.allCases[id % 3] }
  var tier: Int { id / 3 }
  // Missions 9–11 are delves: two bosses, a hostile rule and a guaranteed epic relic.
  var delve: Bool { !vigil && tier == 3 }
  var place: String { delve ? land.delve : land.name }
  var lord: String { delve ? land.lord : land.boss }
  var name: String {
    sandbox ? "Training yard" : vigil ? "Endless vigil" : (hard ? "Heroic " : "") + ["Pilgrimage", "Night watch", "Hollow oath", "Delve"][tier]
  }
  var rule: String {
    hard ? land.heroic + " • " + tierRule : tierRule
  }
  private var tierRule: String {
    sandbox
      ? "Free gold • no hearts lost • every foe"
      : vigil
      ? "Hold the gate. Boss every 3 waves."
      : [
        "Guard the gate for a bell shard.", "Haste • foes move 20% faster.",
        "Famine • −1 gold per kill.", land.hazard,
      ][tier]
  }
  /// Long enough that a path finished mid-run still fights for half the road.
  var waves: Int { vigil ? Int.max : delve ? 12 : 8 + land.index + tier * 2 }
  // Each delve's hazard carries part of its difficulty, so health is set per delve.
  var hpScale: Double {
    // Night watch carries its difficulty in haste, so its health matches the Pilgrimage.
    (delve
      ? [1.2, 1.5, 1.5][land.index]
      : 1.2 + Double(land.index) * 0.1 + (tier == 2 ? 0.12 : 0))
      // Silent choir removes the hero and doubles fliers, so scale its health more gently.
      * (hard ? (land == .vault ? 1.08 : 1.2) : 1)
  }
  /// New foes arrive in campaign order: Wardens on the second road, Wisps on the third,
  /// rams from the second Night watch and Menders from the fifth road. Vigils and delves field all of them.
  var stage: Int { vigil || delve || hard ? 9 : id }
  func isBoss(_ wave: Int) -> Bool {
    vigil ? wave % 3 == 0 : wave == waves || (delve && wave == 6)
  }
  /// Two packs per wave. Keep the endless road bounded even after hundreds of waves.
  func waveSize(_ wave: Int) -> Int {
    min(vigil ? 24 : 32, 12 + min(wave, 10) * 4 + min(tier, 2)) - (formation(wave) == .carrier ? 6 : 0)
  }
  func totalArrivals(_ wave: Int) -> Int { waveSize(wave) + (isBoss(wave) ? 1 : 0) }
  func secondPack(_ wave: Int) -> Int { totalArrivals(wave) - waveSize(wave) / 2 }

  func spawnHealth(_ kind: Foe, wave: Int) -> Double {
    // Income is roughly flat per wave while upgrades compound, so health grows with a gentle
    // square term. The first road keeps a softer curve. Tuned with Tests/Balance.swift.
    let w = Double(wave - 1)
    let density = hard ? 0.92 : delve ? 0.90 : 1
    return kind.hp * density * hpScale * (1 + w * 0.10 + w * w * (id == 0 ? 0.008 : 0.013))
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
  var ending: String {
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

enum Foe: String, Codable, CaseIterable {
  case goblin, wolf, golem, shade, boss, golemling, warden, wisp, mender
  /// A carrier: a slow armoured shell that breaks into four wolves.
  case ram
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var hp: Double { [45, 40, 121, 67, 627, 37, 77, 48, 73, 420][index] }
  /// Points per second. Lanes are shorter and split, so foes walk slower than on the old road.
  var speed: Double { [77, 122, 54, 90, 47, 89, 60, 70, 66, 40][index] }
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
  var leak: Int { [1, 1, 2, 2, 12, 1, 2, 1, 1, 6][index] }
  var art: String {
    switch self {
    case .golemling: return "golem"
    case .warden: return "bronze"
    case .mender: return "herbalist"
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
  var armour: Double { [1, 1, 0.42, 1, 1, 0.7, 1, 1, 1, 0.42][index] }
  var bounty: Int { [3, 3, 3, 3, 3, 1, 4, 3, 4, 10][index] }
}

enum Hero: String, Codable, CaseIterable {
  case knight, ranger, mage
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Mara", "Orrin", "Nima"][index] }
  var role: String { ["Human • Warden", "Briarfolk • Ranger", "Riverborn • Seer"][index] }
  var spell: String { ["Bellstrike", "Volley", "Stillwater"][index] }
  var effect: String {
    [
      "Deal 30 to all foes and stun for 2s. Bosses and rams resist stuns.",
      "Hit the first 4 foes for 100 each.",
      "Chill foes for 6s. Deal 90 to those already chilled.",
    ][index]
  }
  // Tier II (rank 3) and tier III (rank 5) of the talent tree. Each is a free, reversible choice.
  var paths: [[(name: String, perk: String)]] {
    [
      [
        [("Bulwark", "Bellstrike stuns for 3.5s."), ("Tithe", "+1 gold per foe struck.")],
        [
          ("Toll of Ages", "Bellstrike deals 150 more to bosses."),
          ("Resonance", "Bellstrike chills foes for 4s."),
        ],
      ],
      [
        [("Quickdraw", "Volley recharges 5s sooner."), ("Bounty", "Volley kills pay 3 more gold.")],
        [("Pinning", "Volley targets are stunned for 1.5s."), ("Snare", "Volley targets are chilled for 4s.")],
      ],
      [
        [
          ("Deep Cold", "Towers deal 15% more to chilled foes."),
          ("Undertow", "Stillwater pushes foes back."),
        ],
        [
          ("Frostbite", "Frost doubles chill duration."),
          ("Wellspring", "Stillwater recharges 4s sooner."),
        ],
      ],
    ][index]
  }
  var talents: [String] {
    [["Shelter", "Resound"], ["Deadeye", "Fletching"], ["Winter", "Thaw"]][index]
  }
  var perks: [String] {
    [
      ["Bellstrike restores 2 hearts.", "Double Bellstrike damage."],
      ["Volley deals double damage to bosses.", "Volley hits every foe for 65."],
      ["Stillwater freezes for 3s.", "Stillwater hits all foes for 90."],
    ][index]
  }
}

enum Relic: String, CaseIterable, Codable {
  case compass, resin, prism, crown, feather, echo
  case lantern, ossuary, censer, brand, fork, shard
  var index: Int { Self.allCases.firstIndex(of: self)! }
  /// Epic relics only drop in delves and cannot be forged.
  var epic: Bool { index >= 6 }
  var name: String {
    [
      "Brass Compass", "Pitch Ring", "Rime Prism", "Sun Crown", "Gale Feather", "Quiet Bell",
      "Sexton’s Lantern", "Ossuary Charm", "Ashen Censer", "Prior’s Brand", "Tuning Fork",
      "Choir Shard",
    ][index]
  }
  var perk: String {
    [
      "All towers gain 12% range.", "Ember blast radius +50%.",
      "Arrows deal +60% to chilled foes.", "Dawn deals double damage to bosses.",
      "Storm jumps to 2 extra foes.", "Skills recharge 5s sooner.",
      "Ember blasts chill for 1.5s.", "Sell towers for full price.",
      "Storm lightning stuns for 0.4s.", "Arrows ignore armour and burn for 2s.",
      "Dawn strikes a second foe.", "+15 gold per cast.",
    ][index]
  }
  var symbol: String {
    [
      "safari.fill", "flame.fill", "snowflake", "crown.fill", "wind", "bell.fill",
      "moon.stars.fill", "seal.fill", "bolt.fill", "shield.fill", "tuningfork", "diamond.fill",
    ][index]
  }
  var cost: Int { epic ? 0 : [0, 14, 20, 24, 28, 40][index] }
}
