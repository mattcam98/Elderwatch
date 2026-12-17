import Foundation

/// A winning route with no idle time. Measure loot with real settlement and a repeatable roll stream.
/// Assumes all discoveries and up to ten contracts (skip Unbroken and Long night). Curator waits for a
/// full set from simulated drops: three per win plus the boss. Also show wins alone.
@main enum Pacing {
  static func main() {
    var seed: UInt64 = 12345
    func draw(_ count: Int) -> Int {
      seed = seed &* 6364136223846793005 &+ 1442695040888963407
      return Int((seed >> 32) % UInt64(count))
    }
    var epic = [Int](), legend = [Int]()
    var milestones = Array(repeating: [Int](), count: Level.cap)
    var bare = [Int]()
    var curator = [Int]()
    for sample in 0..<5000 {
      // Loot has its own stream, so rune results match the model without gear.
      var c = Campaign()
      var wins = 0, firstEpic = 0, firstLegend = 0, base = 0, setWorn = 0
      var loot = Mix(state: UInt64(sample))
      milestones[0].append(0)
      while c.profile.level < Level.cap || firstEpic == 0 || firstLegend == 0 || (sample == 0 && base < Level.thresholds.last!) {
        wins += 1
        let previous = c.profile.level
        let id = (wins - 1) % 12
        let heroic = wins > 12
        c.depart(heroic ? (wins - 13) % 9 : id, heroic: heroic)
        let mission = c.battle.mission
        for wave in 1...mission.waves {
          for kind in Set(mission.lineup(wave)) {
            _ = c.profile.discover("foe." + kind.rawValue)
            if kind == .golem { _ = c.profile.discover("foe.golemling") }
          }
        }
        if wins <= 4 { _ = c.profile.discover("reaction." + Reaction.allCases[wins - 1].rawValue) }
        let before = c.profile.renown
        c.battle.phase = .won
        c.battle.kills = 30
        c.battle.lives = 9
        c.battle.forts = [Tower.archer, .kiln, .rime].map { Fort(kind: $0, at: Point(0, 0)) }
        let (ilvl, band) = (mission.itemLevel(mission.waves), mission.band(mission.waves))
        c.battle.found = (0..<3).map { _ in Item.roll(loot.next(), ilvl: ilvl, band: band) }
          + [band >= 1
            ? c.profile.setPiece(loot.next(), ilvl: ilvl, rarity: .epic)
            : Item.roll(loot.next(), ilvl: ilvl, band: band, floor: mission.lootFloor(.boss, wave: mission.waves))]
        c.settle(roll: draw(100), chance: draw(100), pick: draw(60))
        base += c.profile.renown - before
        if sample == 0 {
          while bare.count < Level.of(base) { bare.append(bare.isEmpty ? 0 : wins) }
        }
        if wins == 1 { c.profile.socket(c.profile.book.runes.first!) }
        if wins == 2 || wins == 9, let recipe = Perk.allCases.first(where: { $0.arm == nil && !$0.epic && !c.profile.owns($0) }) {
          c.profile.commission(.charm, perk: recipe)
        }
        // Wear a set once all three pieces are found and their slots are open.
        for set in GearSet.allCases where setWorn == 0 {
          let parts = [Slot.helm, .gloves, .mantle].compactMap { s in c.profile.armory.bag.first { $0.set == set && $0.slot == s } }
          if parts.count == 3 && c.profile.unlocked(.mantle) {
            for part in parts { c.profile.equip(part.id) }
            setWorn = wins
          }
        }
        for q in Quest.allCases { c.profile.claim(q) }
        for i in previous..<c.profile.level { milestones[i].append(wins) }
        if firstEpic == 0 && c.profile.book.runes.contains(where: { $0.rarity == .epic }) { firstEpic = wins }
        if firstLegend == 0 && c.profile.book.runes.contains(where: { $0.rarity == .legendary }) { firstLegend = wins }
        precondition(wins < 60)
      }
      curator.append(setWorn == 0 ? 99 : setWorn)
      epic.append(firstEpic)
      legend.append(firstLegend)
    }
    func median(_ a: [Int]) -> Int { a.sorted()[a.count / 2] }
    print("First full set worn (median, 90th; 99 = never)", median(curator), curator.sorted()[curator.count * 9 / 10])
    print("Watch at each level (median)", milestones.map(median))
    print("Watch at each level (win renown only)", bare)
    for (name, a) in [("epic", epic), ("legendary", legend)] {
      print("First", name, "mean", Double(a.reduce(0, +)) / Double(a.count),
        "median", median(a), "90th", a.sorted()[a.count * 9 / 10])
    }
  }
}
