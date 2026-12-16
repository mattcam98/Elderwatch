import SpriteKit

/// A field-space layer. Cached, outlined numerals stay legible on snow, fire and bright terrain.
@MainActor final class DamageNumbers {
  let layer = SKNode()
  private var ongoing = [Int: (first: Int, last: Int, hit: Damage, total: Double)]()

  init() {
    layer.zPosition = 35
  }

  func clear() {
    layer.removeAllChildren()
    ongoing.removeAll(keepingCapacity: true)
  }

  func receive(_ hit: Damage, tick: Int, delay: TimeInterval, still: Bool) {
    if hit.delivery == .ongoing {
      let prior = ongoing[hit.id]
      ongoing[hit.id] = (prior?.first ?? tick, tick, hit, (prior?.total ?? 0) + hit.amount)
    } else {
      show(hit, amount: hit.amount, delay: still ? 0 : delay, still: still)
    }
  }

  /// Combine all fields and burns on one foe for up to 0.6 seconds of simulation.
  func flush(tick: Int, alive: Set<Int>, still: Bool) {
    guard !ongoing.isEmpty else { return }
    for (id, value) in ongoing where tick - value.first >= 18 || tick - value.last > 1 || !alive.contains(id) {
      ongoing[id] = nil
      show(value.hit, amount: value.total, delay: 0, still: still)
    }
  }

  // Tools/Type.swift bakes one 832 × 96 distance field. Alpha encodes ±8 texels from the edge.
  private static let glyphs: [SKTexture] = {
    let atlas = SKTexture(imageNamed: "Combat.png")
    assert(atlas.size() == CGSize(width: 832, height: 96), "Rebuild Combat.png with Tools/Type.swift")
    atlas.filteringMode = .linear
    return (0...10).map { i in
      SKTexture(rect: CGRect(x: CGFloat(i) / 13, y: 0, width: CGFloat(i == 10 ? 3 : 1) / 13, height: 1), in: atlas)
    }
  }()
  private static let ink = SKShader(source: """
    void main() {
      float d = texture2D(u_texture, v_tex_coord).a;
      float aa = clamp(fwidth(d) * 0.55, 0.035, 0.16);
      float fill = smoothstep(0.5 - aa, 0.5 + aa, d);
      float edge = smoothstep(0.16 - aa, 0.16 + aa, d);
      vec3 rim = vec3(0.055, 0.03, 0.08) * v_color_mix.a;
      gl_FragColor = vec4(mix(rim, v_color_mix.rgb, fill), v_color_mix.a) * edge;
    }
    """)
  private final class Number: SKNode {
    var width: CGFloat = 0
  }

  private func number(_ text: String, critical: Bool, scale: CGFloat) -> Number {
    let node = Number()
    let colour: UIColor = critical ? UIColor(red: 1, green: 0.89, blue: 0.12, alpha: 1) : .white
    let cells = text == "Miss" ? [10] : text.compactMap(\.wholeNumberValue)
    let factor = (critical ? 0.53 : 0.43) * scale
    let advance = 50 * factor
    node.width = text == "Miss" ? 192 * factor : CGFloat(cells.count) * advance + 6 * factor
    for (index, cell) in cells.enumerated() {
      let glyph = SKSpriteNode(texture: Self.glyphs[cell])
      glyph.shader = Self.ink
      glyph.color = colour
      glyph.colorBlendFactor = 1
      glyph.size = CGSize(width: (cell == 10 ? 192 : 64) * factor, height: 96 * factor)
      glyph.position.x = (CGFloat(index) - CGFloat(cells.count - 1) / 2) * advance
      node.addChild(glyph)
    }
    return node
  }

  static func prepare() {
    _ = glyphs
    _ = ink
  }

  private func width(_ node: SKNode) -> CGFloat { ((node as? Number)?.width ?? 0) / 2 }

  private func show(_ hit: Damage, amount: Double, delay: TimeInterval, still: Bool) {
    let crit = hit.result.critical
    let miss = hit.result == .miss
    let active = layer.children
    // Reserve room for criticals even during a crowded spell or a 2× boss fight.
    guard active.count < (crit ? 24 : 18) else { return }
    let text = miss ? "Miss" : String(max(1, Int(amount.rounded())))
    let number = number(text, critical: crit, scale: miss ? 0.8 : 1)
    number.zPosition = crit ? 1 : 0
    let half = number.width / 2 + 5
    let origin = hit.at.sk
    let lift: CGFloat = hit.foe == .boss ? 218 : hit.foe.flies ? 174 : hit.foe == .golemling ? 99 : 134
    let ceiling = Layout.height - (still ? 30 : 95)
    let base = min(ceiling, origin.y + lift)
    // Fan successive hits out to either side. Avoid stacking numbers on a fast target.
    let direction: CGFloat = hit.id.isMultiple(of: 2) ? 1 : -1
    let slots: [(CGFloat, CGFloat)] = [(0, 0), (74, 0), (-74, 0), (35, 54), (-35, 54), (0, 106)]
    var placed = false
    for (dx, dy) in slots {
      let x = min(Layout.width - half, max(half, origin.x + direction * dx))
      let y = min(ceiling, base + dy)
      guard !active.contains(where: {
        abs($0.position.y - y) < 46 && abs($0.position.x - x) < half + width($0)
      }) else { continue }
      number.position = CGPoint(x: x, y: y)
      placed = true
      break
    }
    guard placed || crit else { return }
    if !placed {
      // A crit wins the centre slot over an older number in a dense pack.
      let center = min(Layout.width - half, max(half, origin.x))
      for old in active where abs(old.position.y - base) < 45 && abs(old.position.x - center) < half + width(old) {
        old.removeFromParent()
      }
      number.position = CGPoint(x: center, y: base)
    }
    number.alpha = 0
    layer.addChild(number)
    let hold: TimeInterval = crit ? 0.49 : 0.33
    let fade = SKAction.sequence([.wait(forDuration: hold), .fadeOut(withDuration: 0.23)])
    var actions = [fade]
    if !still {
      let float = SKAction.moveBy(x: 0, y: crit ? 65 : 52, duration: hold + 0.23)
      float.timingMode = .easeOut
      actions.append(float)
      number.setScale(crit ? 0.72 : 0.9)
      actions.append(.sequence([
        .scale(to: crit ? 1.14 : 1, duration: 0.075), .scale(to: 1, duration: 0.09),
      ]))
    }
    number.run(.sequence([
      .wait(forDuration: delay), .fadeAlpha(to: miss ? 0.8 : 1, duration: 0),
      .group(actions), .removeFromParent(),
    ]))
  }
}
