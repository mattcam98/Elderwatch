import Foundation

enum Rarity: Int, Codable, CaseIterable, Comparable {
  case rare, epic, legendary
  var name: String { ["Rare", "Epic", "Legendary"][rawValue] }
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
    ][index]
  }
  var perk: String {
    [
      "Arrows ricochet to a second foe for 35% damage.",
      "Every 6th arrow sears its target, revealing it and exposing it to arrows.",
      "Archers share one gale lance every 8s. It deals 50 in a line and pushes back non-bosses.",
      "Every Ember blast ignites, and burns deal 4 more per second.",
      "Each lob splits. A second comet strikes another foe for 60%.",
      "Foes that die burning erupt in phoenix fire, igniting those nearby.",
      "Frost reach +15%.",
      "Every 3rd pulse roots non-bosses for 0.7s.",
      "Every 9s, a blizzard engulfs the thickest crowd, chilling and grinding them for 4s.",
      "Lightning hops once more and 15% farther.",
      "Strikes leave a crackling field for 2s that shocks and burns 20 per second.",
      "Every 5th strike calls the sky. Triple damage, then the bolt leaps to every shocked foe.",
      "Dawn reach +10% and sear lasts 5s.",
      "Dawn kills restore 1 gate health, up to 3 per watch.",
      "Every 11s, a beam of dawn sweeps through the strongest foe, 110 to every foe in line.",
    ][index]
  }
  var symbol: String {
    [
      "arrow.triangle.branch", "scope", "wind",
      "flame", "sparkles", "bird.fill",
      "snowflake.circle", "link", "snowflake",
      "bolt.horizontal", "bolt.circle", "cloud.bolt.fill",
      "sun.min", "heart.circle", "sun.max.fill",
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
    case 2: return ["Guild training", "Rune socket I"]
    case 3: return ["Discipline talents", "+5 starting gold"]
    case 4: return ["Heroic roads", "+5 starting gold"]
    case 5: return ["Mastery talents", "+5 starting gold"]
    case 6: return ["Rune socket II"]
    case 7: return ["Second relic slot"]
    case 8: return ["+5 starting gold", "Legendary runes fall twice as often"]
    case 9: return ["Rune socket III"]
    case 10: return ["Every Heroic win yields a find • Epic or better while available"]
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
      "Ember + Frost • Burning and chill collide in a burst of steam.",
      "Storm + Frost • Lightning through ice leaves the crowd brittle.",
      "Storm + Ember • Lightning through flame explodes and blows foes back.",
      "Dawn + Archer • Arrows find seared foes for 30% more, through armour and shields.",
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
    if runes.count == Rune.allCases.count { return "Collection complete • New finds yield ore." }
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
