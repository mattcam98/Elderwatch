import Foundation
/// Simulation cost in the worst case: 16 ranked towers of every kind facing 130 tough foes.
/// Guards against accidental quadratic work in the fixed 30 Hz step. Rendering is measured on a phone.
@main enum Bench { static func main() {
  var p = Profile(); p.clears = Set(0..<9); p.renown = 400
  var b = Battle(mission: Mission(id: 8))
  b.gold = 100_000
  let kinds: [Tower] = [.archer, .kiln, .rime, .storm, .sun, .thorn, .ballista, .belfry]
  var n = 0
  for y in stride(from: 80.0, to: 1400, by: 90) { for x in stride(from: 80.0, to: 1000, by: 90) where n < 16 {
    if b.build(kinds[n % 8], at: Point(x, y), profile: p) { b.forts[n].ranks = n % 2 == 0 ? [3, 1] : [1, 3]; n += 1 } } }
  b.wave = 12; b.start()
  // Worst case: a jammed road with 120 tough foes in range of every tower.
  for k in 0..<120 { b.serial += 1; b.units.append(Unit(id: b.serial, kind: Foe.allCases[k % 4], maxHP: 1e6, hp: 1e6, lane: k % 2, distance: Double(k) * 9)) }
  var ticks = 0, peak = 0, worst = 0.0
  let t0 = Date()
  while b.phase == .fighting && ticks < 30 * 120 {
    let s = Date(); _ = b.advance(p); let d = Date().timeIntervalSince(s)
    worst = max(worst, d); peak = max(peak, b.units.count); ticks += 1
  }
  let total = Date().timeIntervalSince(t0)
  // A phone has about 16 ms per frame. At 2× speed two steps share one frame.
  precondition(total / Double(ticks) < 0.002, "Mean simulation step over 2 ms")
  print("towers", b.forts.count, "ticks", ticks, "peak units", peak, String(format: "mean %.3f ms worst %.3f ms", total / Double(ticks) * 1000, worst * 1000))
}}
