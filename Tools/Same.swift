import Foundation

/// Plays the same scripted battles on every road, Heroic road, vigil and training yard with four
/// rune sets, and prints one line a battle ending in a hash of its final state. Tools/same.sh
/// builds this against the last commit's rules and against the working copy and compares the
/// lines: a change that is meant to leave existing modes alone must leave every line alone.
/// It uses only rules that the last commit already had.
@main enum Same {
  static func hash(_ d: Data) -> UInt64 { d.reduce(14695981039346656037) { ($0 ^ UInt64($1)) &* 1099511628211 } }
  static func play(_ mission: Mission, _ p: Profile, cap: Int) -> String {
    var b = Battle(mission: mission)
    b.gold += 60
    let kinds: [Tower] = [.archer, .kiln, .rime, .storm, .sun, .thorn, .ballista, .belfry]
    var spots = [Point]()
    for y in stride(from: 120.0, to: 1400, by: 110) { for x in stride(from: 100.0, to: 1000, by: 110) { spots.append(Point(x, y)) } }
    var ticks = 0, tries = 0
    while !b.finished && ticks < cap {
      // Build, upgrade, sometimes sell.
      for s in spots where b.forts.count < 14 {
        let kind = kinds[(b.forts.count + mission.id) % 8]
        if b.gold >= kind.cost, b.build(kind, at: s, profile: p) {
          b.forts[b.forts.count - 1].aim = Aim(rawValue: b.forts.count % 4)!
        }
      }
      for i in b.forts.indices { while b.upgrade(i, (i + b.wave) % 2) {} ; while b.upgrade(i, i % 2) {} }
      if b.wave % 5 == 4, b.forts.count > 3 { b.sell(1, p) }
      b.start()
      if b.phase != .fighting { tries += 1; if tries > 3 { break } }
      while b.phase == .fighting && ticks < cap {
        _ = b.advance(p)
        if b.songReady { _ = b.ascend(p) }
        if ticks % 7 == 0 { _ = b.cast(p) }
        ticks += 1
      }
    }
    let e = JSONEncoder(); e.outputFormatting = .sortedKeys
    let data = try! e.encode(b)
    return "wave \(b.wave) \(b.phase) lives \(b.lives) gold \(b.gold) kills \(b.kills) forts \(b.forts.count) ticks \(ticks) hash \(String(hash(data), radix: 16))"
  }
  static func main() {
    var plain = Profile(); plain.clears = Set(0..<12); plain.renown = 400
    var runed = plain
    runed.book.sockets = [.archer: .ricochet, .kiln: .phoenix, .rime: .glacial, .storm: .field, .sun: .halo, .thorn: .wildgrowth, .ballista: .chainshot, .belfry: .elderbell]
    var legend = plain
    legend.book.sockets = [.archer: .galeheart, .kiln: .twin, .rime: .shackle, .storm: .skyforge, .sun: .dawnbreaker, .thorn: .heartwood, .ballista: .skypiercer, .belfry: .bronze]
    var crown = runed
    crown.book.sockets[.rime] = .crown
    let args = CommandLine.arguments
    let cap = args.count > 1 ? Int(args[1])! : 6000
    var missions = [(String, Mission)]()
    for id in 0..<12 { missions.append(("road \(id)", Mission(id: id))) }
    for id in 0..<9 { var m = Mission(id: id); m.heroic = true; missions.append(("heroic \(id)", m)) }
    for id in 0..<3 { missions.append(("vigil \(id)", Mission(id: id, vigil: true))) }
    for id in 0..<3 { var m = Mission(id: id, vigil: true); m.trial = true; missions.append(("yard \(id)", m)) }
    for (pn, p) in [("plain", plain), ("runed", runed), ("legend", legend), ("crown", crown)] {
      for (name, m) in missions { print(pn, name, play(m, p, cap: cap)) }
    }
  }
}
