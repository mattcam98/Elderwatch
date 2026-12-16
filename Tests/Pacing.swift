import Foundation

/// A winning route with no idle time. Measure loot with real settlement and a repeatable roll stream.
/// Assumes all discoveries and ten contracts (skip Unbroken and Long night). Also show wins alone.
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
    for sample in 0..<5000 {
      var c = Campaign()
      var wins = 0, firstEpic = 0, firstLegend = 0, base = 0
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
        c.settle(roll: draw(100), chance: draw(100), pick: draw(60))
        base += c.profile.renown - before
        if sample == 0 {
          while bare.count < Level.of(base) { bare.append(bare.isEmpty ? 0 : wins) }
        }
        if wins == 1 { c.profile.socket(c.profile.book.runes.first!) }
        if wins == 2 || wins == 9, let recipe = Relic.allCases.first(where: { !$0.epic && !c.profile.owned.contains($0) }) {
          c.profile.equip(recipe)
        }
        for q in Quest.allCases { c.profile.claim(q) }
        for i in previous..<c.profile.level { milestones[i].append(wins) }
        if firstEpic == 0 && c.profile.book.runes.contains(where: { $0.rarity == .epic }) { firstEpic = wins }
        if firstLegend == 0 && c.profile.book.runes.contains(where: { $0.rarity == .legendary }) { firstLegend = wins }
        precondition(wins < 60)
      }
      epic.append(firstEpic)
      legend.append(firstLegend)
    }
    func median(_ a: [Int]) -> Int { a.sorted()[a.count / 2] }
    print("Watch at each level (median)", milestones.map(median))
    print("Watch at each level (win renown only)", bare)
    for (name, a) in [("epic", epic), ("legendary", legend)] {
      print("First", name, "mean", Double(a.reduce(0, +)) / Double(a.count),
        "median", median(a), "90th", a.sorted()[a.count * 9 / 10])
    }
  }
}
