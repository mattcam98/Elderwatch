import Foundation

struct Unit: Codable {
  let id: Int
  let kind: Foe
  let maxHP: Double
  var hp: Double
  var lane = 0
  var distance = 0.0, chill = 0.0, stun = 0.0
  /// Speed multiplier while chilled.
  var slow = 0.5
  var burn = 0.0, burnDPS = 0.0
  /// Shocked and brittle foes take extra damage while the timer runs.
  var shock = 0.0, brittle = 0.0
  /// Seared foes are revealed and take more from arrows.
  var sear = 0.0
  /// Warden shield, a short reaction lockout and a Mender's heal timer.
  var shield = 0.0, react = 0.0, tick = 0.0
  var broke = false
  /// The last tower type to strike, for on-kill effects.
  var last: Tower?
  // Thorn blight, vine and dirge snares, and Belfry resonance. Optional so older battles decode.
  var blightTime: Double?, blightStacks: Int?, snareTime: Double?, snareSlow: Double?, ringTime: Double?
  var steadyTime: Double?
  /// Where the last push left this foe. The next one can't undo all the ground gained since.
  var heldAt: Double?
  /// How much harder an Elder's blight rots and an Elder's fire burns, and the seconds each has
  /// left. Optional so older battles decode.
  var venom: Double?
  var kindle: Double?
  var venomFor: Double?
  var kindleFor: Double?
  /// The highest Frost rank behind the current chill, so the field can show heavier ice. Optional so older battles decode.
  var frostRank: Int?
  /// The tag of the last tower to strike, so its kill counts towards that tower's promotion.
  var slayer: Int?
  /// The boss this escort guards. It marches in step behind its boss until the boss falls.
  var guarding: Int?
  /// Boss wrath phases spent, stagger built towards a break, time left broken and time left surging.
  var wrathSpent: Int?, staggerBuilt: Double?, brokenTime: Double?, surgeTime: Double?
  /// What makes an elite of the Long Watch different. Optional so older battles decode.
  var trait: Trait?
  /// Veiled foes can only be targeted by towers that see them.
  var veiled: Bool { kind.veiled || trait == .veil }
  var wrath: Int {
    get { wrathSpent ?? 0 }
    set { wrathSpent = newValue }
  }
  var stagger: Double {
    get { staggerBuilt ?? 0 }
    set { staggerBuilt = newValue }
  }
  /// A broken boss stands reeling and takes half again as much damage.
  var reeling: Double {
    get { brokenTime ?? 0 }
    set { brokenTime = newValue }
  }
  var surge: Double {
    get { surgeTime ?? 0 }
    set { surgeTime = newValue }
  }
  /// Time before this foe can be knocked back again.
  var steady: Double {
    get { steadyTime ?? 0 }
    set { steadyTime = newValue }
  }
  var blight: Double {
    get { blightTime ?? 0 }
    set { blightTime = newValue }
  }
  var stacks: Int {
    get { blightStacks ?? 0 }
    set { blightStacks = newValue }
  }
  var snare: Double {
    get { snareTime ?? 0 }
    set { snareTime = newValue }
  }
  /// Speed multiplier while snared.
  var snareFactor: Double {
    get { snareSlow ?? 1 }
    set { snareSlow = newValue }
  }
  var ring: Double {
    get { ringTime ?? 0 }
    set { ringTime = newValue }
  }
}

/// Burning ground left by Cinderfield.
struct Hazard: Codable {
  var at: Point
  var radius, time, dps: Double
  /// 0 burning ground, 1 blizzard (chills), 2 static field (shocks), 3 thorns (blight).
  var kind = 0
  /// The Elder's share for the blight a thorn patch lays. Optional so older battles decode.
  var edge: Double?
}

/// Blows still in the air. Each lands when its shot arrives, on whatever stands there by then.
/// Saves keep none: a watch restored mid-fight loses at most a third of a second of blows.
struct Flights: Codable {
  struct Flight {
    var time: Double
    /// The foe a blow is meant for, and its damage before armour, so towers can pass over the doomed.
    var foe: Int?, blow = 0.0
    let land: (inout Battle, Profile, inout [Effect]) -> Void
  }
  var list = [Flight]()
  func incoming(_ id: Int) -> Double { list.reduce(0) { $1.foe == id ? $0 + $1.blow : $0 } }
  init() {}
  init(from decoder: Decoder) {}
  func encode(to encoder: Encoder) throws {
    var c = encoder.singleValueContainer()
    try c.encodeNil()
  }
}

enum Strike {
  case arrows, meteor, freeze, flare, skybolt, phoenix, blizzard, gale, beam
  case roots, wither, peal, gatebell, bolt
}

/// Resolved loss of shield and health, before dead units leave the field.
struct Damage: Equatable {
  enum Delivery: Equatable { case instant, arrow, ember, meteor, arrowstorm, ongoing }
  let id: Int
  let foe: Foe
  let at: Point
  let amount: Double
  let result: AttackResult
  let delivery: Delivery
}

enum Effect {
  case damage(Damage)
  case shot(Int, Point, Point, Tower, Bool)  // fort, from, to, kind, heavy
  case chain(Int, [Point])
  case pulse(Int, Point, Double)
  case blast(Point, Double)
  case strike(Point, Double, Strike)
  case shatter(Point)
  case reaction(Reaction, Point)
  case line(Point, Point, Strike)
  case heal(Point, Double)
  case shieldBreak(Point)
  /// A Siege Ram's shell cracks at half health: its wolves are coming.
  case crack(Point)
  case mercy(Point)
  /// Gear dropped by a falling foe, in its rarity's colour.
  case loot(Point, Rarity)
  case arrival(Foe)
  case supplies(Int)
  case fall(Int, Point, Foe)  // unit, where, kind
  case breach(Point)
  case cast
  /// A kill chain reached a milestone: its count and where the last foe fell.
  case streak(Int, Point)
  /// A tower earned a star: its index and new star count.
  case promote(Int, Int)
  /// A boss crossed a wrath threshold: where, and which phase (1 or 2).
  case wrath(Point, Int)
  /// A boss's stagger broke: it reels and takes extra damage.
  case stagger(Point)
  /// The Bellsong is full and Ascension is ready.
  case songFull
  /// Ascension begins with the Great Bell falling here; the closing peal ends it.
  case ascend(Point, Double)
  case finale
  /// The gate fell low for the first time this watch: the bells answer.
  case lastStand
}

/// A named kill chain milestone.
enum Carnage {
  static let marks = [10, 25, 50, 100, 200]
  static func name(_ count: Int) -> String {
    switch count {
    case ..<25: return "Rampage"
    case ..<50: return "Massacre"
    case ..<100: return "Annihilation"
    case ..<200: return "Bell of Doom"
    default: return "Godlike"
    }
  }
}

enum Phase: Codable { case ready, fighting, won, lost }

/// The costliest foe to reach the gate this wave, kept to explain a defeat.
struct Breach: Codable, Equatable {
  var foe: Foe
  var health: Double
  /// Veiled, and no tower on the field could spot it.
  var unseen: Bool
}

struct Battle: Codable {
  var mission = Mission()
  var phase = Phase.ready
  var gold = Tuning.live.economy.gold, lives = 12, wave = 0, kills = 0
  var forts = [Fort]()
  var units = [Unit]()
  var pending = [Foe]()
  var hazards = [Hazard]()
  static var restTime: Double { Tuning.live.economy.rest }
  var spawnIn = 0.0, cooldown = 0.0, rest = Battle.restTime
  // The payout triggers when the first pack leaves the queue. Persisting the queue also
  // persists the boundary, so saving during the break cannot duplicate a payout.
  var betweenPacks: Bool { phase == .fighting && pending.count == mission.secondPack(wave) }
  var supplies: Int { wave <= 2 ? Tuning.live.economy.earlySupplies : Tuning.live.economy.supplies }
  func clearGold(_ profile: Profile) -> Int {
    (wave <= 2 ? Tuning.live.economy.earlyClear : Tuning.live.economy.clear) + profile.stat(.fortune)
      + Tuning.live.economy.tithe * forts.filter { $0.kind == .sun && $0.has(1, 3) }.count
  }
  var serial = 0
  /// Gate health restored by Halo of Mercy this watch.
  var mercy = 0
  /// The last wave of a Long Watch on which the plain bell mended the gate. Absent everywhere else.
  var mended: Int?
  /// Shared across Archers, including newly built towers. Absent in older battles.
  var galeCooldown: Double?
  var breach: Breach?
  /// SplitMix64 state. Only combat rolls advance it. Older watches start at the road seed.
  var attackState: UInt64?
  /// Gear found this watch, and the seed its drops are drawn from. Optional so older battles decode.
  var found: [Item]?
  var lootSeed: UInt64?
  var flights: Flights?

  // MARK: Glory: the Bellsong, kill chains, Ascension, veterancy and the Last Stand.
  // All optional so older battles decode.

  /// The Bellsong meter, 0 to 100. Kills, crits, reactions and chains fill it.
  var song: Double?
  var bellsong: Double { song ?? 0 }
  static let songMax = 100.0
  var songReady: Bool { bellsong >= Self.songMax }
  /// Kills in the running chain, the time before it lapses and the longest chain this watch.
  var chainCount: Int?, chainClock: Double?, bestChain: Int?
  var chain: Int { (chainClock ?? 0) > 0 ? chainCount ?? 0 : 0 }
  /// Time left in the Eclipse that Ascension brings.
  var eclipse: Double?
  var ascendant: Bool { (eclipse ?? 0) > 0 }
  static let eclipseTime = 8.0
  /// Ascensions called this watch.
  var ascensions: Int?
  /// The Last Stand answers once per watch.
  var stood: Bool?
  /// The next tower tag.
  var forged: Int?
  /// The tower whose attack is resolving, so its kills count towards its stars. Always nil between steps.
  var hand: Int?
  /// How much harder that tower hits if it is an Elder. Always nil between steps.
  var edge: Double?

  /// Holds a blow until its shot arrives.
  private mutating func fly(
    _ time: Double, foe: Int? = nil, blow: Double = 0, _ land: @escaping (inout Battle, Profile, inout [Effect]) -> Void
  ) {
    if flights == nil { flights = Flights() }
    // The blow still belongs to the tower that loosed it when it lands.
    let who = hand, keen = edge
    flights?.list.append(.init(time: time, foe: foe, blow: blow) { b, p, events in
      let prior = (b.hand, b.edge)
      b.hand = who
      b.edge = keen
      land(&b, p, &events)
      (b.hand, b.edge) = prior
    })
  }
  /// Holds a blow for one foe. It lands only if that foe still stands when the shot arrives.
  private mutating func fly(
    _ time: Double, to id: Int, blow: Double, _ land: @escaping (inout Battle, Int, Profile, inout [Effect]) -> Void
  ) {
    fly(time, foe: id, blow: blow) { b, p, events in
      guard let i = b.units.firstIndex(where: { $0.id == id && $0.hp > 0 }) else { return }
      land(&b, i, p, &events)
    }
  }

  private mutating func rollAttack(_ fort: Fort, _ bonus: Int = 0) -> AttackResult {
    let next = (attackState ?? UInt64(mission.id)) &+ 0x9E3779B97F4A7C15
    attackState = next
    var x = next
    x = (x ^ (x >> 30)) &* 0xBF58476D1CE4E5B9
    x = (x ^ (x >> 27)) &* 0x94D049BB133111EB
    return fort.result(roll: Int((x ^ (x >> 31)) % 10_000), bonus: bonus)
  }

  var layout: Layout { mission.land.layout }
  var silenced: Bool { mission.hard && mission.land == .vault }
  var finished: Bool { phase == .won || phase == .lost }
  var next: Int { min(mission.waves, wave + (phase == .ready ? 1 : 0)) }
  /// The foe that defines the next wave's problem, for its preview.
  var incoming: Foe {
    switch mission.formation(next) {
    case .boss: return .boss
    case .rush: return .wolf
    case .column: return .golem
    case .veil: return .shade
    case .sky: return .wisp
    case .escort: return .mender
    case .carrier: return .ram
    case .file, .packs: return mission.pattern(next)[0]
    }
  }
  var preview: String {
    let wave = incoming == .boss
      ? (next == mission.waves ? mission.lord : mission.land.boss) + " • " + mission.land.power
      : mission.formation(next).hint
    // A Long Watch names the elite marching in the wave, so the answer can be built before it starts.
    let elites = mission.elites(next)
    if elites.count > 1 { return wave + "\nChampions: " + elites.map(\.name).joined(separator: " and ") }
    return elites.first.map { wave + "\nChampion: " + $0.hint } ?? wave
  }
  var gloom: Bool { mission.delve && mission.land == .vale }

  /// A specific reason for the last leak, so a retry starts from a hypothesis.
  var diagnosis: String {
    guard let b = breach else { return "Build near a crossing to cover both lanes." }
    let health = Int((b.health * 100).rounded())
    if b.foe == .boss { return "\(wave == mission.waves ? mission.lord : mission.land.boss) reached the gate at \(health)% health. Save a skill and stack damage near the gate." }
    if b.unseen { return "\(b.foe.name)s slipped past unseen. Dawn and Hawkeye Archers can spot them." }
    if b.foe.flies && forts.allSatisfy({ $0.kind == .kiln || $0.kind == .rime }) {
      return "Wisps flew over. Ember and Frost can’t reach the sky."
    }
    if b.health > 0.75 { return "A \(b.foe.name) reached the gate almost untouched. Cover its lane earlier." }
    return "A \(b.foe.name) reached the gate at \(health)% health. \(b.foe.hint)."
  }

  func route(_ u: Unit) -> Road {
    let l = layout
    let lane = min(u.lane, l.paths.count - 1)
    return u.kind.flies ? l.skies[lane] : l.paths[lane]
  }
  func position(_ u: Unit) -> Point { route(u).at(u.distance) }
  func remaining(_ u: Unit) -> Double { route(u).length - u.distance }

  // MARK: Placement and upgrades

  /// Range for a tower of this kind standing here, before support auras.
  func reach(_ kind: Tower, at p: Point, ranks: [Int] = [0, 0], elder: Bool = false, _ profile: Profile) -> Double {
    var r = kind.range
    if elder { r *= Tuning.live.march.elderReach }
    if kind == .archer && ranks[0] >= 2 { r *= 1.3 }
    if kind == .rime && ranks[1] >= 1 { r *= 1.3 }
    if kind == .rime && profile.rune(.rime) == .glacial { r *= 1.15 }
    if kind == .sun && profile.rune(.sun) == .glass { r *= 1.1 }
    if kind == .ballista && profile.rune(.ballista) == .rails { r *= 1.15 }
    if kind == .belfry && profile.rune(.belfry) == .bronze { r *= 1.15 }
    if profile.wears(.compass) { r *= 1.12 }
    r *= 1 + Double(profile.stat(.reach)) / 100
    if gloom { r *= 0.85 }
    if layout.ground(p) == .rise { r *= 1.15 }
    return r
  }
  func reach(_ i: Int, _ profile: Profile) -> Double {
    let f = forts[i]
    return reach(f.kind, at: f.at, ranks: f.ranks, elder: f.isElder, profile) * (aura(i).sight ? 1.1 : 1)
  }

  /// Support from nearby Dawn Beacons, Stormcallers and Vespers belfries.
  func aura(_ i: Int) -> (haste: Double, sight: Bool, crit: Int) {
    var inspire = false
    var caller = false
    var sight = false
    var vespers = false
    let here = forts[i].at
    for f in forts {
      let d = f.at.distance(here)
      if f.kind == .sun && d <= 200 {
        if f.has(1, 1) { inspire = true }
        if f.has(1, 2) { sight = true }
      }
      if f.kind == .storm && f.has(1, 3) && d <= 220 { caller = true }
      if f.kind == .belfry && f.has(0, 2) && d <= 220 { vespers = true }
    }
    return ((inspire ? 1.15 : 1) * (caller ? 1.2 : 1), sight, vespers ? 10 : 0)
  }

  func canPlace(_ kind: Tower, at p: Point) -> Bool {
    switch layout.ground(p) {
    case .blocked: return false
    case .water: if kind != .rime { return false }
    default: break
    }
    return !forts.contains { $0.at.distance(p) < Layout.footprint * 2 }
  }

  @discardableResult
  mutating func build(_ kind: Tower, at p: Point, profile: Profile) -> Bool {
    guard !finished, gold >= kind.cost, profile.has(kind), canPlace(kind, at: p) else {
      return false
    }
    var fort = Fort(kind: kind, at: p)
    forged = (forged ?? 0) + 1
    fort.tag = forged
    forts.append(fort)
    gold -= kind.cost
    return true
  }
  mutating func sell(_ i: Int, _ p: Profile) {
    guard !finished, forts.indices.contains(i) else { return }
    gold += refund(forts.remove(at: i), p)
  }
  func refund(_ f: Fort, _ p: Profile) -> Int {
    wave == 0 || p.wears(.ossuary) ? f.spent : Int(Double(f.spent) * Tuning.live.economy.refund)
  }

  // MARK: The Elder rite

  /// Why a tower can or can't take the Elder rite right now.
  enum Rite: Equatable {
    /// Not this watch: the rite belongs to the Long Watch and the training yard.
    case closed
    case taken, needsPath
    /// Opens at this wave.
    case early(Int)
    /// Another tower of this kind already stands as Elder.
    case rival
    case poor(Int), ready(Int)
  }
  /// Late in a Long Watch, one tower of each kind may be raised to Elder once a path is finished.
  /// An Elder hits harder, reaches farther and works faster. Choosing which tower to crown, and
  /// saving for it while the waves grow, is the long game.
  func rite(_ i: Int) -> Rite {
    guard mission.long || mission.sandbox, forts.indices.contains(i) else { return .closed }
    let f = forts[i]
    if f.isElder { return .taken }
    if forts.contains(where: { $0.kind == f.kind && $0.isElder }) { return .rival }
    if f.ranks.max() != 3 { return .needsPath }
    let opens = Tuning.live.march.elderWave
    if !mission.sandbox && next < opens { return .early(opens) }
    let cost = Tuning.live.towers[f.kind.index].elder
    return gold >= cost ? .ready(cost) : .poor(cost)
  }
  @discardableResult
  mutating func ordain(_ i: Int) -> Bool {
    guard !finished, case .ready(let cost) = rite(i) else { return false }
    gold -= cost
    forts[i].elder = true
    forts[i].spent += cost
    return true
  }
  @discardableResult
  mutating func upgrade(_ i: Int, _ path: Int) -> Bool {
    guard !finished, forts.indices.contains(i), let u = forts[i].next(path), gold >= u.cost else {
      return false
    }
    gold -= u.cost
    forts[i].ranks[path] += 1
    forts[i].spent += u.cost
    return true
  }
  mutating func start() {
    guard phase == .ready, !forts.isEmpty else { return }
    phase = .fighting
    wave += 1
    breach = nil
    pending = mission.lineup(wave)
    spawnIn = 0
  }

  // MARK: Status effects

  private mutating func chill(
    _ i: Int, _ time: Double, _ p: Profile, _ events: inout [Effect], power: Double = 0.5,
    full: Bool = false, rank: Int = 0
  ) {
    let boss = units[i].kind == .boss
    if boss && mission.land == .vault { return }
    if units[i].trait == .rime { return }
    if units[i].react <= 0 {
      if units[i].burn > 0 { return react(.thermal, i, p, &events) }
      if units[i].shock > 0 { react(.superconduct, i, p, &events) }
    }
    let factor = boss && !full ? max(power, 0.8) : power
    units[i].slow = units[i].chill > 0 ? min(units[i].slow, factor) : factor
    units[i].frostRank = max(units[i].chill > 0 ? units[i].frostRank ?? 0 : 0, rank)
    units[i].chill = max(units[i].chill, time * (p.pieces(.rimeward) >= 2 ? 1.3 : 1))
  }
  private mutating func stun(_ i: Int, _ time: Double) {
    guard !units[i].kind.heavy else {
      // Bosses shrug off stuns, but each one rattles them towards a break.
      if units[i].kind == .boss { units[i].stagger += 3 + time * 5 }
      return
    }
    units[i].stun = max(units[i].stun, time * (1 - grit))
  }
  /// Hearts a foe of this wave takes at the gate.
  func toll(_ kind: Foe) -> Int { mission.toll(kind, wave: wave) }
  /// How far the foes of a Long Watch have hardened against slows, stuns and pushback: nothing
  /// until the first boss falls, then a little more each wave. Control still works late in the
  /// watch, but it can no longer hold a road on its own.
  var grit: Double { mission.grit(at: wave) }
  /// How much faster the foes of a Long Watch march this wave.
  var quickening: Double { mission.haste(at: wave) }
  /// Fills the Bellsong. It does not fill while the Eclipse it brings is still burning.
  private mutating func sing(_ amount: Double) {
    guard !ascendant else { return }
    let fade = mission.long ? 1 / (1 + Tuning.live.march.songFade * Double(max(0, wave - 1))) : 1
    song = min(Self.songMax, bellsong + amount * fade)
  }
  /// Ashfall foes can't burn. Fire meeting chill or shock reacts instead of burning.
  private mutating func ignite(
    _ i: Int, _ time: Double, _ dps: Double, _ p: Profile, _ events: inout [Effect]
  ) {
    if mission.hard && mission.land == .abbey { return }
    if units[i].react <= 0 {
      if units[i].chill > 0 { return react(.thermal, i, p, &events) }
      if units[i].shock > 0 { return react(.overload, i, p, &events) }
    }
    // An Elder's fire burns hotter for as long as its own blow would have burned. A plain tower
    // that keeps the fire alight after that keeps a plain fire.
    if units[i].burn <= 0 { (units[i].kindle, units[i].kindleFor) = (nil, nil) }
    if let edge {
      units[i].kindle = max(units[i].kindle ?? 1, edge)
      units[i].kindleFor = max(units[i].kindleFor ?? 0, time)
    }
    units[i].burn = max(units[i].burn, time)
    units[i].burnDPS = max(units[i].burnDPS, dps * (p.pieces(.pyre) >= 2 ? 1.25 : 1))
  }
  /// A lightning strike reacts with fire or ice already on the foe.
  private mutating func electrify(_ i: Int, _ p: Profile, _ events: inout [Effect]) {
    guard units[i].react <= 0 else { return }
    if units[i].burn > 0 {
      react(.overload, i, p, &events)
    } else if units[i].chill > 0 {
      react(.superconduct, i, p, &events)
    }
  }
  private mutating func sear(_ i: Int, _ time: Double) {
    units[i].sear = max(units[i].sear, time)
  }
  /// Blight stacks up to a cap, refreshes on each hit and stops healing.
  private mutating func blight(_ i: Int, _ add: Int, cap: Int, _ p: Profile, by share: Double? = nil) {
    guard units[i].hp > 0 else { return }
    units[i].stacks = max(units[i].stacks, min(cap, units[i].stacks + add))
    let time: Double = p.rune(.thorn) == .nettle ? 6 : 4
    units[i].blight = max(units[i].blight, time)
    // An Elder's rot, or that of a thorn patch an Elder laid, lasts as long as its own blight
    // would have. Plain Thorns that refresh the blight after that leave a plain rot.
    if let share = share ?? edge {
      units[i].venom = max(units[i].venom ?? 1, share)
      units[i].venomFor = max(units[i].venomFor ?? 0, time)
    }
  }
  /// The Elder's share of the blow being resolved, for fire, rot and burning ground it leaves behind.
  private var might: Double { edge ?? 1 }
  private mutating func snare(_ i: Int, _ time: Double, _ factor: Double) {
    units[i].snareFactor = units[i].snare > 0 ? min(units[i].snareFactor, factor) : factor
    units[i].snare = max(units[i].snare, time)
  }
  /// Pushes a foe back along its road. Bosses and rams hold their ground. A foe recovers for 1.6s
  /// before it can be knocked again, and a push undoes at most 60% of the ground gained since the
  /// last one, so stacked bells and slows can delay a foe but never hold it forever.
  private mutating func knock(_ i: Int, _ amount: Double, force: Bool = false) {
    // A boss holds its ground, but every blow meant to move it rattles it towards a break.
    if units[i].kind == .boss && amount > 0 { units[i].stagger += 2 + amount / 10 }
    guard !units[i].kind.heavy, amount > 0, force || units[i].steady <= 0 else { return }
    let amount = amount * (1 - grit)
    let gained = units[i].heldAt.map { max(0, units[i].distance - $0) * 0.6 } ?? amount
    units[i].distance = max(0, units[i].distance - min(amount, gained))
    units[i].heldAt = units[i].distance
    units[i].steady = Self.recovery
  }
  static let recovery = 1.6
  static let blightDPS = 6.0

  /// Elemental reactions reward towers placed to work together.
  private mutating func react(_ r: Reaction, _ i: Int, _ p: Profile, _ events: inout [Effect]) {
    guard units[i].react <= 0, units[i].hp > 0 else { return }
    units[i].react = 0.5
    let at = position(units[i])
    events.append(.reaction(r, at))
    sing(r == .pinpoint ? 0.6 : 2.5)
    if units[i].kind == .boss { units[i].stagger += 10 }
    if r == .pinpoint { return }
    let near = units.indices.filter { units[$0].hp > 0 && position(units[$0]).distance(at) <= 110 }
    switch r {
    case .thermal:
      units[i].burn = 0
      units[i].chill = 0
      let damage = 20 + units[i].maxHP * (units[i].kind == .boss ? 0.02 : 0.06)
      hurt(i, damage, nil, p, &events)
      for j in near where j != i && position(units[j]).distance(at) <= 75 { hurt(j, damage * 0.5, nil, p, &events) }
    case .superconduct:
      for j in near {
        units[j].brittle = max(units[j].brittle, 3)
        hurt(j, 12, nil, p, &events)
      }
    case .overload:
      units[i].burn = 0
      for j in near where position(units[j]).distance(at) <= 95 {
        hurt(j, 30, nil, p, &events)
        if !units[j].kind.flies { knock(j, 35) }
      }
    case .pinpoint:
      break
    }
  }
  /// Foes on the segment from a towards b, extended to its full length.
  private func inLine(_ a: Point, _ b: Point, length: Double, width: Double, _ positions: [Point])
    -> (end: Point, hits: [Int])
  {
    let dx = b.x - a.x, dy = b.y - a.y
    let norm = max(1, (dx * dx + dy * dy).squareRoot())
    let ux = dx / norm, uy = dy / norm
    let end = Point(a.x + ux * length, a.y + uy * length)
    let hits = units.indices.filter { i in
      let q = positions[i]
      let t = (q.x - a.x) * ux + (q.y - a.y) * uy
      guard t >= 0, t <= length, units[i].hp > 0 else { return false }
      return abs((q.x - a.x) * uy - (q.y - a.y) * ux) <= width
    }
    return (end, hits)
  }

  /// Hero spells and ongoing damage already bypass armour and shields.
  private mutating func applyDamage(
    _ i: Int, _ amount: Double, _ events: inout [Effect], absorbed: Double = 0,
    result: AttackResult = .hit, delivery: Damage.Delivery = .instant
  ) {
    guard units[i].hp > 0 else { return }
    let loss = min(units[i].hp, amount) + absorbed
    units[i].hp -= amount
    guard loss > 0 || result == .miss else { return }
    events.append(.damage(Damage(id: units[i].id, foe: units[i].kind, at: position(units[i]),
      amount: loss, result: result, delivery: delivery)))
  }

  /// Applies resistances and vulnerabilities. Kinds: archer = arrows, sun = holy.
  private mutating func hurt(
    _ i: Int, _ amount: Double, _ source: Tower?, _ p: Profile, _ events: inout [Effect],
    pierce: Bool = false, result: AttackResult = .hit, delivery: Damage.Delivery = .instant
  ) {
    guard units[i].hp > 0 else { return }
    if result == .miss { return applyDamage(i, 0, &events, result: .miss, delivery: delivery) }
    let foe = units[i].kind
    var d = amount * result.multiplier
    var pierce = pierce
    if source == .archer && units[i].sear > 0 {
      d *= 1.3
      pierce = true
    }
    if source == .archer && mission.hard && mission.land == .vale { d *= 0.6 }
    if source == .archer && !pierce && !p.wears(.brand) { d *= foe.armour }
    // Elites of the Long Watch. Plate turns arrows, bolts, barbs and bells; fire thaws the Rimebound.
    if let trait = units[i].trait {
      if trait == .iron && !pierce, let source, [.archer, .ballista, .thorn, .belfry].contains(source) {
        d *= Tuning.live.march.plate
      }
      if trait == .rime && source == .kiln { d *= Tuning.live.march.thaw }
    }
    // An Elder's blows land harder.
    if source != nil, let edge { d *= edge }
    if foe == .shade && source != .archer && source != .sun { d *= 0.65 }
    if foe == .boss && mission.land == .vale && units[i].hp > units[i].maxHP / 2 && source != .sun {
      d *= 0.85
    }
    // Gear: general and family damage, then set bonuses.
    if let source {
      d *= 1 + Double(p.stat(.might) + p.stat(.affinity, source)) / 100
      if result == .critical && p.pieces(.huntsman) >= 2 { d *= 1.75 / 1.5 }
    }
    if units[i].burn > 0 && p.pieces(.pyre) >= 3 { d *= 1.1 }
    if units[i].chill > 0 {
      if units[i].brittle > 0 { d *= 1.2 }
      if p.wears(.deepCold) { d *= 1.15 }
      if p.pieces(.rimeward) >= 3 { d *= 1.1 }
      if source == .archer && p.wears(.prism) { d *= 1.6 }
    }
    if units[i].shock > 0 { d *= 1.15 }
    if units[i].ring > 0 { d *= 1.15 }
    if units[i].blight > 0 && forts.contains(where: { $0.kind == .thorn && $0.has(0, 2) }) { d *= 1.3 }
    // A broken boss reels and takes half again as much.
    if units[i].reeling > 0 { d *= 1.5 }
    if source != nil {
      units[i].last = source
      // The kill, if this blow is the last, counts towards this tower's next star.
      if let hand { units[i].slayer = hand }
      if result.critical { sing(result == .deadshot ? 1.5 : 0.25) }
    }
    if foe == .boss {
      units[i].stagger += d / units[i].maxHP * 35 + (result == .deadshot ? 14 : result.critical ? 2 : 0)
    }
    var absorbed = 0.0
    if units[i].shield > 0 {
      // Bodkin pierces armour. Only Pinpoint gets full arrow damage against bronze.
      let factor = source == .storm || source == .ballista ? 2.0 : source == .archer && units[i].sear <= 0 ? 0.5 : 1
      absorbed = min(units[i].shield, d * factor)
      units[i].shield -= absorbed
      d -= absorbed / factor
    }
    applyDamage(i, max(0, d), &events, absorbed: absorbed, result: result, delivery: delivery)
  }

  // MARK: The Warden's skill

  /// The skill comes from the weapon. Its effect, Focus and the Bellwarden set shape it.
  mutating func cast(_ p: Profile) -> [Effect] {
    guard phase == .fighting, cooldown <= 0, !units.isEmpty else { return [] }
    if silenced { return [] }
    var events = [Effect.cast]
    let arm = p.arm
    let focus = Double(p.stat(.focus))
    let vestments = p.pieces(.bellwarden)
    var wait = (p.wears(.echo) ? 15.0 : 20) - (vestments >= 2 ? 2 : 0)
    if p.wears(.quickdraw) { wait -= 5 }
    if p.wears(.wellspring) { wait -= 4 }
    wait *= max(0.5, 1 - focus / 100)
    if mission.delve && mission.land == .vault { wait *= 1.5 }
    cooldown = wait
    let power = (1 + focus / 100) * (vestments >= 3 ? 1.3 : 1)
    let first = !p.wears(arm.form)
    // The plain bell mends the gate: two hearts a cast on a road. Over forty waves that is seventy
    // casts, so on a Long Watch it mends less, and once a wave.
    if arm == .bell && first && !(mission.long && mended == wave) {
      lives = min(12, lives + (mission.long ? Tuning.live.march.mend : 2))
      if mission.long { mended = wave }
    }
    if p.wears(.shard) { gold += 15 }
    let targets = units.indices.sorted { remaining(units[$0]) < remaining(units[$1]) }
    var struck = Set<Int>()
    for (rank, i) in targets.enumerated() {
      let boss = units[i].kind == .boss
      switch arm {
      case .bell:
        applyDamage(i, ((first ? 30 : 60) + (boss && p.wears(.toll) ? 150 : 0)) * power, &events)
        stun(i, p.wears(.bulwark) ? 3.5 : 2)
        if p.wears(.chime) { chill(i, 4, p, &events) }
        if p.wears(.tithe) { gold += 1 }
      case .bow:
        guard !first || rank < 4 else { continue }
        applyDamage(i, (!first ? 65 : boss ? 200 : 100) * power, &events)
        struck.insert(units[i].id)
        if p.wears(.pinning) { stun(i, 1.5) }
        if p.wears(.snare) { chill(i, 4, p, &events) }
      case .staff:
        if units[i].chill > 0 || !first { applyDamage(i, 90 * power, &events) }
        if first { stun(i, 3) }
        chill(i, 6, p, &events)
        if p.wears(.undertow), !units[i].kind.heavy { units[i].distance = max(0, units[i].distance - 90 * (1 - grit)) }
      }
    }
    if p.wears(.bounty) {
      gold += 3 * units.filter { $0.hp <= 0 && struck.contains($0.id) }.count
    }
    reap(&events, p)
    return events
  }

  // MARK: Ascension

  /// Spends a full Bellsong. The Great Bell falls on the thickest pack, silencing the field,
  /// then for eight seconds every tower fires twice as fast and every hit is critical.
  /// A closing peal tolls every foe when the Eclipse ends.
  mutating func ascend(_ p: Profile) -> [Effect] {
    guard phase == .fighting, songReady, !ascendant, !units.isEmpty else { return [] }
    var events = [Effect]()
    song = 0
    eclipse = Self.eclipseTime
    ascensions = (ascensions ?? 0) + 1
    let positions = units.map(position)
    let pool = units.indices.filter { units[$0].hp > 0 }
    let centre = densest(pool, positions, 170).map { positions[$0] } ?? positions[0]
    events.append(.ascend(centre, 190))
    for i in pool {
      let near = positions[i].distance(centre) <= 190
      let boss = units[i].kind == .boss
      if near {
        // A share of health, so the bell matters on the hundredth wave as on the first.
        applyDamage(i, units[i].maxHP * (boss ? 0.08 : units[i].kind.heavy ? 0.25 : 0.45) + 60, &events,
          result: .critical, delivery: .meteor)
        if boss { units[i].stagger += 35 }
      }
      // The toll silences the field: foes reel, the nearest longest.
      if !units[i].kind.heavy { units[i].stun = max(units[i].stun, near ? 2 : 1) }
    }
    reap(&events, p)
    return events
  }

  /// The Eclipse ends with a peal across the whole field.
  private mutating func finale(_ p: Profile, _ events: inout [Effect]) {
    events.append(.finale)
    for i in units.indices where units[i].hp > 0 {
      let boss = units[i].kind == .boss
      applyDamage(i, units[i].maxHP * (boss ? 0.04 : 0.12) + 25, &events, delivery: .meteor)
      knock(i, 50, force: true)
    }
  }

  /// A falling foe may drop gear. Drops draw from the watch's own seed and the foe's serial,
  /// so they never disturb combat rolls. Bosses past the Pilgrimages drop set armour.
  private mutating func drop(_ u: Unit, _ at: Point, _ p: Profile, _ events: inout [Effect]) {
    var mix = Mix(state: (lootSeed ?? UInt64(mission.id)) ^ (UInt64(u.id) &* 0xD6E8_FEB8_6659_FD93))
    guard mix.below(1000) < u.kind.loot else { return }
    let (ilvl, band) = (mission.itemLevel(wave), mission.band(wave))
    var item = Item.roll(mix.next(), ilvl: ilvl, band: band, floor: mission.lootFloor(u.kind, wave: wave))
    if u.kind == .boss && band >= 1 {
      item = p.setPiece(mix.next(), ilvl: ilvl, rarity: item.rarity, pending: found ?? [])
    }
    found = (found ?? []) + [item]
    events.append(.loot(at, item.rarity))
  }

  private mutating func reap(_ events: inout [Effect], _ p: Profile) {
    var born = [Unit]()
    guard units.contains(where: { $0.hp <= 0 }) else { return }
    let tithes = forts.indices.filter { forts[$0].kind == .sun && forts[$0].has(1, 3) }
    let phoenix = p.rune(.kiln) == .phoenix
    let halo = p.rune(.sun) == .halo
    let withering = forts.contains { $0.kind == .thorn && $0.has(0, 3) }
    var flames = [Point]()
    var bursts = [Point]()
    for u in units where u.hp <= 0 {
      let at = position(u)
      events.append(.fall(u.id, at, u.kind))
      kills += 1
      // The tower that struck last earns the kill and, in time, its stars.
      var legend = false
      if let tag = u.slayer, let k = forts.firstIndex(where: { $0.tag == tag }) {
        let before = forts[k].stars
        legend = before == 3
        forts[k].slain = forts[k].kills + 1
        if forts[k].stars > before { events.append(.promote(k, forts[k].stars)) }
      }
      // Kills close together build a chain. Each milestone rings out and feeds the Bellsong.
      let count = (chainClock ?? 0) > 0 ? (chainCount ?? 0) + 1 : 1
      chainCount = count
      chainClock = 1.6
      bestChain = max(bestChain ?? 0, count)
      if Carnage.marks.contains(count) {
        events.append(.streak(count, at))
        sing(Double(Carnage.marks.firstIndex(of: count)! + 1) * 4)
      }
      sing((u.kind == .boss ? 18 : u.kind == .ram ? 6 : u.kind == .golem || u.kind == .warden ? 1.6 : 1) * (legend ? 2 : 1))
      let bounty = u.kind.bounty + (u.trait == nil ? 0 : Tuning.live.march.eliteBounty)
      gold += mission.tier == 2 && !mission.long ? max(1, bounty - 1) : bounty
      if tithes.contains(where: { forts[$0].at.distance(at) <= reach($0, p) }) { gold += 1 }
      if phoenix && u.burn > 0 { flames.append(at) }
      if withering && u.blight > 0 { bursts.append(at) }
      if halo && u.last == .sun && mercy < 3 && lives < 12 {
        mercy += 1
        lives += 1
        events.append(.mercy(at))
      }
      if !mission.sandbox { drop(u, at, p, &events) }
      if u.kind == .ram {
        // The shell breaks where it dies. An early break leaves the most road to catch the wolves.
        events.append(.arrival(.wolf))
        for offset in [-30.0, -10.0, 10.0, 30.0] {
          serial += 1
          let hp = Foe.wolf.hp * u.maxHP / Foe.ram.hp
          born.append(
            Unit(id: serial, kind: .wolf, maxHP: hp, hp: hp, lane: u.lane,
              distance: min(max(0, u.distance + offset), route(u).length - 1), stun: 0.5))
        }
      }
      if u.kind == .golem {
        // Golems break into two golemlings, so area damage and pierce both matter.
        events.append(.arrival(.golemling))
        for offset in [-14.0, 14.0] {
          serial += 1
          let hp = Foe.golemling.hp * u.maxHP / Foe.golem.hp
          born.append(
            Unit(id: serial, kind: .golemling, maxHP: hp, hp: hp, lane: u.lane,
              distance: max(0, u.distance + offset), chill: u.chill, stun: 0.3, slow: u.slow, frostRank: u.frostRank))
        }
      }
    }
    units.removeAll { $0.hp <= 0 }
    units += born
    // Phoenix fire spreads from burning deaths. New deaths are reaped on the next tick.
    for at in flames.prefix(4) {
      events.append(.strike(at, 85, .phoenix))
      for i in units.indices where position(units[i]).distance(at) <= 85 {
        hurt(i, 30, .kiln, p, &events)
        ignite(i, 3, 10, p, &events)
      }
    }
    // Withering spreads blight from blighted deaths.
    for at in bursts.prefix(4) {
      events.append(.strike(at, 130, .wither))
      for i in units.indices where position(units[i]).distance(at) <= 130 { blight(i, 5, cap: 5, p) }
    }
  }

  // MARK: Simulation

  /// Picks a target for a tower using its aim, among foes it can see within reach.
  /// Road per second, slowed by chill and snares.
  private func pace(_ u: Unit) -> Double {
    // A hardened foe keeps part of its pace through chill and snares. Written so that no grit
    // leaves the slow exactly as it was: every other road must march to the same bit as before.
    let grit = grit
    return u.kind.speed * (mission.tier == 1 && !mission.long ? Tuning.live.roads.haste : 1) * quickening
      * (mission.long ? Tuning.live.march.stride[mission.land.index] : 1)
      * (u.chill > 0 ? u.slow + (1 - u.slow) * grit : 1) * (u.snare > 0 ? u.snareFactor + (1 - u.snareFactor) * grit : 1)
  }
  /// Where a foe will be once a lobbed shot lands, so shells and spells fall on it, not behind it.
  private func lead(_ i: Int, _ time: Double) -> Point {
    var u = units[i]
    if u.stun <= 0 { u.distance += time * pace(u) }
    return position(u)
  }
  private func target(_ f: Fort, _ pool: [Int], _ positions: [Point]) -> Int? {
    // Pass over foes that blows already in the air will kill, unless no one else is in reach.
    let live = flights.map { air in pool.filter { units[$0].hp + units[$0].shield > air.incoming(units[$0].id) } } ?? pool
    let pool = live.isEmpty ? pool : live
    switch f.aim {
    case .first: return pool.min { remaining(units[$0]) < remaining(units[$1]) }
    case .last: return pool.max { remaining(units[$0]) < remaining(units[$1]) }
    case .strong: return pool.max { units[$0].hp < units[$1].hp }
    case .close: return pool.min { positions[$0].distance(f.at) < positions[$1].distance(f.at) }
    case .weak: return pool.min { units[$0].hp + units[$0].shield < units[$1].hp + units[$1].shield }
    }
  }
  /// The foe with the most others within a radius of it.
  private func densest(_ pool: [Int], _ positions: [Point], _ radius: Double) -> Int? {
    pool.max { a, b in
      pool.filter { positions[$0].distance(positions[a]) <= radius }.count
        < pool.filter { positions[$0].distance(positions[b]) <= radius }.count
    }
  }

  // Fixed steps keep targeting and rewards independent of display refresh rate.
  static let step = 1.0 / 30
  mutating func advance(_ profile: Profile) -> [Effect] {
    let dt = Self.step
    if phase == .ready, profile.auto, wave > 0, !forts.isEmpty {
      rest -= dt
      if rest <= 0 { start() }
    }
    guard phase == .fighting else { return [] }
    var events = [Effect]()
    let fullBefore = songReady
    cooldown = max(0, cooldown - dt)
    if let clock = chainClock { chainClock = clock > dt ? clock - dt : nil }
    if let left = eclipse {
      eclipse = left > dt ? left - dt : nil
      if eclipse == nil { finale(profile, &events) }
    }
    if let galeCooldown { self.galeCooldown = galeCooldown > dt ? galeCooldown - dt : nil }
    spawnIn -= dt
    if spawnIn <= 0, !pending.isEmpty {
      let kind = pending.removeFirst()
      // A queue restored from an older save can be longer than the current lineup.
      let k = max(0, mission.totalArrivals(wave) - pending.count - 1)
      serial += 1
      let hp = mission.spawnHealth(kind, wave: wave)
      // Groups of three alternate between lanes. A tight pack keeps to one lane.
      let group = mission.formation(wave) == .packs ? k / 6 : k / 3
      let lane = group % layout.paths.count
      let trait = mission.trait(wave, arrival: k, kind)
      let full = hp * (trait == nil ? 1 : Tuning.live.march.eliteHealth)
      var u = Unit(id: serial, kind: kind, maxHP: full, hp: full, lane: lane)
      u.shield = full * kind.shield
      u.tick = 1.5
      u.trait = trait
      units.append(u)
      events.append(.arrival(kind))
      if pending.count == mission.secondPack(wave) {
        gold += supplies
        events.append(.supplies(supplies))
        spawnIn += Tuning.live.economy.packGap
      } else {
        spawnIn += mission.gap(wave, after: k)
      }
    }
    let heraldAt = mission.land == .abbey ? units.first { $0.kind == .boss }.map(position) : nil
    let cinders = mission.delve && mission.land == .abbey
    var mends = [Point]()
    let rot = Self.blightDPS * (profile.pieces(.pyre) >= 2 ? 1.25 : 1)
    for i in units.indices {
      guard units[i].hp > 0 else { continue }
      if cinders && units[i].chill <= 0 && units[i].blight <= 0 && units[i].kind != .boss {
        units[i].hp = min(units[i].maxHP, units[i].hp + units[i].maxHP * 0.02 * dt)
      }
      // Trollblood knits itself back together unless blight or fire holds the wound open.
      if units[i].trait == .troll && units[i].blight <= 0 && units[i].burn <= 0 {
        units[i].hp = min(units[i].maxHP, units[i].hp + units[i].maxHP * Tuning.live.march.regrowth * dt)
      }
      if units[i].burn > 0 {
        applyDamage(i, units[i].burnDPS * (units[i].kindle ?? 1) * dt, &events, delivery: .ongoing)
        units[i].burn -= dt
        if let left = units[i].kindleFor {
          units[i].kindleFor = left - dt
          if left <= dt || units[i].burn <= 0 { (units[i].kindle, units[i].kindleFor) = (nil, nil) }
        }
        if units[i].hp <= 0 { continue }
      }
      if units[i].blight > 0 {
        applyDamage(i, Double(units[i].stacks) * rot * (units[i].venom ?? 1) * dt, &events, delivery: .ongoing)
        units[i].blight -= dt
        if let left = units[i].venomFor {
          units[i].venomFor = left - dt
          if left <= dt || units[i].blight <= 0 { (units[i].venom, units[i].venomFor) = (nil, nil) }
        }
        if units[i].blight <= 0 { units[i].stacks = 0 }
        if units[i].hp <= 0 { continue }
      }
      if units[i].kind == .mender {
        units[i].tick -= dt
        if units[i].tick <= 0 {
          units[i].tick = 2.5
          mends.append(position(units[i]))
        }
      }
      let inspired =
        heraldAt.map { position(units[i]).distance($0) < 360 && units[i].kind != .boss } ?? false
      // A broken boss reels in place. A wrathful one surges forward. Its guard keeps behind it.
      let lead = units[i].guarding.flatMap { id in units.first { $0.id == id && $0.hp > 0 } }?.distance
      if units[i].stun <= 0 && units[i].reeling <= 0 {
        let step = lead == nil ? 1 : Foe.boss.speed / units[i].kind.speed
        units[i].distance += dt * pace(units[i]) * (inspired ? 1.24 : 1) * (units[i].surge > 0 ? 1.5 : 1) * step
      }
      if let lead { units[i].distance = min(units[i].distance, max(0, lead - 18)) }
      if units[i].kind == .boss {
        if units[i].reeling > 0 { units[i].reeling = max(0, units[i].reeling - dt) }
        if units[i].surge > 0 { units[i].surge = max(0, units[i].surge - dt) }
        if units[i].stagger > 0 { units[i].stagger = max(0, units[i].stagger - dt) }
      }
      units[i].chill = max(0, units[i].chill - dt)
      units[i].stun = max(0, units[i].stun - dt)
      units[i].shock = max(0, units[i].shock - dt)
      units[i].brittle = max(0, units[i].brittle - dt)
      units[i].sear = max(0, units[i].sear - dt)
      units[i].react = max(0, units[i].react - dt)
      if units[i].snare > 0 { units[i].snare = max(0, units[i].snare - dt) }
      if units[i].ring > 0 { units[i].ring = max(0, units[i].ring - dt) }
      if units[i].steady > 0 { units[i].steady = max(0, units[i].steady - dt) }
    }
    // Menders restore their neighbours, so focusing them first pays off.
    for at in mends {
      events.append(.heal(at, 130))
      // Blight stops a Mender's heal.
      for i in units.indices
      where units[i].hp > 0 && units[i].blight <= 0 && position(units[i]).distance(at) <= 130 {
        let share = units[i].kind == .boss ? 0.015 : 0.06
        units[i].hp = min(units[i].maxHP, units[i].hp + units[i].maxHP * share)
      }
    }
    for u in units where u.hp > 0 && remaining(u) <= 0 {
      if !mission.sandbox { lives = max(0, lives - toll(u.kind)) }
      if u.kind.leak >= breach?.foe.leak ?? 0 {
        let spotted = forts.indices.contains { forts[$0].kind == .sun || (forts[$0].kind == .archer && forts[$0].has(0, 2)) || aura($0).sight }
        breach = Breach(foe: u.kind, health: u.hp / u.maxHP, unseen: u.veiled && u.sear <= 0 && !spotted)
      }
      events.append(.breach(position(u)))
    }
    let l = layout
    units.removeAll { u in
      let lane = min(u.lane, l.paths.count - 1)
      return u.hp > 0 && u.distance >= (u.kind.flies ? l.skies[lane] : l.paths[lane]).length
    }
    if lives == 0 {
      phase = .lost
      return events
    }
    // The first time the gate falls low, the bells answer: the Bellsong fills at once.
    if lives <= 4 && stood != true && !mission.sandbox {
      stood = true
      song = Self.songMax
      events.append(.lastStand)
    }
    let positions = units.map(position)
    for h in hazards.indices {
      hazards[h].time -= dt
      for i in units.indices
      where !units[i].kind.flies && positions[i].distance(hazards[h].at) <= hazards[h].radius {
        applyDamage(i, hazards[h].dps * dt, &events, delivery: .ongoing)
        if hazards[h].kind == 1 { chill(i, 0.4, profile, &events, power: 0.45) }
        if hazards[h].kind == 2 { units[i].shock = max(units[i].shock, 1) }
        if hazards[h].kind == 3 { blight(i, 1, cap: 3, profile, by: hazards[h].edge) }
      }
    }
    hazards.removeAll { $0.time <= 0 }
    if let queue = flights?.list, !queue.isEmpty {
      var landed = [Flights.Flight]()
      flights?.list = queue.compactMap { shot in
        var shot = shot
        shot.time -= dt
        if shot.time > 0 { return shot }
        landed.append(shot)
        return nil
      }
      for shot in landed { shot.land(&self, profile, &events) }
    }

    let frostbite = profile.wears(.frostbite)
    let haste = 1 + Double(profile.stat(.haste)) / 100
    let precision = profile.stat(.precision)
    let hunt = profile.pieces(.huntsman) >= 3
    // Under the Eclipse, every clock runs twice as fast and every hit is critical.
    let surge = ascendant ? 2.0 : 1
    let rite = Tuning.live.march
    for f in forts.indices {
      forts[f].timer -= dt
      forts[f].ability -= dt * surge * (forts[f].isElder ? rite.elderHaste : 1)
      forts[f].charge -= dt * surge
      let fort = forts[f]
      hand = fort.tag
      edge = fort.isElder ? rite.elderMight : nil
      // Skip terrain, aura and targeting work while all three attacks are cooling down.
      let abilityReady = fort.ability <= 0 && (fort.has(0, 3) || fort.has(1, 3))
      let rune = profile.rune(fort.kind)
      let charged = fort.charge <= 0 && rune?.rarity == .legendary
        && (rune != .galeheart || galeCooldown == nil)
      guard !units.isEmpty, fort.timer <= 0 || abilityReady || charged else { continue }
      let s = aura(f)
      let marks = hunt && (fort.kind == .archer || fort.kind == .ballista) ? 5 : 0
      let support = (haste: s.haste * haste * surge * (fort.isElder ? rite.elderHaste : 1), sight: s.sight,
        crit: s.crit + precision + marks + fort.veteranCrit + (ascendant ? 100 : 0))
      // The Elder Bell answers foes at the gate, wherever the Belfry stands.
      if charged && rune == .elderbell { legendary(.elderbell, f, [], [], positions, profile, &events) }
      let radius = reach(fort.kind, at: fort.at, ranks: fort.ranks, elder: fort.isElder, profile) * (support.sight ? 1.1 : 1)
      let groundOnly = fort.kind == .kiln || fort.kind == .rime
      let near = units.indices.filter {
        units[$0].hp > 0 && !(groundOnly && units[$0].kind.flies) && positions[$0].distance(fort.at) <= radius
      }
      if near.isEmpty { continue }
      let sees = fort.kind == .sun || (fort.kind == .archer && fort.has(0, 2)) || support.sight
      let visible = sees ? near : near.filter { !units[$0].veiled || units[$0].sear > 0 }
      if abilityReady { ability(f, near, visible, positions, radius, profile, &events) }
      if let rune, charged, rune != .elderbell {
        legendary(rune, f, near, visible, positions, profile, &events)
      }
      guard fort.timer <= 0 else { continue }
      let delay = fort.kind.delay / support.haste
      switch fort.kind {
      case .archer:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay * (fort.has(1, 2) ? 0.65 : 1)
        forts[f].shots += 1
        var hits = [primary]
        if fort.has(1, 1), let second = target(fort, visible.filter { $0 != primary }, positions) {
          hits.append(second)
        }
        let volley = hits.map { units[$0].id }
        let pierce = fort.has(0, 1)
        let base = fort.kind.damage + (pierce ? 4 : 0)
        for i in hits {
          let result = rollAttack(fort, support.crit)
          events.append(.shot(f, fort.at, positions[i], .archer, result.critical))
          let seek = result != .miss && i == primary && rune == .seeker && forts[f].shots % 6 == 0
          fly(Tower.archer.flight(fort.at, positions[i]), to: units[i].id, blow: base * result.multiplier) { b, i, p, events in
            if seek { b.sear(i, 3) }
            if result != .miss && b.units[i].sear > 0 { b.react(.pinpoint, i, p, &events) }
            b.hurt(i, base, .archer, p, &events, pierce: pierce, result: result, delivery: .arrow)
            guard result != .miss else { return }
            if p.wears(.brand) { b.ignite(i, 2, 6, p, &events) }
            guard rune == .ricochet else { return }
            let from = b.position(b.units[i])
            let spots = b.units.map { u in volley.contains(u.id) || u.hp <= 0 || (!sees && u.veiled && u.sear <= 0) ? nil : b.position(u) }
            guard
              let bounce = spots.indices.filter({ spots[$0] != nil })
                .min(by: { spots[$0]!.distance(from) < spots[$1]!.distance(from) }),
              let to = spots[bounce], to.distance(from) <= 140
            else { return }
            events.append(.shot(-1, from, to, .archer, false))
            b.fly(Tower.archer.flight(from, to), to: b.units[bounce].id, blow: base * 0.35) { b, i, p, events in
              b.hurt(i, base * 0.35, .archer, p, &events, pierce: pierce, delivery: .arrow)
            }
          }
        }
      case .kiln:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay
        var blast = 120.0 * (fort.has(0, 2) ? 1.4 : 1) * (profile.wears(.resin) ? 1.5 : 1)
        blast = min(blast, 240)
        let fall = Tower.kiln.flight(fort.at, fort.at)
        var targets = [(lead(primary, fall), 1.0, blast)]
        if rune == .twin,
          let other = target(
            fort, visible.filter { positions[$0].distance(positions[primary]) > blast }, positions)
        {
          targets.append((lead(other, fall), 0.6, blast * 0.8))
        }
        let crit = support.crit
        for (k, (at, scale, size)) in targets.enumerated() {
          events.append(.shot(k == 0 ? f : -1, fort.at, at, .kiln, k > 0))
          // The field holds this flash until the shell lands.
          events.append(.blast(at, size))
          fly(Tower.kiln.flight(fort.at, at)) { b, p, events in
            for i in b.units.indices
            where !b.units[i].kind.flies && b.units[i].hp > 0 && b.position(b.units[i]).distance(at) <= size {
              let tough = [.golem, .golemling, .boss, .ram].contains(b.units[i].kind)
              let result = b.rollAttack(fort, crit)
              b.hurt(i, fort.kind.damage * scale * (tough && fort.has(1, 1) ? 1.6 : 1), .kiln, p, &events, result: result, delivery: .ember)
              guard result != .miss else { continue }
              if fort.has(0, 1) || rune == .pitch {
                b.ignite(i, 3, 8 + (rune == .pitch ? 4 : 0), p, &events)
              }
              if fort.has(1, 2) { b.stun(i, 0.35) }
              if p.wears(.lantern) { b.chill(i, 1.5, p, &events) }
            }
            if fort.has(0, 3) {
              b.hazards.append(Hazard(at: at, radius: size * 0.8, time: 3, dps: 24 * b.might))
            }
          }
        }
      case .rime:
        forts[f].timer = delay
        forts[f].shots += 1
        let root = rune == .shackle && forts[f].shots % 3 == 0
        events.append(.pulse(f, fort.at, radius))
        let time = 2.4 * (fort.has(1, 2) ? 2 : 1) * (frostbite ? 2 : 1)
        for i in near {
          let result = rollAttack(fort, support.crit)
          hurt(i, fort.kind.damage, .rime, profile, &events, result: result)
          guard result != .miss else { continue }
          chill(i, time, profile, &events, power: fort.has(0, 1) ? 0.35 : 0.5, full: fort.has(1, 2),
            rank: fort.ranks.max() ?? 0)
          if fort.has(0, 2) { units[i].brittle = time }
          if root { stun(i, 0.7) }
          if fort.has(0, 3), !units[i].kind.heavy, units[i].chill > 0,
            units[i].hp > 0, units[i].hp < units[i].maxHP * 0.15
          {
            applyDamage(i, units[i].hp, &events)
            events.append(.shatter(positions[i]))
            for j in units.indices where j != i && positions[j].distance(positions[i]) <= 90 {
              hurt(j, 40, .rime, profile, &events)
            }
          }
        }
      case .storm:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay
        forts[f].shots += 1
        let sky = fort.has(0, 3) && forts[f].shots % 3 == 0
        let forge = rune == .skyforge && forts[f].shots % 5 == 0
        let reachHop = rune == .coil ? 1.15 : 1
        let jumps =
          2 + (fort.has(0, 1) ? 2 : 0) + (profile.wears(.feather) ? 2 : 0) + (rune == .coil ? 1 : 0)
        var struck = [primary]
        var last = primary
        for _ in 0..<jumps {
          // Lightning hops to the nearest unstruck foe, veiled or not.
          let pool = units.indices.filter {
            !struck.contains($0) && units[$0].hp > 0
              && (fort.has(0, 2)
                ? positions[$0].distance(positions[last]) <= 220 * reachHop
                : positions[$0].distance(fort.at) <= radius * reachHop
                  && positions[$0].distance(positions[last]) <= 260 * reachHop)
          }
          guard
            let hop = pool.min(by: {
              positions[$0].distance(positions[last]) < positions[$1].distance(positions[last])
            })
          else { break }
          struck.append(hop)
          last = hop
        }
        events.append(.chain(f, [fort.at] + struck.map { positions[$0] }))
        if sky { events.append(.strike(positions[primary], 60, .skybolt)) }
        for i in struck {
          let power = (fort.has(1, 1) ? 1.5 : 1) * (sky ? 3 : 1) * (forge && i == primary ? 3 : 1)
          let result = rollAttack(fort, support.crit)
          hurt(i, fort.kind.damage * power, .storm, profile, &events, result: result)
          guard result != .miss else { continue }
          electrify(i, profile, &events)
          if fort.has(1, 2) { units[i].shock = 3 }
          if sky { stun(i, 0.5) }
          if forge && i == primary { stun(i, 1) }
          if profile.wears(.censer) { stun(i, 0.4) }
        }
        if rune == .field && hazards.count < 24 {
          hazards.append(Hazard(at: positions[primary], radius: 70, time: 2, dps: 20 * might, kind: 2))
        }
        if forge {
          // The sky bolt leaps to every shocked foe nearby.
          let at = positions[primary]
          let web = units.indices.filter {
            $0 != primary && units[$0].hp > 0 && units[$0].shock > 0 && positions[$0].distance(at) <= 240
          }
          events.append(.strike(at, 80, .skybolt))
          if !web.isEmpty { events.append(.chain(-1, [at] + web.map { positions[$0] })) }
          for i in web { hurt(i, fort.kind.damage * 1.5, .storm, profile, &events) }
        }
      case .sun:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay
        var hits = [primary]
        if profile.wears(.fork),
          let other = visible.filter({ $0 != primary }).max(by: { units[$0].hp < units[$1].hp })
        {
          hits.append(other)
        }
        for i in hits {
          let at = positions[i]
          events.append(.shot(f, fort.at, at, .sun, fort.has(0, 2)))
          let boss = units[i].kind == .boss
          let bonus = (boss && fort.has(0, 1) ? 1.6 : 1) * (boss && profile.wears(.crown) ? 2 : 1)
          let result = rollAttack(fort, support.crit)
          hurt(i, fort.kind.damage * bonus, .sun, profile, &events, result: result)
          guard result != .miss else { continue }
          sear(i, rune == .glass ? 5 : 3)
          if fort.has(0, 2) {
            events.append(.blast(at, 120))
            for j in units.indices where j != i && positions[j].distance(at) <= 120 {
              hurt(j, fort.kind.damage * 0.5, .sun, profile, &events)
            }
          }
        }
      case .thorn:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay
        forts[f].shots += 1
        let cap = fort.has(0, 1) ? 5 : 3
        var hits = [primary]
        if rune == .wildgrowth,
          let other = visible.filter({ $0 != primary && units[$0].hp > 0 })
            .min(by: { positions[$0].distance(positions[primary]) < positions[$1].distance(positions[primary]) }),
          positions[other].distance(positions[primary]) <= 120
        {
          hits.append(other)
        }
        for (k, i) in hits.enumerated() {
          let result = rollAttack(fort, support.crit)
          let from = k == 0 ? fort.at : positions[primary]
          events.append(.shot(k == 0 ? f : -1, from, positions[i], .thorn, result.critical))
          fly(Tower.thorn.flight(from, positions[i]), to: units[i].id, blow: fort.kind.damage * result.multiplier) { b, i, p, events in
            b.hurt(i, fort.kind.damage, .thorn, p, &events, result: result, delivery: .arrow)
            guard result != .miss else { return }
            b.blight(i, fort.has(0, 1) ? 2 : 1, cap: cap, p)
            if fort.has(1, 1) { b.snare(i, 1.5, 0.75) }
          }
        }
        if fort.has(1, 2) && forts[f].shots % 3 == 0 && hazards.count < 24 {
          hazards.append(Hazard(at: positions[primary], radius: 70, time: 3, dps: 8 * might, kind: 3, edge: edge))
        }
      case .ballista:
        guard let primary = target(fort, visible, positions) else { continue }
        forts[f].timer = delay * (fort.has(1, 1) ? 0.7 : 1)
        let lance = fort.lanceReady
        forts[f].shots += 1
        var aims = [primary]
        if fort.has(1, 2), let second = target(fort, visible.filter { $0 != primary }, positions) {
          aims.append(second)
        }
        for (k, aim) in aims.enumerated() {
          bolt(f, toward: positions[aim], length: radius, width: lance ? 56 : 30, power: lance ? 3 : 1,
            knock: lance ? 60 : 0, pin: true, source: k == 0 ? f : -1, crit: support.crit, profile, positions, &events)
        }
      case .belfry:
        forts[f].timer = delay
        forts[f].shots += 1
        let requiem = fort.has(1, 3) && forts[f].shots % 3 == 0
        events.append(.pulse(f, fort.at, radius))
        let push = 32 * (fort.has(1, 1) ? 1.6 : 1)
        for i in near {
          let result = rollAttack(fort, support.crit)
          hurt(i, fort.kind.damage + (fort.has(1, 1) ? 6 : 0), .belfry, profile, &events, result: result)
          guard result != .miss else { continue }
          knock(i, push)
          if fort.has(0, 1) { units[i].ring = 2 }
          if fort.has(1, 2) { snare(i, 2, 0.75) }
          if requiem { stun(i, 1) }
          if rune == .sanctus { sear(i, 2) }
        }
      }
    }
    hand = nil
    edge = nil
    wrath(profile, &events)
    for i in units.indices where units[i].shield <= 0 && units[i].kind.shield > 0 && !units[i].broke {
      units[i].broke = true
      events.append(.shieldBreak(position(units[i])))
    }
    for i in units.indices
    where units[i].kind == .ram && !units[i].broke && units[i].hp > 0 && units[i].hp < units[i].maxHP / 2 {
      units[i].broke = true
      events.append(.crack(position(units[i])))
    }
    reap(&events, profile)
    if pending.isEmpty && units.isEmpty {
      phase = wave == mission.waves ? .won : .ready
      rest = Self.restTime
      hazards.removeAll()
      flights = nil
      if phase == .ready { gold += clearGold(profile) }
      cooldown = max(0, cooldown - 6)
      // The Eclipse ends with the wave; the chain lapses between waves.
      if ascendant {
        eclipse = nil
        events.append(.finale)
      }
      chainClock = nil
    }
    if !fullBefore && songReady { events.append(.songFull) }
    return events
  }

  /// How long a broken boss reels.
  static let broken = 3.0
  /// Bosses rage as they fall: at two thirds and one third of their health each roars, raises a
  /// bulwark, surges forward and calls an honour guard that marches in step behind it until it falls.
  /// A Heroic boss calls a larger guard and sends it charging ahead.
  /// Stagger built by blows, stuns and reactions breaks a boss for three seconds, in which it stands reeling and takes half again as much damage.
  private mutating func wrath(_ p: Profile, _ events: inout [Effect]) {
    let bosses = units.indices.filter { units[$0].kind == .boss && units[$0].hp > 0 }
    guard !bosses.isEmpty else { return }
    var born = [Unit]()
    for i in bosses {
      let share = units[i].hp / units[i].maxHP
      let phase = share < 1.0 / 3 ? 2 : share < 2.0 / 3 ? 1 : 0
      if phase > units[i].wrath {
        units[i].wrath = phase
        units[i].shield += units[i].maxHP * 0.05
        units[i].surge = 2.5
        let at = position(units[i])
        events.append(.wrath(at, phase))
        // Heroic bosses call a larger guard. On the first road, the teaching road, no guard comes.
        let stage = mission.stage(at: wave)
        let guardian: Foe = stage >= 1 ? .warden : .golem
        let escorts: [Foe] = stage == 0 ? [] : phase == 1
          ? (mission.hard ? [.wolf, .goblin, .wolf] : [.wolf, .wolf])
          : (mission.hard ? [guardian, .wolf, .wolf, .goblin] : [guardian, .wolf, .wolf])
        for (n, kind) in escorts.enumerated() {
          serial += 1
          let hp = mission.spawnHealth(kind, wave: wave) * (mission.hard ? 1 : 0.8)
          var u = Unit(id: serial, kind: kind, maxHP: hp, hp: hp, lane: units[i].lane,
            distance: max(0, units[i].distance - 26 - Double(n) * 24), stun: 0.6)
          u.shield = hp * kind.shield
          u.tick = 1.5
          // A Heroic boss sends its guard charging ahead; elsewhere the guard keeps step behind it.
          if !mission.hard { u.guarding = units[i].id }
          born.append(u)
        }
      }
      if units[i].stagger >= 100 && units[i].reeling <= 0 {
        units[i].stagger = 0
        units[i].reeling = Self.broken
        units[i].surge = 0
        events.append(.stagger(position(units[i])))
      }
    }
    units += born
  }

  /// A Ballista bolt flies the full reach of the tower and strikes every foe on its line.
  private mutating func bolt(
    _ f: Int, toward: Point, length: Double, width: Double, power: Double, knock push: Double, pin: Bool,
    source: Int, crit: Int, _ p: Profile, _ positions: [Point], _ events: inout [Effect]
  ) {
    let fort = forts[f]
    let (end, hits) = inLine(fort.at, toward, length: length, width: width, positions)
    events.append(.shot(source, fort.at, end, .ballista, power > 1))
    let ordered = hits.sorted { positions[$0].distance(fort.at) < positions[$1].distance(fort.at) }
    let base = fort.kind.damage + (fort.has(0, 1) ? 14 : 0)
    let chain = p.rune(.ballista) == .chainshot ? 25.0 : 0
    for (n, i) in ordered.enumerated() {
      let result = rollAttack(fort, crit)
      // The bolt strikes each foe on its line as it passes.
      fly(Tower.ballista.flight(fort.at, positions[i]), to: units[i].id, blow: base * power * result.multiplier) { b, i, p, events in
        b.hurt(i, base * power, .ballista, p, &events, pierce: fort.has(0, 1), result: result, delivery: .arrow)
        guard result != .miss else { return }
        if pin && n == 0 && fort.has(0, 2) { b.stun(i, 0.8) }
        b.knock(i, max(push, chain))
      }
    }
  }

  /// Legendary rune abilities, on the rune's own cooldown.
  private mutating func legendary(
    _ rune: Rune, _ f: Int, _ near: [Int], _ visible: [Int], _ positions: [Point], _ p: Profile,
    _ events: inout [Effect]
  ) {
    let fort = forts[f]
    switch rune {
    case .galeheart:
      guard let first = target(fort, visible, positions) else { return }
      // One quiver per watch. All Archers share the wind, regardless of tower count.
      galeCooldown = 8
      let (end, hits) = inLine(fort.at, positions[first], length: 1000, width: 45, positions)
      events.append(.line(fort.at, end, .gale))
      for i in hits {
        hurt(i, 50, .archer, p, &events, pierce: true)
        if !units[i].kind.heavy { units[i].distance = max(0, units[i].distance - 40 * (1 - grit)) }
      }
    case .crown:
      guard let centre = densest(near, positions, 130) else { return }
      forts[f].charge = 9
      events.append(.strike(positions[centre], 130, .blizzard))
      hazards.append(Hazard(at: positions[centre], radius: 130, time: 4, dps: 12 * might, kind: 1))
    case .dawnbreaker:
      guard let strongest = visible.max(by: { units[$0].hp < units[$1].hp }) else { return }
      forts[f].charge = 11
      let (end, hits) = inLine(fort.at, positions[strongest], length: 1100, width: 55, positions)
      events.append(.line(fort.at, end, .beam))
      for i in hits {
        hurt(i, 110, .sun, p, &events)
        sear(i, 3)
      }
    case .heartwood:
      guard let centre = densest(near, positions, 110) else { return }
      forts[f].charge = 10
      let at = positions[centre]
      events.append(.strike(at, 110, .roots))
      for i in units.indices where units[i].hp > 0 && positions[i].distance(at) <= 110 {
        blight(i, 3, cap: 5, p)
        stun(i, 1)
      }
    case .skypiercer:
      guard let strongest = visible.max(by: { units[$0].hp < units[$1].hp }) else { return }
      forts[f].charge = 12
      let (end, hits) = inLine(fort.at, positions[strongest], length: 1400, width: 40, positions)
      events.append(.line(fort.at, end, .bolt))
      for i in hits {
        hurt(i, 160, .ballista, p, &events)
        stun(i, 1)
      }
    case .elderbell:
      let gates = layout.paths.map { $0.at($0.length) }
      let close = units.indices.filter { i in
        units[i].hp > 0 && !units[i].kind.heavy && gates.contains { $0.distance(positions[i]) <= 300 }
      }
      guard !close.isEmpty else { return }
      forts[f].charge = 10
      for gate in gates { events.append(.strike(gate, 300, .gatebell)) }
      for i in close { knock(i, 80, force: true) }
    default:
      // Phoenix Cinder and Skyforge Rod trigger on kills and strikes instead.
      forts[f].charge = 1e9
    }
  }

  private mutating func ability(
    _ f: Int, _ near: [Int], _ visible: [Int], _ positions: [Point], _ radius: Double,
    _ p: Profile, _ events: inout [Effect]
  ) {
    let fort = forts[f]
    switch (fort.kind, fort.has(0, 3)) {
    case (.archer, false):
      // Arrowstorm: the point with the most foes around it.
      guard let centre = densest(near, positions, 130) else { return }
      let at = lead(centre, 0.3)
      forts[f].ability = 7
      events.append(.strike(at, 130, .arrows))
      fly(0.3) { b, p, events in
        for i in b.units.indices where b.position(b.units[i]).distance(at) <= 130 {
          b.hurt(i, 60, .archer, p, &events, delivery: .arrowstorm)
        }
      }
    case (.kiln, false):
      guard let strongest = visible.max(by: { units[$0].hp < units[$1].hp }) else { return }
      let at = lead(strongest, 0.4)
      forts[f].ability = 10
      events.append(.strike(at, 120, .meteor))
      let id = units[strongest].id
      fly(0.4) { b, p, events in
        if let i = b.units.firstIndex(where: { $0.id == id }) { b.hurt(i, 320, .kiln, p, &events, delivery: .meteor) }
        for i in b.units.indices
        where b.units[i].id != id && !b.units[i].kind.flies && b.position(b.units[i]).distance(at) <= 120 {
          b.hurt(i, 90, .kiln, p, &events, delivery: .meteor)
          b.ignite(i, 3, 10, p, &events)
        }
      }
    case (.rime, false):
      forts[f].ability = 8
      events.append(.strike(fort.at, radius, .freeze))
      for i in near {
        if units[i].kind.heavy {
          if mission.land != .vault { units[i].stun = max(units[i].stun, 0.5 * (1 - grit)) }
        } else {
          stun(i, 1.5)
        }
      }
    case (.sun, true):
      forts[f].ability = 12
      events.append(.strike(fort.at, radius, .flare))
      for i in near {
        hurt(i, 160, .sun, p, &events)
        sear(i, 3)
      }
    case (.thorn, false):
      // Strangleroot holds the strongest foes. Bosses are slowed instead.
      let strongest = visible.sorted { units[$0].hp > units[$1].hp }.prefix(3)
      guard !strongest.isEmpty else { return }
      forts[f].ability = 9
      for i in strongest {
        events.append(.strike(positions[i], 50, .roots))
        if units[i].kind.heavy { snare(i, 3, 0.5) } else { stun(i, 2) }
      }
    case (.ballista, false):
      // Barrage: five bolts fanned towards the thickest group.
      guard let centre = densest(visible, positions, 130) else { return }
      forts[f].ability = 8
      let aim = positions[centre]
      let angle = atan2(aim.y - fort.at.y, aim.x - fort.at.x)
      for k in -2...2 {
        let a = angle + Double(k) * 0.14
        bolt(f, toward: Point(fort.at.x + cos(a) * 100, fort.at.y + sin(a) * 100), length: radius, width: 26,
          power: 1, knock: 0, pin: false, source: -1, crit: 0, p, positions, &events)
      }
    case (.belfry, true):
      // Grand Peal rings across the whole field.
      forts[f].ability = 12
      events.append(.strike(fort.at, radius, .peal))
      for i in units.indices where units[i].hp > 0 {
        hurt(i, 40, .belfry, p, &events)
        knock(i, 40)
      }
    default:
      // Deadshot, Cinderfield, Shatter, Thunderhead, Stormcaller, Tithe, Withering, Lance and
      // Requiem are passive.
      forts[f].ability = 1e9
    }
  }
}
