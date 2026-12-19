import Foundation

/// The numbers a designer tunes, as one value that can be saved, loaded and searched.
/// The game ships these defaults. Tools/Lab.swift loads overrides from JSON, so a balance search
/// can try thousands of variations without a rebuild. A file may hold only the keys it changes:
///
///   { "towers": { "kiln": { "damage": 30 } }, "march": { "square": 0.01 } }
///
/// What a tower or foe does stays in code. What it costs and how hard it hits is here.
struct Tuning: Codable {
  struct TowerSheet: Codable {
    var cost: Int
    var range, delay, damage: Double
    /// Hit and critical chance, in percent.
    var hit, crit: Int
    /// Upgrade costs: two paths of three ranks.
    var upgrades: [[Int]]
    /// What the Elder rite costs this tower in a Long Watch.
    var elder: Int
  }
  struct FoeSheet: Codable {
    var hp, speed: Double
    /// Gate health lost when it gets through.
    var leak: Int
    /// Damage taken from arrows.
    var armour: Double
    var bounty: Int
  }
  struct Economy: Codable {
    var gold = 140
    /// Supplies between a wave's two packs, in waves 1–2 and later.
    var earlySupplies = 40, supplies = 25
    /// Payment for clearing a wave, in waves 1–2 and later.
    var earlyClear = 75, clear = 55
    var tithe = 40
    var packGap = 4.0, rest = 7.0
    /// Share of a tower's cost returned on sale once the first wave has started.
    var refund = 0.75
  }
  struct Roads: Codable {
    /// Health grows by 1 + linear·w + square·w² over a road's waves.
    var linear = 0.10, square = 0.013, firstRoadSquare = 0.008
    var scale = 1.2, perLand = 0.1, oath = 0.12
    var delves = [1.2, 1.5, 1.5]
    var heroic = 1.2, heroicVault = 1.08
    /// Health added per step of expected gear, and the steps by loot band.
    var gear = 0.13
    var gearBands = [0.5, 1, 1.5, 1.75, 1.75]
    var heroicDensity = 0.92, delveDensity = 0.90
    /// Night watch haste.
    var haste = 1.2
    var waveBase = 12, wavePer = 4, waveGrowth = 10, waveCap = 32, vigilCap = 24
  }
  /// The Long Watch: forty waves on one land, a boss every tenth, new foes each ten waves.
  /// The numbers below were searched with Tools/tune.py against the lab's Long Watch score on one
  /// set of seeds, chosen on a second and reported on a third. See Docs/Balance.md.
  struct March: Codable {
    var waves = 40
    var bossEvery = 10
    var scale = 0.83
    /// Health and wave size by land. The Abbey's two gates and the Deep Choir's long lanes are
    /// harder to cover, so their foes are lighter and the Choir's waves smaller.
    var lands = [1.0, 0.69, 0.7]
    var crowd = [1.0, 1.0, 0.87]
    /// How briskly foes walk on each land. The Deep Choir's lanes are long enough that a watch at
    /// the roads' pace would not fit one sitting.
    var stride = [1.0, 1.0, 1.3]
    /// Health grows by 1 + linear·w + square·w² + cube·w³: gentle early, steep once Elders stand.
    var linear = 0.28, square = 0.0025, cube = 0.0008
    /// Each boss is this much tougher than the wave curve alone, first to last.
    var boss = [1.0, 1.8, 2.6, 3.5]
    /// Hearts a boss takes at the gate, first to last. Only the last ends the watch outright, so a
    /// watch can be won bloodied instead of only flawlessly.
    var breach = [4, 5, 6, 12]
    /// Hearts a siege ram takes at the gate. Two march together, so the roads' six apiece would end a watch.
    var siege = 4
    /// Hearts the plain bell mends, once a wave. On a road it mends two with every cast, which
    /// over forty waves would win the watch on its own.
    var mend = 1
    var waveBase = 10, wavePer = 2, waveCap = 22
    /// Foes quicken with every wave, so late waves press the gate instead of only lasting longer.
    var haste = 0.027
    /// From the first boss on, foes harden against slows, stuns and pushback by this much a wave, up to a cap.
    var grit = 0.006, gritCap = 0.25
    /// The Bellsong fills more slowly as the watch goes on: by 1 / (1 + fade·wave). Without it the
    /// growing waves would call Ascension more than once a wave.
    var songFade = 0.11
    /// The wave from which a rank 3 tower may take the Elder rite.
    var elderWave = 15
    /// An Elder's damage, reach and clock, as multipliers.
    var elderMight = 1.55, elderReach = 1.1, elderHaste = 1.25
    /// The wave from which elite foes march, how many foes apart they stand and how much tougher they are.
    var eliteWave = 16, eliteEvery = 6, eliteHealth = 1.95
    /// Health a Trollblood foe regrows each second, as a share of its full health.
    var regrowth = 0.03
    /// Extra damage fire deals to a Rimebound foe.
    var thaw = 1.3
    /// Arrow and bolt damage an Ironbound foe takes unless the blow pierces.
    var plate = 0.5
    /// Extra bounty an elite pays.
    var eliteBounty = 3
  }

  var towers: Table<Tower, TowerSheet>
  var foes: Table<Foe, FoeSheet>
  var economy = Economy()
  var roads = Roads()
  var march = March()

  init() {
    let cost = [45, 65, 55, 75, 70, 55, 75, 60]
    let range: [Double] = [290, 250, 205, 265, 320, 245, 370, 195]
    let delay = [0.55, 1.6, 1.25, 1.3, 1.75, 0.85, 1.8, 2.5]
    let damage: [Double] = [12, 26, 7, 19, 32, 6, 36, 12]
    let hit = [96, 100, 100, 100, 98, 100, 92, 100]
    let crit = [8, 8, 5, 7, 10, 6, 12, 4]
    let elder = [650, 700, 600, 700, 700, 650, 700, 600]
    towers = Table(Tower.allCases.map { t in
      let i = t.index
      return TowerSheet(cost: cost[i], range: range[i], delay: delay[i], damage: damage[i], hit: hit[i],
        crit: crit[i], upgrades: t.sheet.map { $0.map(\.cost) }, elder: elder[i])
    })
    let hp: [Double] = [45, 40, 121, 67, 627, 37, 77, 48, 73, 420]
    let speed: [Double] = [77, 122, 54, 90, 47, 89, 60, 70, 66, 40]
    let leak = [1, 1, 2, 2, 12, 1, 2, 1, 1, 6]
    let armour = [1, 1, 0.42, 1, 1, 0.7, 1, 1, 1, 0.42]
    let bounty = [3, 3, 3, 3, 3, 1, 4, 3, 4, 10]
    foes = Table(Foe.allCases.map { f in
      let i = f.index
      return FoeSheet(hp: hp[i], speed: speed[i], leak: leak[i], armour: armour[i], bounty: bounty[i])
    })
  }

  /// The numbers in force. Set once, before any battle runs.
  nonisolated(unsafe) static var live = Tuning() {
    didSet { Tower.priced = Tower.price() }
  }

  /// A tuning file that can't be used, and why.
  struct Fault: Error, CustomStringConvertible {
    var problems: [String]
    var description: String { problems.joined(separator: "; ") }
  }
  /// Lays the keys in a JSON file over the defaults. A key the game doesn't know, or a number
  /// that would break a battle, is refused by name rather than ignored.
  static func load(_ url: URL) throws {
    let base = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Tuning()))
    let over = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
    let strays = unknown(base, over, "")
    guard strays.isEmpty else { throw Fault(problems: strays.map { "unknown key " + $0 }) }
    let merged = try JSONSerialization.data(withJSONObject: merge(base, over))
    let tuning = try JSONDecoder().decode(Tuning.self, from: merged)
    let problems = tuning.problems
    guard problems.isEmpty else { throw Fault(problems: problems) }
    live = tuning
  }
  private static func unknown(_ base: Any, _ over: Any, _ path: String) -> [String] {
    guard let b = over as? [String: Any] else { return [] }
    guard let a = base as? [String: Any] else { return [path] }
    return b.flatMap { key, value -> [String] in
      let here = path.isEmpty ? key : path + "." + key
      return a[key].map { unknown($0, value, here) } ?? [here]
    }.sorted()
  }
  /// Numbers a battle can't run on.
  var problems: [String] {
    var out = [String]()
    func need(_ ok: Bool, _ what: String) { if !ok { out.append(what) } }
    // No number may be large enough to overflow the arithmetic of a battle, or of the checks below.
    func wild(_ node: Any, _ path: String) -> [String] {
      if let table = node as? [String: Any] { return table.keys.sorted().flatMap { wild(table[$0]!, path.isEmpty ? $0 : path + "." + $0) } }
      if let list = node as? [Any] { return list.flatMap { wild($0, path) } }
      // Through NSNumber: a whole number too large for a Double to hold exactly won't cast to one.
      if let n = (node as? NSNumber)?.doubleValue, !(n.isFinite && abs(n) <= 1_000_000) { return [path] }
      return []
    }
    if let data = try? JSONEncoder().encode(self), let tree = try? JSONSerialization.jsonObject(with: data) {
      let far = Set(wild(tree, "")).sorted()
      if !far.isEmpty { return far.map { $0 + " is beyond a million" } }
    } else {
      return ["a number is not finite"]
    }
    for (t, row) in zip(Tower.allCases, towers.rows) {
      need(row.cost > 0 && row.elder > 0, "\(t.rawValue) needs positive costs")
      need(row.range > 0 && row.delay > 0 && row.damage >= 0, "\(t.rawValue) needs a positive range and delay")
      need((0...100).contains(row.hit) && (0...100).contains(row.crit), "\(t.rawValue) chances are percentages")
      need(row.upgrades.count == 2 && row.upgrades.allSatisfy { $0.count == 3 && $0.allSatisfy { $0 > 0 } },
        "\(t.rawValue) needs two paths of three positive upgrade costs")
    }
    for (f, row) in zip(Foe.allCases, foes.rows) {
      need(row.hp > 0 && row.speed > 0, "\(f.rawValue) needs positive health and speed")
      need(row.leak >= 0 && row.bounty >= 0 && row.armour >= 0, "\(f.rawValue) can't have negative leak, bounty or armour")
    }
    need(economy.gold >= 0 && economy.rest > 0 && economy.packGap >= 0, "economy needs gold ≥ 0 and positive pauses")
    need((0...1).contains(economy.refund), "economy.refund is a share between 0 and 1")
    need(roads.delves.count == 3 && roads.gearBands.count == 5, "roads.delves needs 3 values and roads.gearBands 5")
    need(economy.earlySupplies >= 0 && economy.supplies >= 0 && economy.earlyClear >= 0 && economy.clear >= 0 && economy.tithe >= 0,
      "economy payments can't be negative")
    // A siege wave gives up six foes for its rams and needs seven left to place two of them.
    let siegeWave = min(roads.waveCap, roads.vigilCap, roads.waveBase + min(10, roads.waveGrowth) * roads.wavePer)
    need(roads.waveBase >= 1 && roads.wavePer >= 0 && roads.waveGrowth >= 0 && siegeWave >= 13 && max(roads.waveCap, roads.vigilCap) <= 200,
      "roads waves need at least one foe, 13 or more by wave 10 for a siege wave, and no more than 200")
    need(roads.haste > 0 && roads.scale > 0 && roads.heroic > 0 && roads.heroicVault > 0 && roads.heroicDensity > 0 && roads.delveDensity > 0
      && roads.delves.allSatisfy { $0 > 0 }, "roads scales, densities and haste must be positive")
    need(roads.linear >= 0 && roads.square >= 0 && roads.firstRoadSquare >= 0 && roads.perLand >= 0 && roads.oath >= 0 && roads.gear >= 0
      && roads.gearBands.allSatisfy { $0 >= 0 }, "roads health can't fall as waves or lands pass")
    need(march.waves >= 1 && march.bossEvery >= 1 && march.eliteEvery >= 1, "march.waves, bossEvery and eliteEvery start at 1")
    need(march.lands.count == 3 && march.crowd.count == 3 && march.stride.count == 3 && !march.boss.isEmpty,
      "march.lands, march.crowd and march.stride need 3 values, march.boss at least 1")
    need(march.lands.allSatisfy { $0 > 0 } && march.crowd.allSatisfy { $0 > 0 } && march.stride.allSatisfy { $0 > 0 } && march.boss.allSatisfy { $0 > 0 } && march.scale > 0,
      "march scales must be positive")
    // Rams march once Menders do, after the second boss.
    let ramWave = Double(min(march.waveCap, march.waveBase + (2 * march.bossEvery + 1) * march.wavePer))
    need(march.waveBase >= 1 && march.wavePer >= 0 && march.waveCap <= 200
      && march.crowd.allSatisfy { $0 <= 4 && (Double(min(march.waveCap, march.waveBase + march.wavePer)) * $0).rounded() >= 1 && (ramWave * $0).rounded() >= 13 },
      "march waves need at least one foe, 13 or more after the second boss for a siege wave, and no more than 200 before crowding")
    need(march.elderMight > 0 && march.elderReach > 0 && march.elderHaste > 0 && march.eliteHealth > 0 && march.elderWave >= 1 && march.eliteWave >= 1,
      "march Elder and elite multipliers must be positive, and their waves start at 1")
    need(march.plate >= 0 && march.thaw >= 0 && march.regrowth >= 0 && march.eliteBounty >= 0, "march.plate, thaw, regrowth and eliteBounty can't be negative")
    need(!march.breach.isEmpty && march.breach.allSatisfy { $0 >= 0 }, "march.breach needs at least one toll, none negative")
    need(march.siege >= 0, "march.siege can't be negative")
    need(march.mend >= 0, "march.mend can't be negative")
    need((0..<1).contains(march.gritCap) && march.grit >= 0 && march.haste >= 0 && march.songFade >= 0, "march.gritCap is below 1; grit, haste and songFade can't be negative")
    need(march.linear >= 0 && march.square >= 0 && march.cube >= 0, "march health can't fall as waves pass")
    return out
  }
  private static func merge(_ base: Any, _ over: Any) -> Any {
    guard var a = base as? [String: Any], let b = over as? [String: Any] else { return over }
    for (key, value) in b { a[key] = a[key].map { merge($0, value) } ?? value }
    return a
  }
}

/// One row per case of an enum, held as an array and written to JSON by case name.
struct Table<Key: CaseIterable & RawRepresentable, Value: Codable>: Codable where Key.RawValue == String {
  var rows: [Value]
  init(_ rows: [Value]) { self.rows = rows }
  subscript(i: Int) -> Value {
    get { rows[i] }
    set { rows[i] = newValue }
  }
  private struct Name: CodingKey {
    var stringValue: String
    var intValue: Int? { nil }
    init(_ name: String) { stringValue = name }
    init?(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
  }
  init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: Name.self)
    rows = try Key.allCases.map { try c.decode(Value.self, forKey: Name($0.rawValue)) }
  }
  func encode(to encoder: Encoder) throws {
    var c = encoder.container(keyedBy: Name.self)
    for (key, row) in zip(Key.allCases, rows) { try c.encode(row, forKey: Name(key.rawValue)) }
  }
}
