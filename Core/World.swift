import Foundation

struct Point: Codable, Equatable {
  var x, y: Double
  init(_ x: Double, _ y: Double) {
    self.x = x
    self.y = y
  }
  func distance(_ p: Point) -> Double { hypot(x - p.x, y - p.y) }
}

// Map coordinates are pixels measured from the top left of each painting.
struct Road {
  let points: [Point]
  let sites: [Point]
  let lengths: [Double]
  var length: Double { lengths.last! }
  init(_ path: [Double], _ sites: [Double]) {
    func pairs(_ p: [Double]) -> [Point] {
      stride(from: 0, to: p.count, by: 2).map { Point(p[$0], p[$0 + 1]) }
    }
    let p = pairs(path)
    self.points = p
    self.sites = pairs(sites)
    var cumulative = [0.0]
    for (a, b) in zip(p, p.dropFirst()) { cumulative.append(cumulative.last! + a.distance(b)) }
    lengths = cumulative
  }
  func at(_ distance: Double) -> Point {
    let d = min(length, max(0, distance))
    let i = lengths.firstIndex { $0 >= d } ?? lengths.count - 1
    if i == 0 { return points[0] }
    let a = points[i - 1]
    let b = points[i]
    let t = (d - lengths[i - 1]) / (lengths[i] - lengths[i - 1])
    return Point(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
  }
}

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
  var road: Road { Self.roads[index] }
  static let roads = [
    Road(
      [
        126, 140, 147, 198, 200, 238, 285, 258, 380, 252, 557, 219, 721, 191, 819, 191, 893, 214,
        940, 258, 960, 312, 948, 366, 911, 410, 850, 449, 759, 480, 665, 494, 530, 492, 392, 485,
        292, 497, 211, 520, 148, 562, 110, 616, 104, 660, 130, 710, 182, 755, 249, 783, 355, 797,
        485, 796, 672, 780, 773, 787, 845, 811, 909, 854, 940, 910, 940, 962, 910, 1004, 864, 1039,
        782, 1062, 644, 1065, 558, 1091, 505, 1135, 493, 1181, 503, 1245,
      ],
      [372, 390, 592, 370, 797, 344, 268, 654, 494, 646, 454, 944, 717, 932, 318, 1096, 684, 1195]),
    Road(
      [
        963, 122, 938, 211, 892, 242, 816, 266, 693, 272, 477, 278, 328, 295, 231, 324, 169, 375,
        144, 431, 157, 470, 213, 518, 303, 546, 451, 555, 655, 548, 785, 564, 878, 596, 936, 640,
        961, 691, 950, 740, 907, 783, 830, 815, 724, 831, 554, 830, 385, 830, 259, 850, 166, 889,
        117, 936, 108, 990, 130, 1031, 189, 1066, 286, 1095, 425, 1111, 512, 1139, 563, 1186, 592,
        1245, 593, 1351,
      ],
      [311, 454, 523, 422, 728, 396, 406, 706, 649, 705, 827, 722, 277, 995, 487, 987, 704, 1040]),
    Road(
      [
        543, 99, 556, 188, 590, 225, 658, 249, 822, 269, 902, 300, 946, 344, 958, 393, 936, 435,
        883, 475, 809, 499, 705, 514, 450, 506, 325, 517, 231, 542, 158, 580, 114, 630, 99, 687,
        117, 751, 183, 801, 264, 828, 388, 842, 631, 845, 746, 858, 842, 895, 914, 940, 950, 997,
        946, 1056, 901, 1108, 816, 1140, 716, 1157, 432, 1157, 318, 1174, 239, 1207, 163, 1264,
      ],
      [438, 369, 617, 396, 798, 410, 292, 715, 485, 670, 631, 731, 343, 1021, 553, 1010, 771, 1026]),
  ]
}

struct Mission: Codable, Equatable {
  var id = 0
  var vigil = false
  var land: Land { Land.allCases[id % 3] }
  var tier: Int { id / 3 }
  // Missions 9–11 are delves: two bosses, a hostile rule and a guaranteed epic relic.
  var delve: Bool { !vigil && tier == 3 }
  var place: String { delve ? land.delve : land.name }
  var lord: String { delve ? land.lord : land.boss }
  var name: String {
    vigil ? "Endless vigil" : ["Pilgrimage", "Night watch", "Hollow oath", "Delve"][tier]
  }
  var rule: String {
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
    delve ? [1.3, 1.4, 1.25][land.index] : 1 + Double(land.index) * 0.10 + Double(tier) * 0.07
  }
  func isBoss(_ wave: Int) -> Bool {
    vigil ? wave % 3 == 0 : wave == waves || (delve && wave == 4)
  }
  func lineup(_ wave: Int) -> [Foe] {
    let count = min(24, 6 + wave * 2 + min(tier, 2))
    let patterns: [[Foe]] = [
      [.goblin], [.wolf, .goblin, .wolf], [.golem, .goblin, .goblin],
      [.shade, .wolf, .shade], [.golem, .wolf, .goblin, .shade], [.shade, .golem, .wolf],
    ]
    let p = patterns[vigil && wave > 5 ? (wave % 4) + 2 : min(wave - 1, patterns.count - 1)]
    var foes = (0..<count).map { p[$0 % p.count] }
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
  case goblin, wolf, golem, shade, boss
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var hp: Double { [48, 42, 155, 72, 670][index] }
  var speed: Double { [128, 206, 94, 152, 79][index] }
  var hint: String {
    [
      "Goblins • travel in packs", "Wolves • fast runners", "Golems • resist arrows",
      "Shades • resist magic", "Boss • breaks the gate",
    ][index]
  }
  var leak: Int { [1, 1, 2, 2, 12][index] }
}

enum Tower: String, Codable, CaseIterable {
  case archer, kiln, rime, storm, sun
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Archer", "Ember", "Frost", "Storm", "Dawn"][index] }
  var cost: Int { [45, 65, 50, 75, 60][index] }
  var range: Double { [310, 246, 250, 265, 330][index] }
  var delay: Double { [0.52, 1.58, 1.08, 1.26, 1.75][index] }
  var damage: Double { [12, 26, 10, 19, 32][index] }
  /// Signature upgrade: one per tower, bought after its first specialisation.
  var signature: (name: String, short: String, perk: String) {
    [
      ("Pierce", "+1 target", "Each arrow also strikes the next enemy in reach."),
      ("Wildfire", "+8 per foe", "Blasts deal 8 more per extra enemy, up to 24."),
      ("Shatter", "Execute", "Chilled non-bosses under 15% health shatter."),
      ("Arc", "Wide chain", "Lightning jumps to 2 more foes near its target."),
      ("Radiance", "Splash", "Hits deal half damage to enemies nearby."),
    ][index]
  }
  static let signatureCost = 80
  var hint: String {
    [
      "Rapid arrows pierce shades", "Blasts a cluster for fire damage",
      "Chills enemies to half speed", "Lightning jumps to two more foes",
      "Hunts the strongest. Ignores armour",
    ][index]
  }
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
      "Storm lightning stuns for 0.4s.", "Arrows ignore golem armour.",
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
