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
      "Gloom • tower reach −15%", "Cinders • unchilled enemies regenerate",
      "Dirge • skills recharge 50% slower",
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
      "Beneath the toll pass, Sexton Moll keeps a ledger of every soul who never paid. The ledger is bound in bell-bronze.",
      "The abbey’s reliquary still burns. Cantor Ilse sings the embers back to life whenever the cold lets go of them.",
      "Under the Choir the echo learned to sing alone. Its hymn slows every prayer and spell spoken against it.",
    ][index]
  }
  var story: String {
    [
      "Every dusk the road bells sing the lost home. Now a voice beneath Thornvale calls back. Mara of the Brass Watch has seen the dead paying tolls at the pass.",
      "The briarfolk melted their bell to shelter refugees from the sound. In the ruins, Vesper is casting a new one from the coins of the dead.",
      "The riverborn hear their ancestors in the crystals. Carry the last living note through the Choir and silence the echo that wears their voices.",
    ][index]
  }
}

struct Mission: Codable, Equatable {
  var id = 0
  var vigil = false
  /// Heroic replays of a cleared road. Optional so older saves decode.
  var heroic: Bool?
  var hard: Bool { heroic == true }
  var land: Land { Land.allCases[id % 3] }
  var tier: Int { id / 3 }
  // Missions 9–11 are delves: two bosses, a hostile rule and a guaranteed epic relic.
  var delve: Bool { !vigil && tier == 3 }
  var place: String { delve ? land.delve : land.name }
  var lord: String { delve ? land.lord : land.boss }
  var name: String {
    vigil ? "Endless vigil" : (hard ? "Heroic " : "") + ["Pilgrimage", "Night watch", "Hollow oath", "Delve"][tier]
  }
  var rule: String {
    hard ? land.heroic + " • " + tierRule : tierRule
  }
  private var tierRule: String {
    vigil
      ? "Defend until the gate falls. A boss appears every third wave."
      : [
        "Protect the gate. Recover a bell shard.", "Haste • enemies move 20% faster.",
        "Famine • one less gold per kill.", land.hazard,
      ][tier]
  }
  var waves: Int { vigil ? Int.max : delve ? 7 : 4 + land.index + tier }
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
  /// Menders from the second Night watch. Vigils and delves field all of them.
  var stage: Int { vigil || delve || hard ? 9 : id }
  func isBoss(_ wave: Int) -> Bool {
    vigil ? wave % 3 == 0 : wave == waves || (delve && wave == 4)
  }
  func lineup(_ wave: Int) -> [Foe] {
    let count = min(24, 6 + wave * 2 + min(tier, 2))
    // Shades arrive from the fifth wave, so the first road teaches armour before veils.
    let patterns: [[Foe]] = [
      [.goblin], [.wolf, .goblin, .wolf], [.golem, .goblin, .goblin],
      [.golem, .wolf, .goblin, .wolf], [.shade, .wolf, .shade, .goblin], [.shade, .golem, .wolf],
    ]
    let p = patterns[vigil && wave > 5 ? (wave % 4) + 2 : min(wave - 1, patterns.count - 1)]
    var foes = (0..<count).map { p[$0 % p.count] }
    let warden = stage >= 1 && wave >= 2, wisp = stage >= 2 && wave >= 2, mender = stage >= 4 && wave >= 3
    let doubled = hard ? land : nil
    for k in foes.indices {
      if warden && (doubled == .vale ? k % 3 == 1 : k % 6 == 4) { foes[k] = .warden }
      if wisp && (doubled == .vault ? k % 3 == 2 : k % 5 == 2) { foes[k] = .wisp }
      if mender && (doubled == .abbey ? k % 4 == 3 : k % 8 == 6) { foes[k] = .mender }
    }
    if isBoss(wave) { foes.insert(.boss, at: count / 2) }
    return foes
  }
  var ending: String {
    if delve {
      return [
        "Moll’s ledger burns. Every name in it is free to walk the road home.",
        "The last ember gutters out. Cantor Ilse’s hymn ends on a held, grateful note.",
        "The undercroft falls silent. Somewhere above, the living bells ring on their own.",
      ][land.index]
    }
    return [
      "Grath opens his fist. The toll was a bell shard, still warm. It rings towards the abbey.",
      "Inside Vesper’s mould lies a single crystal. A riverborn child recognises her grandmother’s voice.",
      "The echo falls quiet. For the first time in a hundred winters the dead walk home, and leave the living in peace.",
    ][land.index]
  }
}

enum Foe: String, Codable, CaseIterable {
  case goblin, wolf, golem, shade, boss, golemling, warden, wisp, mender
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var hp: Double { [45, 40, 121, 67, 627, 37, 77, 48, 73][index] }
  /// Points per second. Lanes are shorter and split, so foes walk slower than on the old road.
  var speed: Double { [77, 122, 54, 90, 47, 89, 60, 70, 66][index] }
  var name: String {
    ["Goblin", "Wolf", "Golem", "Shade", "Boss", "Golemling", "Warden", "Wisp", "Mender"][index]
  }
  var hint: String {
    [
      "Goblins • travel in packs", "Wolves • fast runners",
      "Golems • armoured, break into two golemlings", "Shades • veiled, resist magic and fire",
      "Boss • breaks the gate", "Golemlings • lightly armoured",
      "Wardens • bronze shields; lightning shatters them, arrows glance off",
      "Wisps • fly straight to the gate; Ember and Frost can’t reach them",
      "Menders • heal nearby foes; strike them first",
    ][index]
  }
  var leak: Int { [1, 1, 2, 2, 12, 1, 2, 1, 1][index] }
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
  /// Damage taken from arrows.
  var armour: Double { [1, 1, 0.42, 1, 1, 0.7, 1, 1, 1][index] }
  var bounty: Int { [3, 3, 3, 3, 3, 1, 4, 3, 4][index] }
}

enum Hero: String, Codable, CaseIterable {
  case knight, ranger, mage
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Mara", "Orrin", "Nima"][index] }
  var role: String { ["Human • Warden", "Briarfolk • Ranger", "Riverborn • Seer"][index] }
  var spell: String { ["Bellstrike", "Volley", "Stillwater"][index] }
  var effect: String {
    [
      "Stun the road for 2s and deal 30 damage to all enemies.",
      "Strike the front four enemies for 100 each.",
      "Chill the road for 6s and shatter enemies already chilled for 90.",
    ][index]
  }
  // Tier II (rank 3) and tier III (rank 5) of the talent tree. Each is a free, reversible choice.
  var paths: [[(name: String, perk: String)]] {
    [
      [
        [("Bulwark", "Bellstrike stuns for 3.5s."), ("Tithe", "Gain 1 gold per enemy struck.")],
        [
          ("Toll of Ages", "Bellstrike deals 150 more to bosses."),
          ("Resonance", "Bellstrike also chills the road for 4s."),
        ],
      ],
      [
        [("Quickdraw", "Volley recharges 5s sooner."), ("Bounty", "Volley kills pay 3 more gold.")],
        [("Pinning", "Volley targets are stunned for 1.5s."), ("Snare", "Volley targets are chilled for 4s.")],
      ],
      [
        [
          ("Deep Cold", "Towers deal 15% more to chilled enemies."),
          ("Undertow", "Stillwater pushes the road back."),
        ],
        [
          ("Frostbite", "Frost tower chill lasts twice as long."),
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
      ["Bellstrike repairs 2 gate health.", "Double Bellstrike damage."],
      ["Volley deals double damage to bosses.", "Volley hits every enemy for 65."],
      ["Stillwater freezes for 3s.", "Stillwater always shatters."],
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
      "All towers gain 12% reach.", "Ember blasts reach 50% farther.",
      "Arrows deal 60% more damage to chilled targets.", "Dawn deals double damage to bosses.",
      "Storm jumps to two extra enemies.", "Skills recharge 5s sooner.",
      "Ember blasts chill for 1.5s.", "Towers sell for their full price.",
      "Storm lightning stuns for 0.4s.", "Arrows ignore armour and burn for 2s.",
      "Dawn strikes a second enemy.", "Casting a skill grants 15 gold.",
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
