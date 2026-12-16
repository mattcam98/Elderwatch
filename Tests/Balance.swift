import Foundation

@main enum Balance {
  static func main() {
    for id in 0..<12 {
      var p = Profile()
      p.clears = Set(0..<min(id, 9))
      p.renown = 20 * p.clears.count  // first-clear renown alone
      for style in 0..<5 {
        var b = Battle(mission: Mission(id: id))
        let decks: [[Tower]] = [
          [.archer], [.kiln], [.archer, .kiln, .rime, .archer],
          [.rime, .kiln, .storm, .archer, .sun, .kiln, .archer],
          [.kiln, .archer, .rime, .storm, .sun],
        ]
        let deck = decks[style].filter { p.has($0) }
        let order = [
          [1, 3, 6, 0, 4, 5, 2, 7, 8], [1, 4, 6, 2, 5, 0, 3, 7, 8], [2, 4, 6, 1, 3, 5, 7, 8, 0],
        ][id % 3]
        if style == 4 && id >= 2 {
          p.hero = .mage
          p.talents[.mage] = 1
        }
        while !b.finished {
          for i in b.forts.count..<9 {
            if !b.build(deck[i % deck.count], at: order[i], profile: p) { break }
          }
          for site in order where b.forts[site] != nil && b.forts.count >= 5 {
            b.specialize(site, 2)
          }
          // The strongest script also buys signatures, so they are covered by the sweep.
          for site in order where style == 4 && b.forts[site]?.branch != 0 { b.master(site) }
          b.start()
          while b.phase == .fighting {
            _ = b.advance(p)
            if style >= 3 && (b.units.count >= 6 || b.units.contains { $0.kind == .boss }) {
              _ = b.cast(p)
            }
          }
          print("\(b.lives)", terminator: " ")
        }
        if style == 4 { precondition(b.phase == .won, "No verified route for mission \(id)") }
        print(" |", terminator: " ")
      }
      print("mission \(id)")
    }
  }
}
