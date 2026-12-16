import Foundation

/// Plays every mission with seven scripted builds. A placement AI picks, for each new tower, the
/// valid spot that covers the most lane (shared and crossing stretches count twice). Each build
/// buys upgrades by its own priorities. Prints remaining gate health, or the wave lost.
@main enum Balance {
  struct Style {
    let name: String
    let deck: [Tower]
    let plan: [(Tower, Int)]
    let hero: Hero?
  }
  static let styles = [
    Style(name: "Archers", deck: [.archer], plan: [(.archer, 0), (.archer, 1)], hero: nil),
    Style(name: "Embers", deck: [.kiln], plan: [(.kiln, 0), (.kiln, 1)], hero: nil),
    Style(name: "Frost+Storm", deck: [.rime, .storm, .storm, .rime],
      plan: [(.storm, 1), (.rime, 0), (.storm, 0)], hero: .mage),
    Style(name: "Marksmen", deck: [.archer, .kiln, .archer, .rime],
      plan: [(.archer, 0), (.kiln, 1), (.rime, 1)], hero: .ranger),
    Style(name: "Siege", deck: [.kiln, .archer, .rime, .kiln, .sun],
      plan: [(.kiln, 1), (.rime, 1), (.archer, 1)], hero: .knight),
    Style(name: "Beacon", deck: [.archer, .sun, .archer, .kiln, .archer],
      plan: [(.sun, 1), (.archer, 1), (.kiln, 0)], hero: .knight),
    Style(name: "Tempest", deck: [.storm, .rime, .kiln, .storm],
      plan: [(.storm, 0), (.rime, 0), (.kiln, 0)], hero: .mage),
  ]

  static func samples(_ layout: Layout) -> [Point] {
    layout.paths.flatMap { road in stride(from: 0.0, to: road.length, by: 20).map(road.at) }
  }

  static func spot(_ b: Battle, _ t: Tower, _ p: Profile, _ lane: [Point]) -> Point? {
    var best: (Double, Point)?
    for y in stride(from: 40.0, to: Layout.height - 40, by: 24) {
      for x in stride(from: 40.0, to: Layout.width - 40, by: 24) {
        let q = Point(x, y)
        guard b.canPlace(t, at: q) else { continue }
        let r = b.reach(t, at: q, p) * 0.92
        var score = Double(lane.filter { $0.distance(q) <= r }.count)
        // Support towers prefer spots near the towers they would help.
        if t == .sun { score += Double(b.forts.filter { $0.at.distance(q) <= 200 }.count) * 4 }
        if score > (best?.0 ?? 0) { best = (score, q) }
      }
    }
    return best?.1
  }

  static func play(_ id: Int, _ style: Style) -> (won: Bool, lives: Int, wave: Int) {
    var p = Profile()
    p.clears = Set(0..<min(id, 9))
    p.renown = 20 * p.clears.count  // first-clear renown alone
    if let hero = style.hero { p.hero = hero }
    var b = Battle(mission: Mission(id: id))
    let lane = samples(b.layout)
    let deck = style.deck.filter { p.has($0) }
    while !b.finished {
      // Spend: keep three towers before upgrading, then alternate upgrades and new towers.
      var spending = true
      while spending {
        spending = false
        if b.forts.count >= 3 {
          for (kind, path) in style.plan {
            if let i = b.forts.indices.first(where: {
              b.forts[$0].kind == kind && b.forts[$0].next(path) != nil
            }), b.upgrade(i, path) {
              spending = true
              break
            }
          }
        }
        if !spending, b.forts.count < 14 {
          let kind = deck[b.forts.count % deck.count]
          if b.gold >= kind.cost, let q = spot(b, kind, p, lane), b.build(kind, at: q, profile: p) {
            spending = true
          }
        }
      }
      b.start()
      if b.phase == .ready { return (false, b.lives, b.wave) }
      while b.phase == .fighting {
        _ = b.advance(p)
        if style.hero != nil && (b.units.count >= 6 || b.units.contains { $0.kind == .boss }) {
          _ = b.cast(p)
        }
      }
    }
    return (b.phase == .won, b.lives, b.wave)
  }

  static func main() {
    setvbuf(stdout, nil, _IOLBF, 0)
    let only = CommandLine.arguments.dropFirst().compactMap { Int($0) }
    print("mission".padding(toLength: 9, withPad: " ", startingAt: 0)
      + styles.map { $0.name.padding(toLength: 12, withPad: " ", startingAt: 0) }.joined())
    var wins = [Int](repeating: 0, count: styles.count)
    var flawless = [Int](repeating: 0, count: styles.count)
    var thin = [Int]()
    for id in 0..<12 where only.isEmpty || only.contains(id) {
      var row = String(id).padding(toLength: 9, withPad: " ", startingAt: 0)
      var routes = 0
      for (k, style) in styles.enumerated() {
        let r = play(id, style)
        if r.won {
          routes += 1
          wins[k] += 1
          if r.lives == 12 { flawless[k] += 1 }
        }
        row += (r.won ? "♥\(r.lives)" : "✗w\(r.wave)").padding(toLength: 12, withPad: " ", startingAt: 0)
      }
      print(row + " routes \(routes)")
      if routes < 2 { thin.append(id) }
    }
    print("wins     " + wins.map { String($0).padding(toLength: 12, withPad: " ", startingAt: 0) }.joined())
    print("flawless " + flawless.map { String($0).padding(toLength: 12, withPad: " ", startingAt: 0) }.joined())
    precondition(thin.isEmpty, "Missions \(thin) have fewer than two winning builds")
    // No build should win everything with gate health to spare.
    precondition(!flawless.contains(only.isEmpty ? 12 : only.count), "One build is flawless everywhere")
  }
}
