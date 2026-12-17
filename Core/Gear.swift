import Foundation

/// The weapon in the Warden's hand sets the skill. Raw values name the art.
enum Arm: String, Codable, CaseIterable {
  case bell, bow, staff
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Bell", "Bow", "Staff"][index] }
  var spell: String { ["Bellstrike", "Volley", "Stillwater"][index] }
  var effect: String {
    [
      "Deal 30 to all foes, stun for 2s and restore 2 hearts. Bosses and rams resist stuns.",
      "Hit the first 4 foes for 100 each, bosses for 200.",
      "Chill foes for 6s and freeze them for 3s. Deal 90 to those already chilled.",
    ][index]
  }
  /// Weapon effects this kind can carry. The first changes the skill's form.
  var perks: [Perk] {
    [
      [.resound, .bulwark, .tithe, .toll, .chime], [.fletching, .quickdraw, .bounty, .pinning, .snare],
      [.thaw, .deepCold, .undertow, .frostbite, .wellspring],
    ][index]
  }
  var form: Perk { perks[0] }
}

/// The Warden's heritage: the portrait, and the name until the player picks one. Raw values name the art.
enum Look: String, Codable, CaseIterable {
  case knight, ranger, mage
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Human", "Briarfolk", "Riverborn"][index] }
  var warden: String { ["Mara", "Orrin", "Nima"][index] }
  var arm: Arm { Arm.allCases[index] }
}

enum Slot: String, Codable, CaseIterable {
  case weapon, helm, gloves, mantle, charm
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Weapon", "Helm", "Gloves", "Mantle", "Charm"][index] }
  /// Slots open one at a time, so a new player meets one idea per level.
  var level: Int { [1, 2, 3, 5, 1][index] }
}

enum Stat: String, Codable, CaseIterable {
  case might, haste, reach, precision, focus, fortune, affinity
  var index: Int { Self.allCases.firstIndex(of: self)! }
  /// Value of one line on an uncommon item of level 10.
  var base: Double { [1, 1, 1, 1, 3, 2, 3][index] }
  var name: String { ["Might", "Haste", "Reach", "Precision", "Focus", "Fortune", "Affinity"][index] }
  func line(_ v: Int, _ school: Tower?) -> String {
    switch self {
    case .might: return "+\(v)% tower damage"
    case .haste: return "+\(v)% attack speed"
    case .reach: return "+\(v)% tower range"
    case .precision: return "+\(v)% critical chance"
    case .focus: return "+\(v)% skill power and recharge"
    case .fortune: return "+\(v) gold between waves"
    case .affinity: return "+\(v)% \(school?.name ?? "tower") damage"
    }
  }
  /// The material that reforges a line into this stat.
  var material: Material { [.abbey, .vale, .vale, .abbey, .vault, .vale, .vault][index] }
}

/// Reagents carried home from each land's foes. They stack, and pay for reforging. Raw values name the land and the art.
enum Material: String, Codable, CaseIterable {
  case vale, abbey, vault
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Briar Resin", "Cinder Ash", "Choir Silver"][index] }
  var art: String { "mat-" + rawValue }
  var stats: [Stat] { Stat.allCases.filter { $0.material == self } }
}

/// An item's special line. Charm effects keep the old relic names and raw values, so relic saves decode.
enum Perk: String, Codable, CaseIterable {
  case compass, resin, prism, crown, feather, echo
  case lantern, ossuary, censer, brand, fork, shard
  case resound, bulwark, tithe, toll, chime
  case fletching, quickdraw, bounty, pinning, snare
  case thaw, deepCold, undertow, frostbite, wellspring
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var arm: Arm? { index < 12 ? nil : Arm.allCases[(index - 12) / 5] }
  /// Delve charms roll only on epic or better.
  var epic: Bool { (6..<12).contains(index) }
  var name: String {
    [
      "Brass Compass", "Pitch Ring", "Rime Prism", "Sun Crown", "Gale Feather", "Quiet Bell",
      "Sexton’s Lantern", "Ossuary Charm", "Ashen Censer", "Prior’s Brand", "Tuning Fork", "Choir Shard",
      "Resound", "Bulwark", "Tithe", "Toll of Ages", "Rime Toll",
      "Fletching", "Quickdraw", "Bounty", "Pinning", "Snare",
      "Thaw", "Deep Cold", "Undertow", "Frostbite", "Wellspring",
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
      "Bellstrike deals double damage but restores no hearts.", "Bellstrike stuns for 3.5s.",
      "+1 gold per foe Bellstrike hits.", "Bellstrike deals 150 more to bosses.", "Bellstrike chills foes for 4s.",
      "Volley hits every foe for 65 instead.", "Volley recharges 5s sooner.", "Volley kills pay 3 more gold.",
      "Volley targets are stunned for 1.5s.", "Volley targets are chilled for 4s.",
      "Stillwater hits every foe for 90 but freezes none.", "Towers deal 15% more to chilled foes.",
      "Stillwater pushes foes back.", "Frost doubles chill duration.", "Stillwater recharges 4s sooner.",
    ][index]
  }
  /// Commission price for a charm with this effect.
  var cost: Int { [10, 14, 20, 24, 28, 40][min(index, 5)] }
}

/// Epic and legendary armour belongs to a set. Each leans on a playstyle the towers already have.
enum GearSet: String, Codable, CaseIterable {
  case huntsman, pyre, rimeward, bellwarden
  var index: Int { Self.allCases.firstIndex(of: self)! }
  var name: String { ["Huntsman’s Garb", "Pyre Regalia", "Rimeward Plate", "Bellwarden’s Vestments"][index] }
  /// Piece names for helm, gloves and mantle.
  var pieces: [String] {
    [
      ["Huntsman’s Hood", "Huntsman’s Bracers", "Huntsman’s Jerkin"],
      ["Pyre Cowl", "Pyre Gauntlets", "Pyre Robe"],
      ["Rimeward Helm", "Rimeward Gauntlets", "Rimeward Cuirass"],
      ["Bellwarden’s Coif", "Bellwarden’s Gloves", "Bellwarden’s Tabard"],
    ][index]
  }
  /// The two- and three-piece bonuses.
  var bonus: [String] {
    [
      ["Critical strikes deal 175% instead of 150%.", "Archers and Ballistae gain 5% critical chance."],
      ["Burns and blight deal 25% more.", "Burning foes take 10% more from every tower."],
      ["Chill lasts 30% longer.", "Chilled foes take 10% more from every tower."],
      ["Your skill recharges 2s sooner.", "Your skill hits 30% harder."],
    ][index]
  }
}

extension Rarity {
  /// Stat strength relative to uncommon.
  var power: Double { [1, 1.1, 1.25, 1.4][rawValue + 1] }
  var lines: Int { [1, 2, 2, 3][rawValue + 1] }
  var salvage: Int { [1, 3, 8, 20][rawValue + 1] }
  /// Materials to reforge one line.
  var reforge: Int { [2, 3, 4, 6][rawValue + 1] }
}

/// A SplitMix64 stream for loot. Kept apart from the combat rolls.
struct Mix {
  var state: UInt64
  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }
  mutating func below(_ n: Int) -> Int { Int(next() % UInt64(n)) }
}

struct Item: Codable, Hashable, Identifiable {
  var id = 0
  var slot: Slot
  var rarity: Rarity
  /// 10 in the first Pilgrimage, up to 34 on the hardest roads.
  var ilvl: Int
  var stats: [Stat]
  /// The tower family an affinity line favours.
  var school: Tower?
  var arm: Arm?
  var perk: Perk?
  var set: GearSet?

  func value(_ s: Stat) -> Int { stats.contains(s) ? strength(s) : 0 }
  /// What a line of this stat is worth on this item, whether or not it has one.
  func strength(_ s: Stat) -> Int { max(1, Int((s.base * Double(ilvl) / 10 * rarity.power).rounded())) }
  var lines: [String] { stats.map { $0.line(value($0), school) } }
  var name: String {
    if slot == .charm, let perk { return perk.name }
    if let set { return set.pieces[slot.index - 1] }
    let tier = min(4, max(0, (ilvl - 10) / 5))
    let nouns: [String]
    switch (slot, arm) {
    case (.weapon, .bow?): nouns = ["Short Bow", "Yew Bow", "Longbow", "Briar Bow", "Gale Bow"]
    case (.weapon, .staff?): nouns = ["Ash Staff", "Reed Staff", "Tide Staff", "Rime Staff", "Deepwater Staff"]
    case (.weapon, _): nouns = ["Hand Bell", "Iron Bell", "Warbell", "Great Bell", "Elder Bell"]
    case (.helm, _): nouns = ["Leather Cap", "Iron Helm", "Steel Helm", "Gilded Helm", "Elder Helm"]
    case (.gloves, _): nouns = ["Leather Gloves", "Mail Gloves", "Steel Gauntlets", "Gilded Gauntlets", "Elder Grips"]
    default: nouns = ["Quilted Coat", "Mail Shirt", "Brigandine", "Gilded Plate", "Elder Mantle"]
    }
    if let perk { return nouns[tier] + " of " + perk.name }
    guard let first = stats.first else { return nouns[tier] }
    let schools = ["Arrows", "Embers", "Frost", "Storms", "Dawn", "Thorns", "Bolts", "Bells"]
    let suffix =
      first == .affinity
      ? schools[school?.index ?? 0]
      : ["Might", "Swiftness", "the Hawk", "Precision", "Focus", "Fortune", ""][first.index]
    return nouns[tier] + " of " + suffix
  }
  /// The art for the item: its weapon kind or its slot.
  var art: String { "gear-" + (arm?.rawValue ?? slot.rawValue) }
  /// One line for the haul and the bag.
  var detail: String {
    var parts = ["\(slot == .weapon ? (arm ?? .bell).name : slot.name) • item level \(ilvl)"] + lines
    if let perk { parts.append(perk.perk) }
    if let set { parts.append(set.name) }
    return parts.joined(separator: " • ")
  }

  /// Rolls one item. Odds of each rarity grow with the band of the road it drops on.
  static func roll(_ seed: UInt64, ilvl: Int, band: Int, floor: Rarity = .uncommon) -> Item {
    var mix = Mix(state: seed)
    let b = min(4, max(0, band))
    let n = mix.below(100)
    let legend = [0, 1, 2, 3, 5][b], epic = [4, 7, 11, 15, 20][b], rare = [26, 32, 38, 44, 50][b]
    let rolled: Rarity =
      n < legend ? .legendary : n < legend + epic ? .epic : n < legend + epic + rare ? .rare : .uncommon
    return make(Slot.allCases[mix.below(Slot.allCases.count)], max(rolled, floor), ilvl: ilvl, &mix)
  }

  /// Builds an item for a slot, choosing anything the caller leaves open from the stream.
  static func make(
    _ slot: Slot, _ rarity: Rarity, ilvl: Int, _ mix: inout Mix, arm: Arm? = nil, perk: Perk? = nil
  ) -> Item {
    var item = Item(slot: slot, rarity: rarity, ilvl: ilvl, stats: [])
    var pool = Stat.allCases
    for _ in 0..<rarity.lines { item.stats.append(pool.remove(at: mix.below(pool.count))) }
    if item.stats.contains(.affinity) { item.school = Tower.allCases[mix.below(Tower.allCases.count)] }
    let rich = rarity >= .epic
    switch slot {
    case .weapon:
      let kind = arm ?? Arm.allCases[mix.below(Arm.allCases.count)]
      item.arm = kind
      item.perk = perk ?? (rich ? kind.perks[mix.below(kind.perks.count)] : nil)
    case .charm:
      let charms = Perk.allCases.filter { $0.arm == nil && (rich || !$0.epic) }
      item.perk = perk ?? charms[mix.below(charms.count)]
    default:
      if rich { item.set = GearSet.allCases[mix.below(GearSet.allCases.count)] }
    }
    return item
  }
}

/// Everything the Warden carries. Worn items keep their order: charm I comes before charm II.
struct Gear: Codable {
  var worn: [Item]
  var bag = [Item]()
  var serial: Int
  static let capacity = 30
  static var starter: Gear {
    let focus = { (slot: Slot, arm: Arm?, perk: Perk?, id: Int) in
      Item(id: id, slot: slot, rarity: .uncommon, ilvl: 10, stats: [.focus], arm: arm, perk: perk)
    }
    return Gear(worn: [focus(.weapon, .bell, nil, 1), focus(.charm, nil, .compass, 2)], serial: 2)
  }
}

extension Profile {
  var armory: Gear {
    get { gear ?? .starter }
    set { gear = newValue }
  }
  /// The weapon is never removed, so the Warden always has a skill.
  var arm: Arm { armory.worn.first { $0.slot == .weapon }?.arm ?? .bell }
  var face: Look { look ?? .knight }
  var wardenName: String { nickname ?? face.warden }

  func wears(_ p: Perk) -> Bool { armory.worn.contains { $0.perk == p } }
  /// The total of a stat over worn items. Affinity counts only lines for the given tower.
  func stat(_ s: Stat, _ t: Tower? = nil) -> Int {
    var total = 0
    for item in armory.worn where s != .affinity || item.school == t { total += item.value(s) }
    return total
  }
  func pieces(_ s: GearSet) -> Int {
    var n = 0
    for item in armory.worn where item.set == s { n += 1 }
    return n
  }
  func unlocked(_ slot: Slot) -> Bool { level >= slot.level }
  /// The best item level owned. Commissions match it.
  var finest: Int { (armory.worn + armory.bag).map(\.ilvl).max() ?? 10 }
  func owns(_ p: Perk) -> Bool { (armory.worn + armory.bag).contains { $0.perk == p } }

  /// A boss's set armour completes the set the player is closest to finishing, in a slot they lack.
  /// Once every set is complete it upgrades a random piece. `pending` counts finds not yet settled.
  func setPiece(_ seed: UInt64, ilvl: Int, rarity: Rarity, pending: [Item] = []) -> Item {
    var mix = Mix(state: seed)
    let owned = armory.worn + armory.bag + pending
    let armour: [Slot] = [.helm, .gloves, .mantle]
    func missing(_ s: GearSet) -> [Slot] { armour.filter { slot in !owned.contains { $0.set == s && $0.slot == slot } } }
    let open = GearSet.allCases.filter { !missing($0).isEmpty }
    let fewest = open.map { missing($0).count }.min()
    let pool = open.filter { missing($0).count == fewest }
    let set = pool.isEmpty ? GearSet.allCases[mix.below(4)] : pool[mix.below(pool.count)]
    let gaps = missing(set).isEmpty ? armour : missing(set)
    var item = Item.make(gaps[mix.below(gaps.count)], max(rarity, .epic), ilvl: ilvl, &mix)
    item.set = set
    return item
  }

  /// Adds a find to the bag. A full bag salvages it instead and returns false.
  @discardableResult
  mutating func stow(_ item: Item) -> Bool {
    guard armory.bag.count < Gear.capacity else {
      ore += item.rarity.salvage
      return false
    }
    var item = item
    armory.serial += 1
    item.id = armory.serial
    armory.bag.append(item)
    return true
  }
  /// Wears a bag item. The item it replaces returns to the bag. A new charm is worn first,
  /// and with two charm slots the previous one moves to the second.
  mutating func equip(_ id: Int) {
    guard let k = armory.bag.firstIndex(where: { $0.id == id }), unlocked(armory.bag[k].slot) else { return }
    var gear = armory
    let item = gear.bag.remove(at: k)
    let same = gear.worn.indices.filter { gear.worn[$0].slot == item.slot }
    let room = item.slot == .charm ? slots : 1
    if same.count >= room, let out = same.last {
      gear.bag.append(gear.worn.remove(at: out))
    }
    gear.worn.insert(item, at: same.first ?? gear.worn.count)
    armory = gear
  }
  /// Returns a worn item to the bag. The weapon can only be swapped.
  mutating func unequip(_ id: Int) {
    guard let k = armory.worn.firstIndex(where: { $0.id == id }), armory.worn[k].slot != .weapon,
      armory.bag.count < Gear.capacity
    else { return }
    armory.bag.append(armory.worn.remove(at: k))
  }
  mutating func salvage(_ id: Int) {
    guard let k = armory.bag.firstIndex(where: { $0.id == id }) else { return }
    ore += armory.bag.remove(at: k).rarity.salvage
  }
  func price(_ slot: Slot, perk: Perk? = nil) -> Int { slot == .charm ? (perk ?? .compass).cost : 30 }
  /// A rare item of the player's choosing at their best item level. Charms name a non-epic effect.
  @discardableResult
  mutating func commission(_ slot: Slot, arm: Arm? = nil, perk: Perk? = nil) -> Item? {
    let cost = price(slot, perk: perk)
    guard ore >= cost, armory.bag.count < Gear.capacity, perk.map({ !$0.epic && $0.arm == nil }) ?? true
    else { return nil }
    var mix = Mix(state: UInt64(armory.serial &* 7919 &+ crafts &* 104_729 &+ ore))
    let item = Item.make(slot, .rare, ilvl: finest, &mix, arm: arm, perk: perk)
    ore -= cost
    crafts += 1
    stow(item)
    return armory.bag.last
  }

  func held(_ m: Material) -> Int { stash?[m] ?? 0 }
  mutating func gather(_ m: Material, _ n: Int) { stash = (stash ?? [:]).merging([m: n], uniquingKeysWith: +) }
  /// Rewrites one stat line on a worn or bag item, paid in the new stat's material.
  /// Affinity names its tower, and an affinity line may be retuned to another tower.
  @discardableResult
  mutating func reforge(_ id: Int, line: Int, to s: Stat, school: Tower? = nil) -> Bool {
    var gear = armory
    let worn = gear.worn.firstIndex { $0.id == id }
    guard let k = worn ?? gear.bag.firstIndex(where: { $0.id == id }) else { return false }
    var item = worn != nil ? gear.worn[k] : gear.bag[k]
    let cost = item.rarity.reforge
    guard item.stats.indices.contains(line), (s == .affinity) == (school != nil),
      item.stats[line] == .affinity && s == .affinity ? item.school != school : !item.stats.contains(s),
      held(s.material) >= cost
    else { return false }
    item.stats[line] = s
    if s == .affinity { item.school = school } else if !item.stats.contains(.affinity) { item.school = nil }
    if worn != nil { gear.worn[k] = item } else { gear.bag[k] = item }
    armory = gear
    gather(s.material, -cost)
    return true
  }

  /// A tower's basic attack with the Warden's gear, as the battle applies it before paths, runes and terrain.
  func sheet(_ t: Tower) -> (damage: Double, delay: Double, range: Double, crit: Int) {
    let damage = t.damage * (1 + Double(stat(.might) + stat(.affinity, t)) / 100)
    let delay = t.delay / (1 + Double(stat(.haste)) / 100)
    let range = t.range * (wears(.compass) ? 1.12 : 1) * (1 + Double(stat(.reach)) / 100)
    let marks = pieces(.huntsman) >= 3 && (t == .archer || t == .ballista) ? 5 : 0
    return (damage, delay, range, t.critChance + stat(.precision) + marks)
  }
}
