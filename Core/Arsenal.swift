import Foundation

struct Upgrade {
  let name: String
  let perk: String
  let cost: Int
}

enum Tower: String, Codable, CaseIterable {
  case archer, kiln, rime, storm, sun
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Archer", "Ember", "Frost", "Storm", "Dawn"][index] }
  var cost: Int { [45, 65, 55, 75, 70][index] }
  var range: Double { [290, 250, 205, 265, 320][index] }
  var delay: Double { [0.55, 1.6, 1.25, 1.3, 1.75][index] }
  var damage: Double { [12, 26, 7, 19, 32][index] }
  /// Percentages apply to each direct target of the basic attack.
  var hitChance: Int { [96, 100, 100, 100, 98][index] }
  var critChance: Int { [8, 8, 5, 7, 10][index] }
  /// Frost pulses around itself and never aims.
  var aims: Bool { self != .rime }
  var hint: String {
    [
      "Fast shots. Weak against armour.",
      "Blasts groups on the ground.",
      "Slows nearby foes. Builds on water.",
      "Lightning jumps between foes.",
      "Reveals and sears hidden foes.",
    ][index]
  }
  var pathNames: [String] {
    [["Marksman", "Volley"], ["Pyre", "Siege"], ["Rime", "Glacier"], ["Tempest", "Conduit"],
     ["Judgement", "Beacon"]][index]
  }
  /// Two paths of three ranks. Only one path may go beyond rank 1.
  var upgrades: [[Upgrade]] {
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
          Upgrade(name: "Arrowstorm", perk: "Every 7s, rain arrows on a group for 45 each.", cost: 220),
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
          Upgrade(name: "Heavy Shot", perk: "+60% damage to golems and bosses.", cost: 60),
          Upgrade(name: "Concussion", perk: "Stuns for 0.5s. Bosses resist.", cost: 110),
          Upgrade(name: "Meteor", perk: "Every 10s, hit the strongest foe for 320.", cost: 240),
        ],
      ]
    case .rime:
      return [
        [
          Upgrade(name: "Deep Chill", perk: "Slows foes by 65% instead of 50%.", cost: 45),
          Upgrade(name: "Brittle", perk: "Chilled foes take 20% more damage.", cost: 95),
          Upgrade(name: "Shatter", perk: "Shatters chilled foes below 15% HP. Spares bosses.", cost: 190),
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
          Upgrade(name: "Thunderhead", perk: "Every 3rd bolt stuns and hits twice as hard.", cost: 230),
        ],
        [
          Upgrade(name: "Overcharge", perk: "+40% damage.", cost: 65),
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
          Upgrade(name: "Tithe", perk: "+30 gold between waves. +1 per nearby kill.", cost: 180),
        ],
      ]
    }
  }
}

enum Aim: Int, Codable, CaseIterable {
  case first, last, strong, close
  var name: String { ["First", "Last", "Strong", "Close"][rawValue] }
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
  init(kind: Tower, at: Point) {
    self.kind = kind
    self.at = at
    aim = kind == .sun ? .strong : .first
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
  var critChance: Int { kind.critChance + level }

  var deadshotReady: Bool { kind == .archer && has(0, 3) && shots % 4 == 3 }

  /// Each of the 10,000 equally likely rolls encodes a hit percentile and a crit percentile.
  /// shots counts completed volleys here, before the next tower attack starts.
  func result(roll: Int) -> AttackResult {
    if deadshotReady { return .deadshot }
    guard roll / 100 < kind.hitChance else { return .miss }
    return roll % 100 < critChance ? .critical : .hit
  }
}
