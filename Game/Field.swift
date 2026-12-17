import SpriteKit

extension Point {
  var sk: CGPoint { CGPoint(x: x, y: Layout.height - y) }
}
/// Effect colours. Each element keeps one hue; light comes from additive blending, not saturation.
extension UIColor {
  convenience init(fx r: CGFloat, _ g: CGFloat, _ b: CGFloat) { self.init(red: r, green: g, blue: b, alpha: 1) }
  static let fxGold = UIColor(fx: 0.98, 0.82, 0.52)
  static let fxSun = UIColor(fx: 1, 0.91, 0.64)
  static let fxEmber = UIColor(fx: 0.96, 0.56, 0.28)
  static let fxFlame = UIColor(fx: 0.9, 0.38, 0.24)
  static let fxFrost = UIColor(fx: 0.64, 0.86, 0.94)
  static let fxArc = UIColor(fx: 0.72, 0.6, 0.96)
  static let fxLeaf = UIColor(fx: 0.6, 0.85, 0.66)
  static let fxBlood = UIColor(fx: 0.86, 0.34, 0.28)
  static let fxDusk = UIColor(fx: 0.44, 0.42, 0.7)
  static let fxPaper = UIColor(fx: 0.96, 0.93, 0.86)
  static let fxBriar = UIColor(fx: 0.62, 0.84, 0.4)
  static let fxBlight = UIColor(fx: 0.66, 0.5, 0.86)
  static let fxSteel = UIColor(fx: 0.86, 0.88, 0.9)
  static let fxBronze = UIColor(fx: 0.92, 0.66, 0.36)
}
extension Tower {
  var tint: UIColor { [UIColor.fxGold, .fxEmber, .fxFrost, .fxArc, .fxSun, .fxBriar, .fxSteel, .fxBronze][index] }
}
private let pathColours = [UIColor.fxGold, UIColor.fxFrost]

private extension Fort {
  var depth: Int { max(ranks[0], ranks[1]) }
  var secondPath: Bool { ranks[1] > ranks[0] }
  var accent: UIColor {
    guard depth > 0 else { return kind.tint }
    switch kind {
    case .archer: return secondPath ? .fxLeaf : pathColours[0]
    case .kiln: return secondPath ? .fxEmber : .fxFlame
    case .rime: return secondPath ? .fxFrost : .fxPaper
    case .storm: return secondPath ? .fxFrost : .fxArc
    case .sun: return secondPath ? .fxLeaf : pathColours[0]
    case .thorn: return secondPath ? .fxBriar : .fxBlight
    case .ballista: return secondPath ? .fxFrost : .fxSteel
    case .belfry: return secondPath ? .fxDusk : .fxBronze
    }
  }
}

final class Field: SKScene {
  weak var game: Game?
  private struct Actor {
    let root, life: SKNode
    let body: SKSpriteNode
    var shield: SKNode?
    /// An additive copy of the body, shown for a few frames when a blow lands.
    let glint: SKSpriteNode?
  }
  private var actors = [Int: Actor]()
  private var liveIDs = Set<Int>()
  private let impacts = SKNode()
  private var lastGlint = -1.0
  /// Foes that died this frame, so their removal plays a death pop rather than a leak.
  private var fallen = Set<Int>()
  /// Remaining impact freeze after a boss falls. The simulation pauses; effects run slowly.
  private var hitstop: TimeInterval = 0
  private var towers = [SKNode]()
  private var hazardNodes = [SKSpriteNode]()
  private var textures = [String: SKTexture]()
  private static var terrain = [Land: SKTexture]()
  private var previous = 0.0
  private var elapsed = 0.0
  private let focus = SKNode()
  let numbers = DamageNumbers()
  private var previousDistances = [Int: Double]()
  static let towerWidth: CGFloat = 116

  override init() {
    super.init(size: CGSize(width: Layout.width, height: Layout.height))
    scaleMode = .fill
    backgroundColor = .black
  }
  required init?(coder: NSCoder) { fatalError() }

  private func sprite(_ name: String, width: CGFloat) -> SKSpriteNode {
    let t = textures[name] ?? SKTexture(imageNamed: name + ".png")
    textures[name] = t
    let n = SKSpriteNode(texture: t)
    n.size = CGSize(width: width, height: width * t.size().height / t.size().width)
    return n
  }
  func resetClock() {
    previous = 0
    elapsed = 0
    hitstop = 0
    speed = 1
  }
  static func texture(_ land: Land) -> SKTexture {
    if let t = terrain[land] { return t }
    // Only the current land's painting stays in memory.
    terrain.removeAll()
    let image = Painter.paint(land).map { SKTexture(cgImage: $0) } ?? SKTexture()
    terrain[land] = image
    return image
  }

  func loadMap() {
    guard let game else { return }
    let b = game.run.battle
    removeAllChildren()
    impacts.removeAllActions()
    impacts.removeAllChildren()
    impacts.zPosition = 12
    lastGlint = -1
    fallen.removeAll(keepingCapacity: true)
    addChild(impacts)
    numbers.clear()
    DamageNumbers.prepare()
    lastPopup.removeAll()
    callouts.removeAllChildren()
    callouts.zPosition = 40
    addChild(callouts)
    addChild(numbers.layer)
    towers.removeAll()
    actors.removeAll()
    hazardNodes.removeAll()
    previousDistances.removeAll(keepingCapacity: true)
    let ground = SKSpriteNode(texture: Self.texture(b.mission.land))
    ground.size = size
    ground.anchorPoint = .zero
    ground.zPosition = -10
    addChild(ground)
    if b.mission.delve {
      // Delves reuse the road beneath a cold, torchless dusk.
      let dusk = SKSpriteNode(
        color: UIColor(red: 0.42, green: 0.36, blue: 0.66, alpha: 1), size: size)
      dusk.anchorPoint = .zero
      dusk.blendMode = .multiply
      dusk.zPosition = -9
      addChild(dusk)
    }
    focus.zPosition = 2
    addChild(focus)
    if !game.reducedMotion {
      let mote = b.mission.land == .vault ? UIColor.fxFrost : b.mission.land == .abbey ? .fxEmber : .fxSun
      for _ in 0..<14 {
        let speck = SKSpriteNode(texture: glow("mote", mote))
        let side = CGFloat.random(in: 8...15)
        speck.size = CGSize(width: side, height: side)
        speck.blendMode = .add
        speck.alpha = 0
        speck.position = CGPoint(x: Int.random(in: 0...1086), y: Int.random(in: 0...1400))
        speck.zPosition = 30
        addChild(speck)
        let drift = SKAction.moveBy(x: 36, y: 84, duration: 4)
        speck.run(
          .repeatForever(
            .sequence([
              .wait(forDuration: Double.random(in: 0...5)),
              .group([drift, .sequence([.fadeAlpha(to: 0.55, duration: 2), .fadeOut(withDuration: 2)])]),
              .moveBy(x: -36, y: -84, duration: 0),
            ])))
      }
    }
    drawForts()
    sync()
  }

  // MARK: Textures

  /// Small pre-rendered textures replace SKShapeNode glow, which costs an off-screen pass.
  private func glow(_ shape: String, _ color: UIColor) -> SKTexture {
    let key = shape + color.description
    if let t = textures[key] { return t }
    let sizes: [String: CGSize] = [
      "beam": CGSize(width: 64, height: 24), "arrow": CGSize(width: 64, height: 14), "fletched": CGSize(width: 64, height: 14),
      "pillar": CGSize(width: 48, height: 128), "shard": CGSize(width: 18, height: 30),
    ]
    let size = sizes[shape] ?? CGSize(width: 64, height: 64)
    let image = UIGraphicsImageRenderer(size: size).image { ctx in
      let c = ctx.cgContext
      let rect = CGRect(origin: .zero, size: size)
      switch shape {
      case "beam":
        for (inset, alpha) in [(0.0, 0.25), (5.0, 0.55), (9.0, 1.0)] {
          let band = rect.insetBy(dx: 2, dy: inset)
          c.setFillColor((inset == 9 ? UIColor.white : color).withAlphaComponent(alpha).cgColor)
          c.addPath(UIBezierPath(roundedRect: band, cornerRadius: band.height / 2).cgPath)
          c.fillPath()
        }
      case "arrow", "fletched":
        c.setFillColor(UIColor(red: 0.45, green: 0.3, blue: 0.16, alpha: 1).cgColor)
        c.fill(CGRect(x: 8, y: 6, width: 44, height: 2.5))
        c.setFillColor(color.cgColor)
        c.move(to: CGPoint(x: 64, y: 7))
        c.addLine(to: CGPoint(x: 50, y: 1))
        c.addLine(to: CGPoint(x: 50, y: 13))
        c.fillPath()
        c.setFillColor(UIColor.white.cgColor)
        c.move(to: CGPoint(x: 0, y: 2))
        c.addLine(to: CGPoint(x: 14, y: 7))
        c.addLine(to: CGPoint(x: 0, y: 12))
        c.fillPath()
        if shape == "fletched" {
          c.setFillColor(color.cgColor)
          c.fill(CGRect(x: 6, y: 2, width: 20, height: 3))
          c.fill(CGRect(x: 6, y: 9, width: 20, height: 3))
        }
      case "pillar":
        let colors = [color.withAlphaComponent(0).cgColor, color.cgColor, UIColor.white.cgColor] as CFArray
        let g = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 0.6, 1])!
        c.addPath(UIBezierPath(roundedRect: rect.insetBy(dx: 10, dy: 0), cornerRadius: 14).cgPath)
        c.clip()
        c.drawLinearGradient(g, start: .zero, end: CGPoint(x: 0, y: size.height), options: [])
      case "shard":
        c.setFillColor(color.cgColor)
        c.move(to: CGPoint(x: 9, y: 0))
        c.addLine(to: CGPoint(x: 18, y: 15))
        c.addLine(to: CGPoint(x: 9, y: 30))
        c.addLine(to: CGPoint(x: 0, y: 15))
        c.fillPath()
        c.setFillColor(UIColor.white.withAlphaComponent(0.7).cgColor)
        c.move(to: CGPoint(x: 9, y: 0))
        c.addLine(to: CGPoint(x: 9, y: 30))
        c.addLine(to: CGPoint(x: 0, y: 15))
        c.fillPath()
      case "ring":
        c.setFillColor(color.withAlphaComponent(0.3).cgColor)
        c.fillEllipse(in: rect.insetBy(dx: 6, dy: 6))
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(4)
        c.strokeEllipse(in: rect.insetBy(dx: 6, dy: 6))
      case "frost":
        // A crystalline ring: twelve spikes around a pale band.
        c.setStrokeColor(color.withAlphaComponent(0.9).cgColor)
        c.setLineWidth(3)
        c.strokeEllipse(in: rect.insetBy(dx: 8, dy: 8))
        c.setFillColor(UIColor.white.withAlphaComponent(0.85).cgColor)
        for k in 0..<12 {
          let a = Double(k) / 12 * 2 * .pi
          let mid = CGPoint(x: 32 + cos(a) * 24, y: 32 + sin(a) * 24)
          c.move(to: CGPoint(x: 32 + cos(a) * 31, y: 32 + sin(a) * 31))
          c.addLine(to: CGPoint(x: mid.x + cos(a + 1.6) * 3, y: mid.y + sin(a + 1.6) * 3))
          c.addLine(to: CGPoint(x: mid.x - cos(a + 1.6) * 3, y: mid.y - sin(a + 1.6) * 3))
          c.fillPath()
        }
        c.setFillColor(color.withAlphaComponent(0.18).cgColor)
        c.fillEllipse(in: rect.insetBy(dx: 8, dy: 8))
      case "rune":
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(2.5)
        c.strokeEllipse(in: rect.insetBy(dx: 4, dy: 4))
        c.strokeEllipse(in: rect.insetBy(dx: 11, dy: 11))
        for k in 0..<8 {
          let a = Double(k) / 8 * 2 * .pi
          c.move(to: CGPoint(x: 32 + cos(a) * 22, y: 32 + sin(a) * 22))
          c.addLine(to: CGPoint(x: 32 + cos(a + 0.3) * 27, y: 32 + sin(a + 0.3) * 27))
        }
        c.strokePath()
      default:
        let colors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
        let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
        let mid = CGPoint(x: size.width / 2, y: size.height / 2)
        c.drawRadialGradient(
          gradient, startCenter: mid, startRadius: 0, endCenter: mid, endRadius: size.width / 2,
          options: [])
      }
    }
    let texture = SKTexture(image: image)
    textures[key] = texture
    return texture
  }

  /// Faceted silhouettes at field scale. Render once per design, including the broken-shield state.
  private func emblem(_ design: String) -> SKTexture {
    if let cached = textures[design] { return cached }
    let texture = SKTexture(image: Self.emblemImage(design))
    textures[design] = texture
    return texture
  }

  static func emblemImage(_ design: String) -> UIImage {
    UIGraphicsImageRenderer(size: CGSize(width: 96, height: 104)).image { context in
      let c = context.cgContext
      func ink(_ rgb: Int) -> CGColor {
        UIColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
          blue: CGFloat(rgb & 255) / 255, alpha: 1).cgColor
      }
      func facet(_ rgb: Int, _ xy: [CGFloat], edge: CGFloat = 0) {
        c.beginPath()
        for i in stride(from: 0, to: xy.count, by: 2) {
          let point = CGPoint(x: xy[i], y: xy[i + 1])
          if i == 0 { c.move(to: point) } else { c.addLine(to: point) }
        }
        c.closePath()
        c.setFillColor(ink(rgb))
        c.setLineJoin(.round)
        c.setLineWidth(edge)
        c.setStrokeColor(ink(0x121322))
        c.drawPath(using: edge == 0 ? .fill : .fillStroke)
      }
      switch design {
      case "guard", "bronze":
        // Split greaves, swept crimson crest, slotted bronze helm and a removable kite shield.
        facet(0x493448, [14,94, 19,42, 60,31, 74,95, 50,95, 43,76, 35,94], edge: 5)
        facet(0xbf4330, [22,34, 8,30, 18,9, 42,3, 54,20], edge: 4)
        facet(0xff8246, [12,25, 20,10, 41,5, 28,18])
        facet(0xa45321, [18,44, 20,23, 45,12, 68,21, 73,47, 49,60], edge: 5)
        facet(0xffcc66, [20,32, 22,24, 45,15, 67,23, 49,28])
        facet(0x221628, [30,33, 69,28, 68,40, 35,46])
        facet(0xffef91, [36,36, 48,36, 47,41, 37,40])
        facet(0xffef91, [58,34, 68,31, 67,37, 58,39])
        facet(0xe89130, [49,24, 57,22, 56,48, 51,53])
        facet(0xdf8731, [4,64, 10,43, 26,42, 36,61, 21,71], edge: 4)
        if design == "bronze" {
          facet(0xffc455, [31,51, 62,39, 92,50, 86,82, 63,101, 38,85], edge: 5)
          facet(0x944318, [39,56, 62,47, 83,55, 79,78, 63,92, 45,79])
          facet(0x542131, [62,47, 83,55, 79,78, 63,92])
          facet(0xffed96, [62,51, 75,68, 63,85, 50,68])
          facet(0xff8a30, [62,54, 72,68, 63,82])
        }
      case "herbalist":
        // Leaf mantle, pointed hood and a white healing cross on a jade staff.
        facet(0x0b554a, [7,91, 24,42, 48,35, 71,96, 42,89, 29,99], edge: 5)
        facet(0x1b996a, [11,88, 31,53, 38,62, 27,89])
        facet(0x7be876, [12,55, 20,23, 47,5, 62,31, 57,55, 36,67], edge: 5)
        facet(0x299969, [14,52, 23,25, 46,9, 35,37, 35,63])
        facet(0x112535, [27,43, 45,23, 59,35, 53,51, 38,53])
        facet(0xbaffb1, [36,38, 42,38, 42,44, 36,44])
        facet(0xbaffb1, [49,36, 55,36, 55,42, 49,42])
        facet(0xfde5a3, [67,92, 70,36, 78,36, 75,92], edge: 3)
        facet(0x057857, [52,24, 73,3, 94,24, 73,47], edge: 4)
        c.setFillColor(ink(0xeeffde))
        c.fill(CGRect(x: 69, y: 10, width: 8, height: 29))
        c.fill(CGRect(x: 59, y: 20, width: 28, height: 9))
      case "wings":
        for _ in 0..<2 {
          facet(0x54faff, [47,58, 4,18, 12,53, 42,69], edge: 4)
          facet(0xe2ffff, [42,58, 8,25, 16,45])
          c.translateBy(x: 96, y: 0)
          c.scaleBy(x: -1, y: 1)
        }
        facet(0x31cfea, [48,15, 69,54, 48,94, 27,54], edge: 4)
        facet(0xffffff, [48,25, 59,52, 48,77, 36,52])
      default:
        assertionFailure("Unknown emblem " + design)
      }
    }
  }

  private func circle(_ radius: Double, color: UIColor, fill: CGFloat = 0.16) -> SKShapeNode {
    let ring = SKShapeNode(circleOfRadius: radius)
    ring.strokeColor = color.withAlphaComponent(0.85)
    ring.lineWidth = 2.5
    ring.isAntialiased = true
    ring.fillColor = color.withAlphaComponent(fill)
    return ring
  }

  // MARK: Towers, selection and the placement ghost

  private func towerNode(_ f: Fort) -> SKNode {
    let base = SKNode()
    base.position = f.at.sk
    let shadow = SKSpriteNode(texture: glow("mote", UIColor(fx: 0.04, 0.04, 0.07)))
    shadow.size = CGSize(width: 132, height: 52)
    shadow.alpha = 0.55
    shadow.position = CGPoint(x: 10, y: -8)
    shadow.zPosition = -0.2
    base.addChild(shadow)
    if let deep = f.ranks.firstIndex(where: { $0 == 3 }) {
      let rune = SKSpriteNode(texture: glow("rune", pathColours[deep]))
      rune.size = CGSize(width: 120, height: 60)
      rune.alpha = 0.65
      rune.zPosition = -0.1
      base.addChild(rune)
      if game?.reducedMotion == false {
        rune.run(.repeatForever(.sequence([.fadeAlpha(to: 0.4, duration: 1.2), .fadeAlpha(to: 0.7, duration: 1.2)])))
      }
    }
    // Tools/Towers.swift builds one 4 × 3 sheet per family, ordered from the top left.
    let name = "ranks-" + f.kind.rawValue
    let atlas = textures[name] ?? SKTexture(imageNamed: name + ".png")
    textures[name] = atlas
    let cell = Fort.rankPairs.firstIndex(of: f.ranks) ?? 0
    let rect = CGRect(x: CGFloat(cell % 4) / 4, y: CGFloat(2 - cell / 4) / 3, width: 0.25, height: 1.0 / 3)
    let art = SKSpriteNode(texture: SKTexture(rect: rect, in: atlas))
    let scale = Self.towerWidth / 132
    art.size = CGSize(width: 192 * scale, height: 224 * scale)
    art.anchorPoint = CGPoint(x: 0.5, y: 40.0 / 224)
    art.name = "art"
    base.addChild(art)
    // Rank pips: gold for the first path, cyan for the second.
    var x = -CGFloat(f.level - 1) * 8
    for path in 0..<2 {
      for _ in 0..<f.ranks[path] {
        let pip = SKSpriteNode(texture: glow("shard", pathColours[path]))
        pip.size = CGSize(width: 13, height: 20)
        pip.position = CGPoint(x: x, y: -24)
        pip.zPosition = 0.2
        base.addChild(pip)
        x += 16
      }
    }
    return base
  }

  func drawForts() {
    guard let game else { return }
    let b = game.run.battle
    focus.removeAllChildren()
    let keys = b.forts.map { "\($0.kind.rawValue)\($0.ranks)\($0.at.x),\($0.at.y)" }
    if towers.map(\.name) != keys.map(Optional.some) {
      let previous = towers
      towers = b.forts.indices.map { index in
        let key = keys[index], f = b.forts[index]
        if previous.indices.contains(index), previous[index].name == key { return previous[index] }
        let node = towerNode(f)
        node.name = key
        node.zPosition = 5 + CGFloat(f.at.y) / 1500
        addChild(node)
        return node
      }
      for (i, old) in previous.enumerated() where !towers.indices.contains(i) || old !== towers[i] {
        old.removeFromParent()
      }
    }
    if let i = game.selected, b.forts.indices.contains(i) {
      let f = b.forts[i]
      let area = circle(b.reach(i, game.run.profile), color: .fxPaper, fill: 0.08)
      area.position = f.at.sk
      focus.addChild(area)
      if f.kind == .sun && f.ranks[1] > 0 || f.kind == .storm && f.ranks[1] == 3 || f.kind == .belfry && f.ranks[0] >= 2 {
        let aura = circle(f.kind == .sun ? 200 : 220, color: f.kind == .belfry ? .fxBronze : pathColours[1], fill: 0.06)
        aura.position = f.at.sk
        focus.addChild(aura)
      }
    }
    if let t = game.pick {
      // Shade ground where this tower can't stand, and the space around existing towers.
      let shade = SKSpriteNode(texture: blockedMask(b.mission.land, water: t == .rime))
      shade.size = size
      shade.anchorPoint = .zero
      shade.alpha = 0.55
      shade.zPosition = -1
      focus.addChild(shade)
      for f in b.forts {
        let ring = SKSpriteNode(texture: glow("mote", .fxBlood))
        ring.size = CGSize(width: Layout.footprint * 4.4, height: Layout.footprint * 4.4)
        ring.position = f.at.sk
        ring.alpha = 0.5
        ring.zPosition = -1
        focus.addChild(ring)
      }
    }
    if let t = game.pick, let p = game.ghost {
      let ok = b.canPlace(t, at: p) && b.gold >= t.cost
      let area = circle(
        b.reach(t, at: p, game.run.profile), color: ok ? .fxPaper : .fxBlood, fill: ok ? 0.08 : 0.14)
      area.position = p.sk
      focus.addChild(area)
      let foot = circle(Layout.footprint, color: ok ? .fxLeaf : .fxBlood, fill: 0.28)
      foot.position = p.sk
      focus.addChild(foot)
      let ghost = sprite(t.rawValue, width: Self.towerWidth)
      ghost.anchorPoint = CGPoint(x: 0.5, y: 0.16)
      ghost.alpha = 0.7
      ghost.position = p.sk
      focus.addChild(ghost)
    }
  }

  /// A coarse, smoothed map of blocked ground, built once per land and water rule.
  private func blockedMask(_ land: Land, water: Bool) -> SKTexture {
    let key = "mask-\(land.rawValue)-\(water)"
    if let t = textures[key] { return t }
    let layout = land.layout
    let cell = 12.0
    let w = Int(Layout.width / cell), h = Int(Layout.height / cell)
    var pixels = [UInt8](repeating: 0, count: w * h * 4)
    for y in 0..<h {
      for x in 0..<w {
        let ground = layout.ground(Point((Double(x) + 0.5) * cell, (Double(y) + 0.5) * cell))
        guard ground == .blocked || (ground == .water && !water) else { continue }
        let i = (y * w + x) * 4
        // Premultiplied dusky red.
        pixels[i] = 52
        pixels[i + 1] = 14
        pixels[i + 2] = 18
        pixels[i + 3] = 120
      }
    }
    let data = Data(pixels)
    let texture = SKTexture(data: data, size: CGSize(width: w, height: h), flipped: true)
    texture.filteringMode = .linear
    textures[key] = texture
    return texture
  }

  // MARK: Enemies

  private func actor(_ u: Unit) -> Actor {
    let root = SKNode()
    let b = game?.run.battle
    let lord = u.kind == .boss && b?.mission.delve == true && b?.wave == b?.mission.waves
    let width: CGFloat =
      lord ? 190 : u.kind == .boss ? 150 : u.kind == .golem ? 96 : u.kind == .golemling ? 62
      : u.kind == .warden ? 92 : u.kind == .ram ? 124 : 82
    let art: SKSpriteNode
    var shieldNode: SKNode?
    if u.kind == .wisp {
      // Wisps are abstract: a bright core in a soft halo, circled by two motes.
      art = SKSpriteNode(texture: glow("mote", .fxFrost))
      art.size = CGSize(width: 70, height: 70)
      art.blendMode = .add
      let core = SKSpriteNode(texture: emblem("wings"))
      core.size = CGSize(width: 82, height: 86)
      core.zPosition = 0.05
      art.addChild(core)
      for k in 0..<2 {
        let mote = SKSpriteNode(texture: glow("mote", UIColor(red: 0.6, green: 1, blue: 0.9, alpha: 1)))
        mote.size = CGSize(width: 16, height: 16)
        mote.blendMode = .add
        let orbit = SKNode()
        orbit.zRotation = CGFloat(k) * .pi
        mote.position.x = 30
        orbit.addChild(mote)
        if game?.reducedMotion == false { orbit.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 1.1))) }
        art.addChild(orbit)
      }
      art.anchorPoint = CGPoint(x: 0.5, y: 0.5)
    } else {
      if u.kind == .warden || u.kind == .mender {
        art = SKSpriteNode(texture: emblem(u.kind == .mender ? "herbalist" : u.shield > 0 ? "bronze" : "guard"))
        art.size = CGSize(width: width, height: width * 104 / 96)
      } else {
        art = sprite(u.kind.art, width: width)
      }
      art.anchorPoint = CGPoint(x: 0.5, y: 0.12)
    }
    if u.kind.veiled { art.alpha = 0.55 }
    if u.kind == .warden {
      let shield = SKSpriteNode(texture: glow("ring", UIColor(red: 1, green: 0.75, blue: 0.35, alpha: 1)))
      shield.size = CGSize(width: 108, height: 108)
      shield.position.y = 44
      shield.alpha = 0.65
      shield.zPosition = 0.15
      shieldNode = shield
      root.addChild(shield)
    }
    if u.kind == .mender {
      let aura = SKSpriteNode(texture: glow("rune", UIColor(red: 0.5, green: 1, blue: 0.55, alpha: 1)))
      aura.size = CGSize(width: 110, height: 55)
      aura.zPosition = -0.1
      aura.alpha = 0.7
      root.addChild(aura)
      if game?.reducedMotion == false {
        aura.run(.repeatForever(.sequence([.fadeAlpha(to: 0.3, duration: 0.8), .fadeAlpha(to: 0.8, duration: 0.8)])))
      }
    }
    if game?.reducedMotion == false {
      // Wolves lope, Shades float, rams roll with only a slight jolt.
      let period = u.kind == .wolf ? 0.11 : u.kind == .ram ? 0.32 : 0.21
      let hop = SKAction.moveBy(x: 0, y: u.kind == .shade ? 13 : u.kind == .ram ? 2 : 6, duration: period)
      art.run(.repeatForever(.sequence([hop, hop.reversed()])))
    }
    root.addChild(art)
    let bar = SKSpriteNode(
      color: UIColor(red: 0.07, green: 0.06, blue: 0.06, alpha: 0.82), size: CGSize(width: min(84, art.size.width * 0.7), height: 9))
    bar.position.y = art.size.height + 4
    let life = SKSpriteNode(color: UIColor(fx: 0.84, 0.3, 0.24), size: CGSize(width: bar.size.width - 4, height: 5))
    life.position.x = -life.size.width / 2
    life.anchorPoint.x = 0
    life.zPosition = 0.1
    bar.addChild(life)
    bar.zPosition = 0.2
    root.addChild(bar)
    var glint: SKSpriteNode?
    if u.kind != .wisp {
      let copy = SKSpriteNode(texture: art.texture)
      copy.size = art.size
      copy.anchorPoint = art.anchorPoint
      copy.blendMode = .add
      copy.zPosition = 0.01
      copy.alpha = 0
      art.addChild(copy)
      glint = copy
    }
    let actor = Actor(root: root, life: life, body: art, shield: shieldNode, glint: glint)
    actors[u.id] = actor
    addChild(root)
    return actor
  }

  func sync(interpolation: Double = 1) {
    guard let b = game?.run.battle else { return }
    let reduced = game?.reducedMotion == true
    liveIDs.removeAll(keepingCapacity: true)
    for u in b.units {
      liveIDs.insert(u.id)
      let actor = actors[u.id] ?? actor(u)
      let node = actor.root
      var shown = u
      let start = previousDistances[u.id] ?? u.distance
      shown.distance = start + (u.distance - start) * interpolation
      let p = b.position(shown)
      node.position = p.sk
      if u.kind.flies { node.position.y += 70 + (reduced ? 0 : 8 * sin(CGFloat(u.distance) / 30)) }
      node.zPosition = 5 + p.y / 1500
      let body = actor.body
      if u.kind != .wisp {
        var ahead = shown
        ahead.distance += 2
        body.xScale = b.position(ahead).x < p.x ? -1 : 1
        let boss = u.kind == .boss && (b.mission.land != .vale || b.mission.delve)
        let tint: UIColor =
          u.stun > 0 ? .fxSun : u.burn > 0 ? .fxEmber : u.shock > 0 ? .fxArc
          : u.chill > 0 ? .fxFrost : u.sear > 0 ? UIColor(red: 1, green: 0.9, blue: 0.5, alpha: 1)
          : u.blight > 0 ? .fxBlight : u.snare > 0 ? .fxBriar
          : b.mission.delve ? .fxArc : b.mission.land == .abbey ? .fxEmber : .fxDusk
        if body.color != tint { body.color = tint }
        let status = u.stun > 0 || u.burn > 0 || u.shock > 0 || u.chill > 0 || u.sear > 0 || u.blight > 0
          || u.snare > 0
        body.colorBlendFactor = status ? 0.45 : boss ? 0.46 : 0
      }
      if let shield = actor.shield, u.shield <= 0, !shield.isHidden {
        shield.isHidden = true
        body.texture = emblem("guard")
      }
      // A Siege Ram cracks at half health, a warning that its wolves are about to spill out.
      if u.kind == .ram, u.broke {
        let cracked = textures["ram-cracked"] ?? SKTexture(imageNamed: "ram-cracked.png")
        textures["ram-cracked"] = cracked
        if body.texture !== cracked { body.texture = cracked }
      }
      if let glint = actor.glint, glint.texture !== body.texture { glint.texture = body.texture }
      actor.life.xScale = max(0, u.hp / u.maxHP)
    }
    for (i, actor) in actors where !liveIDs.contains(i) {
      actor.root.removeFromParent()
      actors[i] = nil
      if fallen.remove(i) != nil && !reduced { pop(actor) }
    }
    fallen.removeAll(keepingCapacity: true)
    numbers.flush(tick: game?.ticks ?? 0, alive: liveIDs, still: reduced)
    // Burning ground, blizzards and static fields.
    while hazardNodes.count < b.hazards.count {
      let fire = SKSpriteNode(texture: glow("mote", .fxEmber))
      fire.blendMode = .add
      fire.zPosition = 3
      addChild(fire)
      hazardNodes.append(fire)
    }
    while hazardNodes.count > b.hazards.count { hazardNodes.removeLast().removeFromParent() }
    let colours: [UIColor] = [.fxEmber, .fxFrost, .fxArc, .fxBriar]
    for (h, node) in zip(b.hazards, hazardNodes) {
      let colour = colours[min(h.kind, 3)]
      if node.userData?["kind"] as? Int != h.kind {
        node.texture = glow(h.kind == 1 ? "frost" : h.kind == 3 ? "rune" : "mote", colour)
        node.userData = ["kind": h.kind]
      }
      if !reduced && h.kind == 1 { node.zRotation += 0.05 } else { node.zRotation = 0 }
      node.position = h.at.sk
      node.size = CGSize(width: h.radius * 2.2, height: h.radius * 1.6)
      node.alpha = min(0.8, h.time) * (reduced ? 1 : 0.85 + 0.15 * sin(CACurrentMediaTime() * 20))
    }
  }

  // MARK: Attack effects

  private func fade(_ node: SKNode, after: TimeInterval) {
    node.run(.sequence([.fadeOut(withDuration: after), .removeFromParent()]))
  }
  private func flash(_ p: CGPoint, _ color: UIColor, _ radius: Double, _ time: TimeInterval = 0.3,
    texture: String = "ring", delay: TimeInterval = 0)
  {
    let spark = SKSpriteNode(texture: glow(texture, color))
    spark.size = CGSize(width: radius * 2.1, height: radius * 2.1 * 0.78)
    spark.position = p
    let still = game?.reducedMotion == true
    spark.setScale(still ? 1 : 0.3)
    spark.zPosition = 9
    spark.alpha = delay > 0 ? 0 : 1
    addChild(spark)
    spark.run(
      .sequence([
        .wait(forDuration: delay), .fadeIn(withDuration: 0),
        .group([.scale(to: 1, duration: time), .fadeOut(withDuration: time)]), .removeFromParent(),
      ]))
  }
  private func embers(_ p: CGPoint, _ color: UIColor, count: Int, spread: CGFloat,
    delay: TimeInterval = 0, texture: String = "mote")
  {
    guard game?.reducedMotion == false else { return }
    for k in 0..<count {
      let e = SKSpriteNode(texture: glow(texture, color))
      e.size = texture == "shard" ? CGSize(width: 12, height: 20) : CGSize(width: 16, height: 16)
      e.position = p
      e.blendMode = texture == "shard" ? .alpha : .add
      e.zPosition = 10
      e.alpha = 0
      let a = CGFloat(k) / CGFloat(count) * 2 * .pi + .random(in: 0...0.5)
      e.zRotation = a - .pi / 2
      addChild(e)
      e.run(
        .sequence([
          .wait(forDuration: delay), .fadeIn(withDuration: 0),
          .group([
            .move(by: CGVector(dx: cos(a) * spread, dy: sin(a) * spread * 0.8), duration: 0.35),
            .fadeOut(withDuration: 0.35),
          ]), .removeFromParent(),
        ]))
    }
  }
  // One short pulse per wave for passive upgrades, at the tower base.
  func supportPulse(_ kind: Tower) {
    guard let game, !game.reducedMotion else { return }
    for f in game.run.battle.forts where f.kind == kind && f.has(1, 3) {
      flash(f.at.sk, kind == .sun ? .fxSun : f.accent, 88, 0.55, texture: "rune")
    }
  }

  func upgraded(_ index: Int, path: Int) {
    guard let game, towers.indices.contains(index) else { return }
    let f = game.run.battle.forts[index]
    let mastered = f.has(path, 3)
    let point = f.at.sk
    flash(point, pathColours[path], mastered ? 108 : 76, 0.44, texture: mastered ? "rune" : "ring")
    // Name the ability the moment it unlocks, in the path's colour.
    if mastered { popup(f.kind.upgrades[path][2].name, point, pathColours[path]) }
    guard !game.reducedMotion else { return }
    let tower = towers[index]
    tower.run(.sequence([.scale(to: mastered ? 1.11 : 1.06, duration: 0.10),
                         .scale(to: 1, duration: 0.18)]), withKey: "upgrade")
    if mastered {
      embers(CGPoint(x: point.x, y: point.y + 105), f.accent, count: 6, spread: 64, texture: "shard")
    }
  }

  @discardableResult private func recoil(_ index: Int) -> Fort? {
    guard let game, game.run.battle.forts.indices.contains(index) else { return nil }
    let f = game.run.battle.forts[index]
    guard !game.reducedMotion, towers.indices.contains(index),
      let art = towers[index].childNode(withName: "art") else { return f }
    let strength = 0.045 + CGFloat(f.depth) * 0.012
    let kick: SKAction
    switch f.kind {
    case .archer:
      kick = .rotate(toAngle: (f.secondPath ? -0.75 : 1) * strength, duration: 0.04)
    case .kiln:
      kick = .scaleY(to: 1 - strength * (f.secondPath ? 1.5 : 1), duration: 0.06)
    case .rime:
      kick = .scaleX(to: 1 + strength * (f.secondPath ? 1.5 : 1), duration: 0.09)
    case .storm:
      kick = f.secondPath ? .scaleY(to: 1 + strength, duration: 0.04)
        : .rotate(toAngle: -strength, duration: 0.04)
    case .sun:
      kick = f.secondPath ? .scale(to: 1 + strength, duration: 0.1)
        : .scaleY(to: 1 + strength, duration: 0.08)
    case .thorn:
      kick = .scaleX(to: 1 - strength, duration: 0.05)
    case .ballista:
      kick = .group([.scaleY(to: 1 - strength * 1.4, duration: 0.05), .rotate(toAngle: strength * 0.6, duration: 0.05)])
    case .belfry:
      // The whole belfry sways with its bell.
      kick = .rotate(toAngle: (f.shots % 2 == 0 ? 1 : -1) * strength * 0.8, duration: 0.12)
    }
    art.run(.sequence([kick, .group([.scale(to: 1, duration: 0.15), .rotate(toAngle: 0, duration: 0.15)])]),
      withKey: "recoil")
    return f
  }
  private func bolt(_ a: CGPoint, _ b: CGPoint, width: CGFloat) -> CGPath {
    let path = CGMutablePath()
    path.move(to: a)
    let steps = 5
    let nx = -(b.y - a.y)
    let ny = b.x - a.x
    let len = max(1, hypot(nx, ny))
    for k in 1..<steps {
      let t = CGFloat(k) / CGFloat(steps)
      let j = CGFloat.random(in: -width...width)
      path.addLine(to: CGPoint(x: a.x + (b.x - a.x) * t + nx / len * j, y: a.y + (b.y - a.y) * t + ny / len * j))
    }
    path.addLine(to: b)
    return path
  }
  private func lightning(_ points: [CGPoint], _ color: UIColor, thick: CGFloat, jitter: CGFloat = 16) {
    let path = CGMutablePath()
    for (a, b) in zip(points, points.dropFirst()) { path.addPath(bolt(a, b, width: jitter)) }
    for (w, c, alpha) in [(thick * 2.6, color, 0.45), (thick, UIColor.white, 1.0)] {
      let line = SKShapeNode(path: path)
      line.strokeColor = c.withAlphaComponent(alpha)
      line.lineWidth = w
      line.lineCap = .round
      line.lineJoin = .round
      line.zPosition = 9
      addChild(line)
      fade(line, after: 0.2)
    }
  }

  // Use the projectile’s scene clock for the flash, the number and the chime. In particular,
  // doubling the simulation rate does not halve SpriteKit flight durations. Map changes cancel waits.
  private func contact(_ hit: Damage, delay: TimeInterval, lite: Bool) {
    guard hit.delivery != .ongoing && hit.result != .miss else { return }
    if !lite, let glint = actors[hit.id]?.glint {
      let pulse = SKAction.sequence([
        .wait(forDuration: delay), .fadeAlpha(to: hit.result.critical ? 0.83 : 0.48, duration: 0),
        .fadeOut(withDuration: hit.result.critical ? 0.14 : 0.08),
      ])
      glint.run(pulse)
    }
    guard hit.result.critical else { return }
    let at = hit.at.sk
    let lift: CGFloat = hit.foe.flies ? 82 : hit.foe == .boss ? 79 : 41
    let accent = SKAction.run { [weak self] in
      guard let self, let game = self.game, game.active else { return }
      let now = CACurrentMediaTime()
      game.critical(at: now)
      // One four-point glint per cluster, below the bar and clear of the damage text.
      guard !game.reducedMotion, now - self.lastGlint >= 0.15 else { return }
      self.lastGlint = now
      let mark = self.sprite("mark-crit", width: 73)
      mark.position = CGPoint(x: at.x, y: at.y + lift)
      mark.zRotation = 0.24
      mark.setScale(0.42)
      self.impacts.addChild(mark)
      mark.run(.sequence([
        .scale(to: 1, duration: 0.045),
        .group([.scale(to: 0.37, duration: 0.14), .fadeOut(withDuration: 0.14)]),
        .removeFromParent(),
      ]))
    }
    impacts.run(.sequence([.wait(forDuration: lite ? 0 : delay), accent]))
  }

  func effects(_ effects: [Effect]) {
    guard !effects.isEmpty else { return }
    let lite = game?.reducedMotion == true
    var landing: TimeInterval? = nil
    var flight: TimeInterval = 0
    let emberFlight = 0.34
    for effect in effects {
      switch effect {
      case .damage(let hit):
        guard let game else { continue }
        let delay: TimeInterval
        switch hit.delivery {
        case .arrow: delay = flight
        case .ember: delay = emberFlight
        case .meteor: delay = 0.4
        case .arrowstorm: delay = 0.3
        case .ongoing, .instant: delay = 0
        }
        contact(hit, delay: delay, lite: lite)
        guard game.run.profile.damageNumbers else { continue }
        numbers.receive(hit, tick: game.ticks, delay: delay, still: lite)
      case .shot(let fort, let from, let to, let t, let heavy):
        let source = recoil(fort)
        let colour = source?.accent ?? t.tint
        let depth = CGFloat(source?.depth ?? 0)
        let secondary = source?.secondPath == true
        var a = from.sk
        // Ricochets start at the struck foe rather than a tower top.
        a.y += t == .sun || (fort < 0 && t == .archer) ? 0 : 70 + depth * 12
        var z = to.sk
        z.y += 30
        let distance = hypot(z.x - a.x, z.y - a.y)
        if lite {
          if t == .kiln { landing = 0 }
          else { flash(z, colour, heavy ? 48 : 30, 0.22, texture: t == .sun ? "rune" : "ring") }
          continue
        }
        switch t {
        case .archer:
          let head: UIColor = heavy ? .fxSun : colour
          let deadshot = source.map { $0.has(0, 3) && $0.shots % 4 == 0 } ?? false
          let arrow = SKSpriteNode(texture: glow(deadshot ? "beam" : secondary ? "fletched" : "arrow", head))
          let length = (heavy ? 58.0 : 42.0) + depth * (secondary ? 2 : 8)
          arrow.size = CGSize(width: deadshot ? 105 : length, height: deadshot ? 23 : 10 + depth * 2)
          arrow.position = a
          arrow.zRotation = atan2(z.y - a.y, z.x - a.x)
          arrow.zPosition = 9
          addChild(arrow)
          flight = TimeInterval(distance / 1900)
          arrow.run(.sequence([.move(to: z, duration: flight), .removeFromParent()]))
        case .kiln:
          // A lobbed fireball on an arc. The blast effect that follows waits for it to land.
          let ball = SKSpriteNode(texture: glow(secondary ? "shard" : "mote", colour))
          let diameter = 42 + depth * 5
          ball.size = CGSize(width: secondary ? diameter * 0.66 : diameter, height: diameter)
          if secondary { ball.run(.rotate(byAngle: .pi * 2, duration: emberFlight)) }
          else { ball.blendMode = .add }
          ball.position = a
          ball.zPosition = 9
          addChild(ball)
          let arc = CGMutablePath()
          arc.move(to: a)
          arc.addQuadCurve(to: z, control: CGPoint(x: (a.x + z.x) / 2, y: max(a.y, z.y) + (secondary ? 85 : 140)))
          ball.run(.sequence([.follow(arc, asOffset: false, orientToPath: false, duration: emberFlight), .removeFromParent()]))
          landing = emberFlight
        case .sun:
          let pillar = SKSpriteNode(texture: glow("pillar", colour))
          pillar.size = CGSize(width: heavy ? 70 : 48, height: secondary ? 220 : 320 + depth * 26)
          pillar.anchorPoint = CGPoint(x: 0.5, y: 0)
          pillar.position = CGPoint(x: z.x, y: z.y - 20)
          pillar.blendMode = .add
          pillar.zPosition = 9
          pillar.yScale = 0.2
          addChild(pillar)
          pillar.run(.sequence([.scaleY(to: 1, duration: 0.07), .fadeOut(withDuration: 0.3), .removeFromParent()]))
          flash(CGPoint(x: z.x, y: z.y - 20), colour, 46 + depth * 6, 0.3, texture: secondary ? "rune" : "ring")
        case .thorn:
          // A spinning briar shard that bursts into a puff of blight.
          let shard = SKSpriteNode(texture: glow("shard", colour))
          shard.size = CGSize(width: 14 + depth * 2, height: 26 + depth * 3)
          shard.position = a
          shard.zPosition = 9
          addChild(shard)
          flight = TimeInterval(distance / 1500)
          let arc = CGMutablePath()
          arc.move(to: a)
          arc.addQuadCurve(to: z, control: CGPoint(x: (a.x + z.x) / 2, y: max(a.y, z.y) + 40))
          shard.run(.group([.rotate(byAngle: .pi * 3, duration: flight),
                            .sequence([.follow(arc, asOffset: false, orientToPath: false, duration: flight), .removeFromParent()])]))
          flash(z, .fxBlight, heavy ? 34 : 24, 0.3, texture: "mote", delay: flight)
        case .ballista:
          // A long iron bolt that flies the tower's full reach. Lances and barrage bolts are heavier.
          let bolt = SKSpriteNode(texture: glow(heavy ? "beam" : "fletched", heavy ? .fxSun : colour))
          bolt.size = CGSize(width: heavy ? 120 : 70 + depth * 6, height: heavy ? 26 : 14)
          bolt.position = a
          bolt.zRotation = atan2(z.y - a.y, z.x - a.x)
          bolt.zPosition = 9
          addChild(bolt)
          let time = TimeInterval(distance / 2600)
          bolt.run(.sequence([.move(to: z, duration: time), .fadeOut(withDuration: 0.06), .removeFromParent()]))
          // A faint wake marks the line every foe on it was struck along.
          let wake = SKSpriteNode(texture: glow("beam", colour))
          wake.size = CGSize(width: distance, height: heavy ? 18 : 8)
          wake.position = CGPoint(x: (a.x + z.x) / 2, y: (a.y + z.y) / 2)
          wake.zRotation = bolt.zRotation
          wake.blendMode = .add
          wake.alpha = 0.45
          wake.zPosition = 8.5
          addChild(wake)
          fade(wake, after: 0.25)
        default:
          break
        }
      case .chain(let fort, let points):
        // Skyforge chains begin at an enemy and have no source tower.
        let source = recoil(fort)
        let colour = source?.accent ?? .white
        var pts = points.map(\.sk)
        if let source { pts[0].y += 90 + CGFloat(source.depth) * 12 }
        lightning(pts, colour, thick: lite ? 3 : 3 + CGFloat(source?.depth ?? 0), jitter: source?.secondPath == true ? 5 : 16)
        for p in pts.dropFirst() { flash(p, colour, 30, 0.2) }
      case .pulse(let fort, let at, let radius):
        guard let f = recoil(fort) else { continue }
        if f.kind == .belfry {
          // A toll: two bronze rings roll out from the bell.
          var bell = at.sk
          bell.y += 90 + CGFloat(f.depth) * 8
          flash(bell, f.accent, 40, 0.25, texture: "mote")
          flash(at.sk, f.accent, radius, 0.5)
          if !lite { flash(at.sk, f.accent, radius * 0.7, 0.4, delay: 0.1) }
          continue
        }
        flash(at.sk, f.accent, radius, 0.45, texture: f.secondPath ? "ring" : "frost")
        if f.secondPath && !lite {
          flash(at.sk, .white, radius * (0.45 + Double(f.depth) * 0.08), 0.32, texture: "frost", delay: 0.09)
        } else {
          embers(at.sk, .fxFrost, count: 3 + f.depth, spread: CGFloat(radius) * 0.7, texture: "shard")
        }
      case .blast(let at, let radius):
        flash(at.sk, landing == nil ? Tower.sun.tint : .fxEmber, radius, 0.32, delay: landing ?? 0)
        if let landing { embers(at.sk, .fxEmber, count: 7, spread: CGFloat(radius) * 0.8, delay: landing) }
        landing = nil
      case .strike(let at, let radius, let kind):
        strike(at.sk, radius, kind)
      case .shatter(let at):
        embers(at.sk, .fxFrost, count: 8, spread: 70, texture: "shard")
        flash(at.sk, .white, 40, 0.2)
      case .reaction(let r, let at):
        reaction(r, at.sk)
      case .line(let a, let z, let kind):
        line(a.sk, z.sk, kind)
      case .heal(let at, let radius):
        flash(at.sk, UIColor(red: 0.45, green: 1, blue: 0.5, alpha: 1), radius, 0.5, texture: "rune")
      case .shieldBreak(let at):
        var p = at.sk
        p.y += 44
        embers(p, UIColor(red: 1, green: 0.7, blue: 0.3, alpha: 1), count: 9, spread: 80, texture: "shard")
        flash(p, .white, 60, 0.25)
        popup("Shield broken", p, UIColor(red: 1, green: 0.75, blue: 0.35, alpha: 1))
      case .crack(let at):
        var p = at.sk
        p.y += 50
        embers(p, .fxEmber, count: 12, spread: 110, texture: "shard")
        flash(p, .fxEmber, 90, 0.35)
        popup("Shell cracked", p, UIColor(red: 1, green: 0.62, blue: 0.3, alpha: 1))
      case .mercy(let at):
        popup("+1 ♥", at.sk, UIColor(red: 1, green: 0.5, blue: 0.55, alpha: 1))
        flash(at.sk, Tower.sun.tint, 60, 0.4)
      case .supplies(let amount):
        game?.showIncome(amount)
      case .arrival(let kind):
        guard kind == .boss, let b = game?.run.battle, let boss = b.units.last(where: { $0.kind == .boss })
        else { continue }
        // Telegraph the boss where it enters, with a horn and a warning pulse.
        let at = b.position(boss).sk
        flash(at, .fxBlood, 150, 0.8)
        popup(b.mission.delve && b.wave == b.mission.waves ? "The delve lord wakes" : "Boss approaches", at, UIColor(red: 1, green: 0.45, blue: 0.4, alpha: 1))
        game?.alarm()
      case .fall(let id, let p, let foe):
        fallen.insert(id)
        flash(p.sk, .fxSun, foe == .boss ? 140 : 34, foe == .boss ? 0.5 : 0.25)
        if foe == .boss {
          embers(p.sk, .fxSun, count: lite ? 6 : 16, spread: 160)
          shake(delay: 0)
          if !lite { hitstop = 0.14 }
          game?.impact()
        }
      case .breach(let p): flash(p.sk, .fxBlood, 110)
      case .cast:
        for n in actors.values { flash(n.root.position, .fxFrost, 70) }
      }
    }
  }

  private func strike(_ p: CGPoint, _ radius: Double, _ kind: Strike) {
    if game?.reducedMotion == true && (kind == .arrows || kind == .meteor) {
      flash(p, kind == .arrows ? .white : .fxEmber, radius)
      return
    }
    switch kind {
    case .arrows:
      for k in 0..<12 {
        let arrow = SKSpriteNode(texture: glow("fletched", .fxLeaf))
        arrow.size = CGSize(width: 40, height: 9)
        let target = CGPoint(
          x: p.x + .random(in: -radius...radius) * 0.8, y: p.y + .random(in: -radius...radius) * 0.6)
        arrow.position = CGPoint(x: target.x - 60, y: target.y + 260)
        arrow.zRotation = atan2(-260, 60)
        arrow.zPosition = 11
        arrow.alpha = 0
        addChild(arrow)
        arrow.run(
          .sequence([
            .wait(forDuration: Double(k) * 0.025), .fadeIn(withDuration: 0),
            .move(to: target, duration: 0.18), .removeFromParent(),
          ]))
      }
      flash(p, .fxLeaf, radius, 0.35, delay: 0.3)
    case .meteor:
      let rock = SKSpriteNode(texture: glow("mote", .fxEmber))
      rock.size = CGSize(width: 90, height: 90)
      rock.blendMode = .add
      rock.position = CGPoint(x: p.x + 260, y: p.y + 520)
      rock.zPosition = 11
      addChild(rock)
      rock.run(.sequence([.move(to: p, duration: 0.4), .removeFromParent()]))
      flash(p, .fxEmber, radius * 1.3, 0.45, delay: 0.4)
      embers(p, .fxSun, count: 10, spread: CGFloat(radius), delay: 0.4)
      shake(delay: 0.4)
    case .freeze:
      flash(p, .fxFrost, radius, 0.6, texture: "frost")
      flash(p, .white, radius * 0.9, 0.5)
      embers(p, .fxFrost, count: 12, spread: CGFloat(radius) * 0.9, texture: "shard")
    case .flare:
      flash(p, Tower.sun.tint, radius, 0.6)
      for k in 0..<8 {
        let ray = SKSpriteNode(texture: glow("pillar", Tower.sun.tint))
        ray.size = CGSize(width: 30, height: radius)
        ray.anchorPoint = CGPoint(x: 0.5, y: 0)
        ray.position = p
        ray.zRotation = CGFloat(k) / 8 * 2 * .pi
        ray.blendMode = .add
        ray.zPosition = 10
        addChild(ray)
        fade(ray, after: 0.45)
      }
    case .skybolt:
      lightning([CGPoint(x: p.x + 40, y: p.y + 600), p], .white, thick: 6)
      flash(p, .fxArc, 70, 0.3)
    case .phoenix:
      // Two sweeping wings of fire rise from the fallen foe.
      flash(p, .fxEmber, radius, 0.4)
      guard game?.reducedMotion == false else { return }
      for side in [-1.0, 1.0] {
        for k in 0..<5 {
          let feather = SKSpriteNode(texture: glow("shard", k % 2 == 0 ? .fxEmber : .fxSun))
          feather.size = CGSize(width: 14, height: 30)
          feather.position = p
          feather.zRotation = CGFloat(side) * (0.3 + CGFloat(k) * 0.25)
          feather.blendMode = .add
          feather.zPosition = 10
          addChild(feather)
          let out = CGVector(dx: side * (30 + Double(k) * 14), dy: 40 + Double(k) * 10)
          feather.run(.sequence([.group([.move(by: out, duration: 0.4), .fadeOut(withDuration: 0.4)]), .removeFromParent()]))
        }
      }
    case .blizzard:
      flash(p, .white, radius, 0.6, texture: "frost")
      embers(p, .fxFrost, count: 14, spread: CGFloat(radius), texture: "shard")
    case .roots:
      flash(p, .fxBriar, radius, 0.5, texture: "rune")
      embers(p, .fxBriar, count: 6, spread: CGFloat(radius) * 0.8, texture: "shard")
    case .wither:
      flash(p, .fxBlight, radius, 0.5, texture: "mote")
      embers(p, .fxBlight, count: 6, spread: CGFloat(radius), texture: "shard")
    case .peal:
      // Three widening bronze rings and a short tremor.
      for k in 0..<3 { flash(p, .fxBronze, radius * (0.5 + Double(k) * 0.25), 0.55, delay: Double(k) * 0.12) }
      shake(delay: 0)
    case .gatebell:
      flash(p, .fxBronze, radius * 0.5, 0.5, texture: "rune")
      flash(p, .fxSun, radius, 0.6, delay: 0.1)
    case .bolt, .gale, .beam:
      break
    }
  }

  // MARK: Reactions and legendary effects

  private let callouts = SKNode()
  private var lastPopup = [String: TimeInterval]()
  /// Callout text with a heavy ink outline, matching the damage numbers. Callouts come from a
  /// small fixed set (reactions, shields, mercy, bosses), so each renders once and is reused.
  private func banner(_ text: String, _ color: UIColor) -> SKTexture {
    let key = "banner:" + text
    if let cached = textures[key] { return cached }
    let font = UIFont(name: "AlegreyaSans-Black", size: 38) ?? .boldSystemFont(ofSize: 38)
    let ink = UIColor(red: 0.06, green: 0.04, blue: 0.09, alpha: 0.96)
    let label = text as NSString
    let bounds = label.size(withAttributes: [.font: font])
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1.5
    let image = UIGraphicsImageRenderer(
      size: CGSize(width: ceil(bounds.width) + 16, height: ceil(bounds.height) + 14), format: format
    ).image { context in
      context.cgContext.setLineJoin(.round)
      label.draw(at: CGPoint(x: 8, y: 9), withAttributes: [
        .font: font, .strokeColor: ink, .strokeWidth: 15, .foregroundColor: ink,
      ])
      label.draw(at: CGPoint(x: 8, y: 7), withAttributes: [.font: font, .foregroundColor: color])
    }
    let texture = SKTexture(image: image)
    textures[key] = texture
    return texture
  }

  private func popup(_ text: String, _ p: CGPoint, _ color: UIColor) {
    let now = CACurrentMediaTime()
    if let last = lastPopup[text], now - last < 0.95 { return }
    lastPopup[text] = now
    let label = SKSpriteNode(texture: banner(text, color))
    // Keep reaction names to one side of the impact column, clear of health and damage.
    let side: CGFloat = p.x < size.width / 2 ? 1 : -1
    let x = game?.run.profile.damageNumbers == true ? p.x + 212 * side : p.x
    let half = label.size.width * 0.55 + 7
    let center = min(size.width - half, max(half, x))
    for lift: CGFloat in [100, 160, 220, 40] {
      let y = min(size.height - 80, p.y + lift)
      label.position = CGPoint(x: center, y: y)
      if !callouts.children.contains(where: {
        abs($0.position.y - y) < 52 && abs($0.position.x - center) < half + $0.frame.width / 2
      }) && !numbers.layer.children.contains(where: {
        abs($0.position.y - y) < 55 && abs($0.position.x - center) < half + 45
      }) { break }
    }
    label.setScale(0.6)
    callouts.addChild(label)
    if game?.reducedMotion == true {
      label.setScale(1)
      fade(label, after: 1)
      return
    }
    label.run(
      .sequence([
        .scale(to: 1.1, duration: 0.12), .scale(to: 1, duration: 0.08),
        .group([.moveBy(x: 0, y: 50, duration: 0.7), .sequence([.wait(forDuration: 0.4), .fadeOut(withDuration: 0.3)])]),
        .removeFromParent(),
      ]))
  }

  private func reaction(_ r: Reaction, _ p: CGPoint) {
    switch r {
    case .thermal:
      flash(p, .white, 80, 0.45)
      flash(p, .fxEmber, 60, 0.3)
      embers(p, UIColor(white: 0.95, alpha: 1), count: 8, spread: 70)
      popup("Thermal Shock", p, UIColor(red: 1, green: 0.8, blue: 0.6, alpha: 1))
    case .superconduct:
      flash(p, .fxFrost, 110, 0.4, texture: "frost")
      let spokes = (0..<5).map { k -> CGPoint in
        let a = CGFloat(k) / 5 * 2 * .pi
        return CGPoint(x: p.x + cos(a) * 90, y: p.y + sin(a) * 70)
      }
      for s in spokes { lightning([p, s], .fxFrost, thick: 2) }
      popup("Superconduct", p, UIColor(red: 0.6, green: 0.9, blue: 1, alpha: 1))
    case .overload:
      flash(p, .fxArc, 95, 0.35)
      flash(p, .fxEmber, 70, 0.3, delay: 0.05)
      embers(p, .fxEmber, count: 10, spread: 95)
      popup("Overload", p, UIColor(red: 1, green: 0.6, blue: 1, alpha: 1))
    case .pinpoint:
      flash(p, Tower.sun.tint, 34, 0.25, texture: "rune")
      popup("Pinpoint", p, Tower.sun.tint)
    }
  }

  private func line(_ a: CGPoint, _ z: CGPoint, _ kind: Strike) {
    var from = a
    from.y += 70
    let length = hypot(z.x - from.x, z.y - from.y)
    let angle = atan2(z.y - from.y, z.x - from.x)
    let mid = CGPoint(x: (from.x + z.x) / 2, y: (from.y + z.y) / 2)
    if game?.reducedMotion == true {
      let band = SKSpriteNode(texture: glow("beam", kind == .beam ? Tower.sun.tint : kind == .bolt ? .fxSteel : .fxFrost))
      band.size = CGSize(width: length, height: kind == .beam ? 70 : 25)
      band.position = mid
      band.zRotation = angle
      band.zPosition = 11
      addChild(band)
      fade(band, after: 0.45)
      return
    }
    switch kind {
    case .beam:
      // A wide band of dawn light that swells, then fades.
      let beam = SKSpriteNode(texture: glow("beam", Tower.sun.tint))
      beam.size = CGSize(width: length, height: 110)
      beam.position = mid
      beam.zRotation = angle
      beam.blendMode = .add
      beam.zPosition = 11
      beam.yScale = 0.1
      addChild(beam)
      beam.run(.sequence([.scaleY(to: 1, duration: 0.1), .wait(forDuration: 0.15), .fadeOut(withDuration: 0.45), .removeFromParent()]))
      shake(delay: 0)
    case .bolt:
      // The Skypiercer: a white-hot bolt with a steel wake down the whole line.
      let head = SKSpriteNode(texture: glow("beam", .fxSun))
      head.size = CGSize(width: 140, height: 30)
      head.position = from
      head.zRotation = angle
      head.zPosition = 11
      addChild(head)
      head.run(.sequence([.move(to: z, duration: TimeInterval(length / 3200)), .removeFromParent()]))
      let wake = SKSpriteNode(texture: glow("beam", .fxSteel))
      wake.size = CGSize(width: length, height: 40)
      wake.position = mid
      wake.zRotation = angle
      wake.blendMode = .add
      wake.zPosition = 10.5
      addChild(wake)
      fade(wake, after: 0.5)
    default:
      // A gale lance: a spinning spearhead trailed by wind ribbons.
      let head = SKSpriteNode(texture: glow("arrow", UIColor(red: 0.75, green: 1, blue: 0.85, alpha: 1)))
      head.size = CGSize(width: 90, height: 22)
      head.position = from
      head.zRotation = angle
      head.zPosition = 11
      addChild(head)
      let time = TimeInterval(length / 2600)
      head.run(.sequence([.move(to: z, duration: time), .removeFromParent()]))
      for k in 0..<3 {
        let ribbon = SKSpriteNode(texture: glow("beam", UIColor(red: 0.6, green: 1, blue: 0.8, alpha: 1)))
        ribbon.size = CGSize(width: length, height: 18 - CGFloat(k) * 4)
        ribbon.position = CGPoint(x: mid.x, y: mid.y + CGFloat(k - 1) * 12)
        ribbon.zRotation = angle
        ribbon.blendMode = .add
        ribbon.alpha = 0
        ribbon.zPosition = 10
        addChild(ribbon)
        ribbon.run(.sequence([.wait(forDuration: Double(k) * 0.05), .fadeAlpha(to: 0.7, duration: 0.08), .fadeOut(withDuration: 0.4), .removeFromParent()]))
      }
    }
  }

  /// A death pop: the body squashes flat and fades, then a few motes rise. One node, 0.2 s.
  private func pop(_ actor: Actor) {
    let body = actor.body
    body.removeAllActions()
    body.removeFromParent()
    actor.glint?.removeAllActions()
    actor.glint?.alpha = 0.48
    body.position = CGPoint(x: actor.root.position.x, y: actor.root.position.y + body.position.y)
    body.zPosition = actor.root.zPosition
    addChild(body)
    let sx = body.xScale
    let squash = SKAction.group([
      .scaleX(to: sx * 1.35, y: 0.25, duration: 0.16), .fadeOut(withDuration: 0.18),
    ])
    squash.timingMode = .easeIn
    body.run(.sequence([.scaleX(to: sx * 0.85, y: 1.2, duration: 0.05), squash, .removeFromParent()]))
  }

  private func shake(delay: TimeInterval) {
    guard game?.reducedMotion == false else { return }
    let jolt = SKAction.sequence([
      .moveBy(x: 8, y: -6, duration: 0.04), .moveBy(x: -14, y: 10, duration: 0.05),
      .moveBy(x: 6, y: -4, duration: 0.05),
    ])
    for node in children where node.zPosition <= -9 {
      node.run(.sequence([.wait(forDuration: delay), jolt]))
    }
  }

  override func update(_ currentTime: TimeInterval) {
    guard let game, game.active else {
      resetClock()
      return
    }
    let phase = game.run.battle.phase
    guard
      phase == .fighting || (phase == .ready && game.run.battle.wave > 0 && game.run.profile.auto)
    else {
      resetClock()
      return
    }
    let frame = previous == 0 ? 0 : min(0.2, currentTime - previous)
    previous = currentTime
    if hitstop > 0 {
      // Hold the simulation for an impact frame. Effects keep moving at a crawl.
      hitstop -= frame
      speed = hitstop > 0 ? 0.25 : 1
      return
    }
    elapsed += frame * Double(game.speed)
    while elapsed >= Battle.step && game.active {
      elapsed -= Battle.step
      if elapsed < Battle.step {
        previousDistances.removeAll(keepingCapacity: true)
        for u in game.run.battle.units { previousDistances[u.id] = u.distance }
      }
      game.step()
    }
    sync(interpolation: elapsed / Battle.step)
  }
}
