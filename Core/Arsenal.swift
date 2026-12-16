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
      "Fast arrows at one foe. Weak against golems",
      "Lobs blasts that hit a crowd. Fire",
      "Pulses chill around itself. Can stand on water",
      "Lightning hops between foes. Magic",
      "Calls light on the strongest. Sees veiled foes",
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
          Upgrade(name: "Bodkin", perk: "Arrows pierce golem armour and deal 4 more.", cost: 40),
          Upgrade(name: "Hawkeye", perk: "+30% reach. Sees veiled foes.", cost: 90),
          Upgrade(name: "Deadshot", perk: "Every fourth volley always hits for a 6× critical strike.", cost: 210),
        ],
        [
          Upgrade(name: "Twin String", perk: "Looses a second arrow at another foe.", cost: 60),
          Upgrade(name: "Quickdraw", perk: "Shoots 35% faster.", cost: 100),
          Upgrade(name: "Arrowstorm", perk: "Every 7s, rains arrows on the thickest crowd: 45 each.", cost: 220),
        ],
      ]
    case .kiln:
      return [
        [
          Upgrade(name: "Pitch", perk: "Blasts set foes burning: 8 a second for 3s.", cost: 50),
          Upgrade(name: "Wildfire", perk: "Blast radius +40%.", cost: 100),
          Upgrade(name: "Cinderfield", perk: "Blasts leave burning ground for 3s.", cost: 220),
        ],
        [
          Upgrade(name: "Heavy Shot", perk: "+60% damage to golems and bosses.", cost: 60),
          Upgrade(name: "Concussion", perk: "Blasts stun for 0.5s. Not bosses.", cost: 110),
          Upgrade(name: "Meteor", perk: "Every 10s, a meteor hits the strongest foe for 320.", cost: 240),
        ],
      ]
    case .rime:
      return [
        [
          Upgrade(name: "Deep Chill", perk: "Chilled foes move at 35% speed, not 50%.", cost: 45),
          Upgrade(name: "Brittle", perk: "Chilled foes take 20% more damage from everything.", cost: 95),
          Upgrade(name: "Shatter", perk: "Chilled foes under 15% health shatter. Not bosses.", cost: 190),
        ],
        [
          Upgrade(name: "Wide Pulse", perk: "+30% reach.", cost: 50),
          Upgrade(name: "Permafrost", perk: "Chill lasts twice as long and slows bosses fully.", cost: 90),
          Upgrade(name: "Hoarfrost", perk: "Every 8s, freezes everything in reach for 1.5s.", cost: 200),
        ],
      ]
    case .storm:
      return [
        [
          Upgrade(name: "Forked", perk: "Lightning hops to 2 more foes.", cost: 60),
          Upgrade(name: "Arc", perk: "Each hop reaches 220 beyond the last foe, past the tower's reach.", cost: 110),
          Upgrade(name: "Thunderhead", perk: "Every third strike calls a sky bolt: double damage and stun.", cost: 230),
        ],
        [
          Upgrade(name: "Overcharge", perk: "+40% damage.", cost: 65),
          Upgrade(name: "Static", perk: "Struck foes take 15% more damage for 3s.", cost: 100),
          Upgrade(name: "Stormcaller", perk: "Towers within 220 attack 20% faster.", cost: 220),
        ],
      ]
    case .sun:
      return [
        [
          Upgrade(name: "Sunlance", perk: "+60% damage to bosses.", cost: 55),
          Upgrade(name: "Radiance", perk: "Each pillar deals half damage to foes nearby.", cost: 100),
          Upgrade(name: "Solar Flare", perk: "Every 12s, scorches everything in reach for 160.", cost: 230),
        ],
        [
          Upgrade(name: "Inspire", perk: "Towers within 200 attack 15% faster.", cost: 60),
          Upgrade(name: "Revelation", perk: "Towers within 200 see veiled foes and gain 10% reach.", cost: 90),
          Upgrade(name: "Tithe", perk: "+30 gold each wave. Kills in reach pay 1 more.", cost: 180),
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
