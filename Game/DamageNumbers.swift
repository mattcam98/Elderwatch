import SpriteKit

/// A field-space layer. Cached, outlined numerals stay legible on snow, fire and bright terrain.
@MainActor final class DamageNumbers {
  let layer = SKNode()
  private let textures = NSCache<NSString, SKTexture>()
  private var ongoing = [Int: (first: Int, last: Int, hit: Damage, total: Double)]()

  init() {
    layer.zPosition = 35
    textures.countLimit = 128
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

  private func texture(_ text: String, critical: Bool) -> SKTexture {
    let key = (critical ? "*" + text : text) as NSString
    if let cached = textures.object(forKey: key) { return cached }
    let size: CGFloat = critical ? 44 : 36
    let font = UIFont.systemFont(ofSize: size, weight: .black)
    let rounded = UIFont(descriptor: font.fontDescriptor.withDesign(.rounded) ?? font.fontDescriptor, size: size)
    let label = text as NSString
    let bounds = label.size(withAttributes: [.font: rounded])
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1.5
    let canvas = CGSize(width: ceil(bounds.width) + 12, height: ceil(bounds.height) + 12)
    let image = UIGraphicsImageRenderer(size: canvas, format: format).image { context in
      let shadow = UIColor(red: 0.06, green: 0.04, blue: 0.09, alpha: 0.96)
      let color: UIColor = critical ? UIColor(red: 1, green: 0.89, blue: 0.12, alpha: 1) : .white
      context.cgContext.setLineJoin(.round)
      label.draw(at: CGPoint(x: 6, y: 7), withAttributes: [
        .font: rounded, .strokeColor: shadow, .strokeWidth: 17, .foregroundColor: shadow,
      ])
      label.draw(at: CGPoint(x: 6, y: 5), withAttributes: [.font: rounded, .foregroundColor: color])
    }
    let result = SKTexture(image: image)
    textures.setObject(result, forKey: key)
    return result
  }

  private func show(_ hit: Damage, amount: Double, delay: TimeInterval, still: Bool) {
    let crit = hit.result.critical
    let miss = hit.result == .miss
    let active = layer.children
    // Reserve room for criticals even during a crowded spell or a 2× boss fight.
    guard active.count < (crit ? 24 : 18) else { return }
    let text = miss ? "Miss" : String(max(1, Int(amount.rounded())))
    let number = SKSpriteNode(texture: texture(text, critical: crit))
    if miss { number.size = CGSize(width: number.size.width * 0.8, height: number.size.height * 0.8) }
    number.zPosition = crit ? 1 : 0
    let half = number.size.width / 2 + 5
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
        abs($0.position.y - y) < 46 && abs($0.position.x - x) < half + $0.frame.width / 2
      }) else { continue }
      number.position = CGPoint(x: x, y: y)
      placed = true
      break
    }
    guard placed || crit else { return }
    if !placed {
      // A crit wins the centre slot over an older number in a dense pack.
      let center = min(Layout.width - half, max(half, origin.x))
      for old in active where abs(old.position.y - base) < 45 && abs(old.position.x - center) < half + old.frame.width / 2 {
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
