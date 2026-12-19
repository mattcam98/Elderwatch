import Foundation

struct Upgrade {
  let name: String
  let perk: String
  let cost: Int
}

enum Tower: String, Codable, CaseIterable {
  case archer, kiln, rime, storm, sun
  /// Unlocked on the Night watch roads: Thornvale, Cinder Abbey, then the Deep Choir.
  case thorn, ballista, belfry
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Archer", "Ember", "Frost", "Storm", "Dawn", "Thorn", "Ballista", "Belfry"][index] }
  // Costs and combat numbers live in Tuning, so a balance search can vary them.
  var cost: Int { Tuning.live.towers[index].cost }
  var range: Double { Tuning.live.towers[index].range }
  var delay: Double { Tuning.live.towers[index].delay }
  var damage: Double { Tuning.live.towers[index].damage }
  /// Seconds a shot spends in the air. The field animates it over the same time, so blows land on contact.
  func flight(_ from: Point, _ to: Point) -> Double {
    switch self {
    case .archer: from.distance(to) / 1900
    case .thorn: from.distance(to) / 1500
    case .ballista: from.distance(to) / 2600
    case .kiln: 0.34
    default: 0
    }
  }
  /// Percentages apply to each direct target of the basic attack.
  var hitChance: Int { Tuning.live.towers[index].hit }
  var critChance: Int { Tuning.live.towers[index].crit }
  /// Frost and the Belfry pulse around themselves and never aim.
  var aims: Bool { self != .rime && self != .belfry }
  /// Road it unlocks on, for towers that start locked.
  var unlock: Int? { [nil, nil, nil, 0, 1, 3, 4, 5][index] }
  var hint: String {
    [
      "Fast shots. Weak against armour.",
      "Blasts groups on the ground.",
      "Slows nearby foes. Builds on water.",
      "Lightning jumps between foes.",
      "Reveals and sears hidden foes.",
      "Blight stacks and stops healing.",
      "Bolts pierce every foe in a line.",
      "Tolls knock foes back and reach hidden Shades.",
    ][index]
  }
  /// What the tower is for, in a few words.
  var role: String {
    [
      "Single target", "Ground area", "Control", "Chains", "Support",
      "Damage over time", "Line damage", "Control and support",
    ][index]
  }
  var pathNames: [String] {
    [["Marksman", "Volley"], ["Pyre", "Siege"], ["Rime", "Glacier"], ["Tempest", "Conduit"],
     ["Judgement", "Beacon"], ["Blight", "Briar"], ["Piercer", "Winch"], ["Carillon", "Knell"]][index]
  }
  /// Two paths of three ranks. Only one path may go beyond rank 1.
  var upgrades: [[Upgrade]] { Self.priced[index] }
  /// Every tower's upgrades at the costs in force.
  nonisolated(unsafe) static var priced = price()
  static func price() -> [[[Upgrade]]] {
    allCases.map { t in
      let costs = Tuning.live.towers[t.index].upgrades
      return t.sheet.enumerated().map { path, ranks in
        ranks.enumerated().map { rank, u in Upgrade(name: u.name, perk: u.perk, cost: costs[path][rank]) }
      }
    }
  }
  /// Names, perks and the costs the game ships with.
  var sheet: [[Upgrade]] {
    switch self {
    case .archer:
      return [
        [
          Upgrade(name: "Bodkin", perk: "+4 damage. Arrows pierce armour.", cost: 40),
          Upgrade(name: "Hawkeye", perk: "+30% range. Spots Shades.", cost: 90),
          Upgrade(name: "Deadshot", perk: "Every 4th volley hits for 6× damage.", cost: 210),
        ],
        [
          Upgrade(name: "Twin String", perk: "Fires at a second target.", cost: 60),
          Upgrade(name: "Quickdraw", perk: "35% less time between shots.", cost: 100),
          Upgrade(name: "Arrowstorm", perk: "Every 7s, rain arrows on a group for 60 each.", cost: 220),
        ],
      ]
    case .kiln:
      return [
        [
          Upgrade(name: "Pitch", perk: "Burns for 8 damage per second for 3s.", cost: 50),
          Upgrade(name: "Wildfire", perk: "+40% blast radius.", cost: 100),
          Upgrade(name: "Cinderfield", perk: "Leaves fire for 3s. Deals 24 per second.", cost: 220),
        ],
        [
          Upgrade(name: "Heavy Shot", perk: "+60% damage to golems, rams and bosses.", cost: 60),
          Upgrade(name: "Concussion", perk: "Stuns for 0.35s. Bosses and rams resist.", cost: 110),
          Upgrade(name: "Meteor", perk: "Every 10s, hit the strongest foe for 320.", cost: 240),
        ],
      ]
    case .rime:
      return [
        [
          Upgrade(name: "Deep Chill", perk: "Slows foes by 65% instead of 50%.", cost: 45),
          Upgrade(name: "Brittle", perk: "Chilled foes take 20% more damage.", cost: 95),
          Upgrade(name: "Shatter", perk: "Shatters chilled foes below 15% HP. Spares bosses and rams.", cost: 190),
        ],
        [
          Upgrade(name: "Wide Pulse", perk: "+30% range.", cost: 50),
          Upgrade(name: "Permafrost", perk: "Chill lasts twice as long. Full slow on bosses.", cost: 90),
          Upgrade(name: "Hoarfrost", perk: "Every 8s, freeze nearby foes for 1.5s.", cost: 200),
        ],
      ]
    case .storm:
      return [
        [
          Upgrade(name: "Forked", perk: "Lightning hits up to 2 more foes.", cost: 60),
          Upgrade(name: "Arc", perk: "Jumps up to 220 beyond the last target.", cost: 110),
          Upgrade(name: "Thunderhead", perk: "Every 3rd bolt stuns and hits three times as hard.", cost: 230),
        ],
        [
          Upgrade(name: "Overcharge", perk: "+50% damage.", cost: 65),
          Upgrade(name: "Static", perk: "Targets take 15% more damage for 3s.", cost: 100),
          Upgrade(name: "Stormcaller", perk: "Towers within 220 fire 20% faster.", cost: 220),
        ],
      ]
    case .sun:
      return [
        [
          Upgrade(name: "Sunlance", perk: "+60% damage to bosses.", cost: 55),
          Upgrade(name: "Radiance", perk: "Nearby foes take half the base damage.", cost: 100),
          Upgrade(name: "Solar Flare", perk: "Every 12s, sear nearby foes for 160.", cost: 230),
        ],
        [
          Upgrade(name: "Inspire", perk: "Towers within 200 fire 15% faster.", cost: 60),
          Upgrade(name: "Revelation", perk: "Within 200, towers spot Shades and gain 10% range.", cost: 90),
          Upgrade(name: "Tithe", perk: "+40 gold between waves. +1 per nearby kill.", cost: 180),
        ],
      ]
    case .thorn:
      return [
        [
          Upgrade(name: "Virulence", perk: "Hits add 2 blight, up to 5.", cost: 50),
          Upgrade(name: "Rot", perk: "Blighted foes take 30% more damage.", cost: 100),
          Upgrade(name: "Withering", perk: "Blighted foes burst on death and fully blight foes nearby.", cost: 210),
        ],
        [
          Upgrade(name: "Snaring Vines", perk: "Hits slow foes by 25% for 1.5s.", cost: 45),
          Upgrade(name: "Thornfield", perk: "Every 3rd shot seeds thorns that blight for 3s.", cost: 100),
          Upgrade(name: "Strangleroot", perk: "Every 9s, root the 3 strongest foes for 2s.", cost: 220),
        ],
      ]
    case .ballista:
      return [
        [
          Upgrade(name: "Iron Heads", perk: "+14 damage.", cost: 60),
          Upgrade(name: "Skewer", perk: "Pins the first foe hit for 0.8s. Bosses and rams resist.", cost: 110),
          Upgrade(name: "Lance", perk: "Every 4th bolt deals triple damage and knocks foes back.", cost: 240),
        ],
        [
          Upgrade(name: "Windlass", perk: "30% less time between bolts.", cost: 70),
          Upgrade(name: "Twin Rails", perk: "Fires a second bolt at another foe.", cost: 120),
          Upgrade(name: "Barrage", perk: "Every 8s, fire 5 bolts in a fan.", cost: 230),
        ],
      ]
    case .belfry:
      return [
        [
          Upgrade(name: "Resonance", perk: "Tolled foes take 15% more damage for 2s.", cost: 55),
          Upgrade(name: "Vespers", perk: "Towers within 220 gain +10% crit chance.", cost: 110),
          Upgrade(name: "Grand Peal", perk: "Every 12s, toll every foe for 40 and knock them back.", cost: 240),
        ],
        [
          Upgrade(name: "Heavy Clapper", perk: "+6 damage. Knocks foes 60% farther.", cost: 50),
          Upgrade(name: "Dirge", perk: "Tolled foes are 25% slower for 2s.", cost: 100),
          Upgrade(name: "Requiem", perk: "Every 3rd toll stuns for 1s. Bosses and rams resist.", cost: 210),
        ],
      ]
    }
  }
}

enum Aim: Int, Codable, CaseIterable {
  case first, last, strong, close
  /// The foe with the least health left: finish the wounded before they reach a Mender.
  case weak
  var name: String { ["First", "Last", "Strong", "Close", "Weak"][rawValue] }
}

enum AttackResult: Equatable {
  case miss, hit, critical, deadshot

  static let criticalPercent = 150
  var critical: Bool { self == .critical || self == .deadshot }
  var multiplier: Double {
    switch self {
    case .miss: return 0
    case .hit: return 1
    case .critical: return Double(Self.criticalPercent) / 100
    case .deadshot: return 6
    }
  }
}

struct Fort: Codable {
  /// Legal builds in tower sheet order, left to right then top to bottom.
  static let rankPairs = [[0,0],[1,0],[2,0],[3,0], [1,1],[0,1],[0,2],[0,3], [2,1],[3,1],[1,2],[1,3]]
  var kind: Tower
  var at: Point
  var ranks = [0, 0]
  var aim: Aim
  var timer = 0.0
  var ability = 4.0
  var shots = 0
  /// Cooldown for a socketed rune's ability.
  var charge = 5.0
  var spent: Int
  /// A tower's own number in this watch, so kills credit the right tower. Optional so older saves decode.
  var tag: Int?
  /// Foes this tower has felled. Kills promote it. Optional so older saves decode.
  var slain: Int?
  var kills: Int { slain ?? 0 }
  /// Raised by the Elder rite in a Long Watch. Optional so older saves decode.
  var elder: Bool?
  var isElder: Bool { elder == true }
  /// Kills for Veteran, Elite and Legend.
  static let promotions = [20, 60, 150]
  static let titles = ["Recruit", "Veteran", "Elite", "Legend"]
  /// Stars earned by kills, 0 to 3.
  var stars: Int { Self.promotions.filter { kills >= $0 }.count }
  var title: String { Self.titles[stars] }
  /// Veterans aim truer: each star adds crit chance. A Legend's kills sing the Bellsong twice over.
  var veteranCrit: Int { [0, 2, 4, 6][stars] }
  /// Kills still needed for the next star, if any.
  var nextPromotion: Int? { stars < 3 ? Self.promotions[stars] - kills : nil }
  init(kind: Tower, at: Point) {
    self.kind = kind
    self.at = at
    aim = kind == .sun || kind == .thorn ? .strong : .first
    spent = kind.cost
  }
  func has(_ path: Int, _ rank: Int) -> Bool { ranks[path] >= rank }
  /// The next rank on a path, if the one-deep-path rule and the rank cap allow it.
  func next(_ path: Int) -> Upgrade? {
    let r = ranks[path]
    guard r < 3, r == 0 || ranks[1 - path] <= 1 else { return nil }
    return kind.upgrades[path][r]
  }
  var level: Int { ranks[0] + ranks[1] }
  /// Buying the next rank here caps the other path at rank 1 for good.
  func locks(_ path: Int) -> Bool { next(path) != nil && ranks[path] == 1 }
  var critChance: Int { kind.critChance + level }
  /// Ballista lances fire on every 4th bolt, counted after the volley.
  var lanceReady: Bool { kind == .ballista && has(0, 3) && shots % 4 == 3 }

  var deadshotReady: Bool { kind == .archer && has(0, 3) && shots % 4 == 3 }

  /// Each of the 10,000 equally likely rolls encodes a hit percentile and a crit percentile.
  /// shots counts completed volleys here, before the next tower attack starts.
  /// bonus adds crit chance from nearby Vespers.
  func result(roll: Int, bonus: Int = 0) -> AttackResult {
    if deadshotReady { return .deadshot }
    guard roll / 100 < kind.hitChance else { return .miss }
    return roll % 100 < critChance + bonus ? .critical : .hit
  }
}
