import Foundation

/// Uncommon sits below zero so rune rarities, stored as 0–2 in older saves, keep their meaning.
enum Rarity: Int, Codable, CaseIterable, Comparable {
  case uncommon = -1, rare, epic, legendary
  var name: String { ["Uncommon", "Rare", "Epic", "Legendary"][rawValue + 1] }
  static func < (a: Rarity, b: Rarity) -> Bool { a.rawValue < b.rawValue }
}

/// Runes socket into a tower type and change how every tower of that type fights.
/// They are found, never bought, and each is unique.
enum Rune: String, Codable, CaseIterable {
  case ricochet, seeker, galeheart
  case pitch, twin, phoenix
  case glacial, shackle, crown
  case coil, field, skyforge
  case glass, halo, dawnbreaker
  case nettle, wildgrowth, heartwood
  case rails, chainshot, skypiercer
  case bronze, sanctus, elderbell

  var index: Int { Self.allCases.firstIndex(of: self)! }
  var tower: Tower { Tower.allCases[index / 3] }
  var rarity: Rarity { Rarity(rawValue: index % 3)! }
  var name: String {
    [
      "Ricochet Fletching", "Seeker’s Mark", "Galeheart Quiver",
      "Searing Pitch", "Twin Comet", "Phoenix Cinder",
      "Glacial Heart", "Rimeshackle", "Winter’s Crown",
      "Copper Coil", "Static Field", "Skyforge Rod",
      "Morning Glass", "Halo of Mercy", "Dawnbreaker",
      "Nettle Sap", "Wildgrowth Seed", "Heartwood Briar",
      "Tempered Rails", "Chainshot", "Skypiercer Bolt",
      "Bronze Tongue", "Sanctus Bell", "The Elder Bell",
    ][index]
  }
  var perk: String {
    [
      "Arrows bounce to a second foe for 35% damage.",
      "Every 6th volley sears the main target for 3s. Arrows pierce its armour.",
      "All Archers share a lance every 8s. It deals 50 in a line and pushes back all but bosses and rams.",
      "Ember blasts burn for 12 damage per second.",
      "A second blast hits a separate group for 60% damage.",
      "Burning foes explode on death and ignite nearby foes.",
      "Frost range +15%.",
      "Every 3rd pulse roots foes for 0.7s. Bosses and rams resist.",
      "Every 9s, a blizzard chills and damages a group for 4s.",
      "Lightning jumps once more and 15% farther.",
      "Bolts leave a field for 2s. It shocks and deals 20 damage per second.",
      "Every 5th bolt deals triple damage to its target and jumps to nearby shocked foes.",
      "Dawn range +10%. Sear lasts 5s.",
      "Dawn kills restore 1 heart, up to 3 per run.",
      "Every 11s, a beam strikes the strongest foe and deals 110 to everyone in its path.",
      "Blight lasts 2s longer.",
      "Each hit also blights the nearest other foe.",
      "Every 10s, thorns erupt under the largest group: 3 blight and a 1s root.",
      "Ballista range +15%.",
      "Bolts knock foes back. Bosses and rams resist.",
      "Every 12s, a bolt crosses the field through the strongest foe for 160 and pins all it hits.",
      "Toll radius +15%.",
      "Tolls sear foes for 2s.",
      "Every 10s, the gate bell rings: foes near the gate are knocked far back.",
    ][index]
  }
  var symbol: String {
    [
      "arrow.triangle.branch", "scope", "wind",
      "flame", "sparkles", "bird.fill",
      "snowflake.circle", "link", "snowflake",
      "bolt.horizontal", "bolt.circle", "cloud.bolt.fill",
      "sun.min", "heart.circle", "sun.max.fill",
      "drop.fill", "leaf.fill", "tree.fill",
      "arrow.right", "link.circle", "arrow.up.right",
      "bell", "bell.badge", "bell.fill",
    ][index]
  }
}

/// Watch levels. Early levels are quick; later ones mark the long road.
enum Level {
  static let thresholds = [0, 25, 50, 75, 100, 140, 185, 235, 290, 350, 410, 475, 545, 615, 690]
  static var cap: Int { thresholds.count }
  static func of(_ renown: Int) -> Int { (thresholds.lastIndex { renown >= $0 } ?? 0) + 1 }
  static let sockets = [2, 6, 9, 12, 15]
  /// What each level opens. Most unlocks are options rather than raw power.
  static func unlocks(_ level: Int) -> [String] {
    switch level {
    case 2: return ["Helm slot", "Rune socket I"]
    case 3: return ["Gloves slot", "+5 starting gold"]
    case 4: return ["Heroic roads", "+5 starting gold"]
    case 5: return ["Mantle slot", "+5 starting gold"]
    case 6: return ["Rune socket II"]
    case 7: return ["Second charm slot"]
    case 8: return ["+5 starting gold", "Double legendary chance"]
    case 9: return ["Rune socket III"]
    case 10: return ["Heroic wins guarantee a find, epic or better if available"]
    case 11: return ["+5 starting gold"]
    case 12: return ["Rune socket IV"]
    case 13: return ["Rune dust doubles"]
    case 14: return ["+5 starting gold"]
    case 15: return ["Rune socket V", "Title • Elder of the Watch"]
    default: return []
    }
  }
}

enum Reaction: String, Codable, CaseIterable {
  case thermal, superconduct, overload, pinpoint
  var name: String { ["Thermal Shock", "Superconduct", "Overload", "Pinpoint"][index] }
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var recipe: String {
    [
      "Ember + Frost • Chill a burning foe or ignite a chilled one for a burst of steam.",
      "Storm + Frost • Hit chilled foes with lightning to make nearby foes brittle for 3s.",
      "Storm + Ember • Lightning and fire deal 30 damage and knock back nearby ground troops.",
      "Dawn + Archer • Arrows deal +30% to seared foes, pierce armour and hit shields at full strength.",
    ][index]
  }
}

/// Collections and counters added after launch. Optional on the profile so older saves decode.
struct Ledger: Codable {
  var runes = Set<Rune>()
  var sockets = [Tower: Rune]()
  var seen = Set<String>()
  var heroics = Set<Int>()
  /// Drops since an epic or better, and since a legendary. Bad-luck protection.
  var dry = 0, sinceLegend = 0
  var dust = 0
  static let epicLimit = 4
  static let legendLimit = 9
  var nextFind: String {
    if runes.count == Rune.allCases.count { return "Collection complete • Finds now grant ore" }
    let missing = Rune.allCases.filter { !runes.contains($0) }
    guard missing.contains(where: { $0.rarity == .legendary }) else {
      return "All legendary runes found • \(missing.count) runes left."
    }
    // A depleted tier upgrades the roll, so the remaining collection can shorten either wait.
    let rare = missing.filter { $0.rarity == .rare }.count
    let lesser = missing.filter { $0.rarity < .legendary }.count
    let legend = max(1, min(Self.legendLimit - sinceLegend, lesser + 1))
    let epic = max(1, min(Self.epicLimit - dry, rare + 1, legend))
    if legend == 1 { return "Next find • Legendary" }
    return "Epic or better within \(epic) • Legendary within \(legend) rune finds"
  }
}

struct Drop: Codable, Equatable {
  var name: String
  var detail: String
  var symbol: String
  var rarity: Rarity
}

/// A structured reward for the report screen, so it can animate the gains.
struct Haul: Codable {
  var before = 0, after = 0
  var ore = 0
  var drops = [Drop]()
  var notes = [String]()
}
