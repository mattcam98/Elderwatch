import SpriteKit

extension Point {
  var sk: CGPoint { CGPoint(x: x, y: Layout.height - y) }
}
extension Tower {
  var tint: UIColor {
    [
      UIColor(red: 1, green: 0.86, blue: 0.45, alpha: 1), .systemOrange, .cyan, .systemPurple,
      UIColor(red: 1, green: 0.93, blue: 0.6, alpha: 1),
    ][index]
  }
}
private let pathColours = [UIColor(red: 1, green: 0.8, blue: 0.3, alpha: 1), UIColor.cyan]

final class Field: SKScene {
  weak var game: Game?
  private var actors = [Int: SKNode]()
  private var towers = [SKNode]()
  private var hazardNodes = [SKSpriteNode]()
  private var textures = [String: SKTexture]()
  private static var terrain = [Land: SKTexture]()
  private var previous = 0.0
  private var elapsed = 0.0
  private let focus = SKNode()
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
      let mote = b.mission.land == .vault ? UIColor.cyan : b.mission.land == .abbey ? .orange : .yellow
      for _ in 0..<18 {
        let speck = SKSpriteNode(texture: glow("mote", mote))
        let side = CGFloat.random(in: 10...20)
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
              .group([drift, .sequence([.fadeIn(withDuration: 2), .fadeOut(withDuration: 2)])]),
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
      "beam": CGSize(width: 64, height: 24), "arrow": CGSize(width: 64, height: 14),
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
      case "arrow":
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

  private func circle(_ radius: Double, color: UIColor, fill: CGFloat = 0.16) -> SKShapeNode {
    let ring = SKShapeNode(circleOfRadius: radius)
    ring.strokeColor = color
    ring.lineWidth = 4
    ring.fillColor = color.withAlphaComponent(fill)
    return ring
  }

  // MARK: Towers, selection and the placement ghost

  private func towerNode(_ f: Fort) -> SKNode {
    let base = SKNode()
    base.position = f.at.sk
    base.zPosition = 4 + (Layout.height - f.at.y) / -2000 + 1
    let shadow = SKShapeNode(ellipseOf: CGSize(width: 104, height: 42))
    shadow.fillColor = UIColor.black.withAlphaComponent(0.32)
    shadow.strokeColor = .clear
    shadow.position.y = -6
    shadow.zPosition = -0.2
    base.addChild(shadow)
    if let deep = f.ranks.firstIndex(where: { $0 == 3 }) {
      let rune = SKSpriteNode(texture: glow("rune", pathColours[deep]))
      rune.size = CGSize(width: 120, height: 60)
      rune.alpha = 0.85
      rune.zPosition = -0.1
      base.addChild(rune)
      if game?.reducedMotion == false {
        rune.run(.repeatForever(.sequence([.fadeAlpha(to: 0.4, duration: 1.2), .fadeAlpha(to: 0.9, duration: 1.2)])))
      }
    }
    let art = sprite(f.kind.rawValue, width: Self.towerWidth * (1 + CGFloat(f.level) * 0.03))
    art.anchorPoint = CGPoint(x: 0.5, y: 0.16)
    art.name = "art"
    base.addChild(art)
    // Rank pips: gold for the first path, cyan for the second.
    var x = -CGFloat(f.level - 1) * 8
    for path in 0..<2 {
      for _ in 0..<f.ranks[path] {
        let pip = SKSpriteNode(texture: glow("shard", pathColours[path]))
        pip.size = CGSize(width: 11, height: 18)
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
      towers.forEach { $0.removeFromParent() }
      towers = zip(b.forts, keys).map { f, key in
        let node = towerNode(f)
        node.name = key
        node.zPosition = 5 + CGFloat(f.at.y) / 1500
        addChild(node)
        return node
      }
    }
    if let i = game.selected, b.forts.indices.contains(i) {
      let f = b.forts[i]
      let area = circle(b.reach(i, game.run.profile), color: .white, fill: 0.12)
      area.position = f.at.sk
      focus.addChild(area)
      if f.kind == .sun && f.ranks[1] > 0 || f.kind == .storm && f.ranks[1] == 3 {
        let aura = circle(f.kind == .sun ? 200 : 220, color: pathColours[1], fill: 0.06)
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
        let ring = SKSpriteNode(texture: glow("mote", .red))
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
        b.reach(t, at: p, game.run.profile), color: ok ? .white : .systemRed, fill: ok ? 0.14 : 0.2)
      area.position = p.sk
      focus.addChild(area)
      let foot = circle(Layout.footprint, color: ok ? .green : .red, fill: 0.35)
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
        pixels[i] = 70
        pixels[i + 1] = 10
        pixels[i + 2] = 20
        pixels[i + 3] = 140
      }
    }
    let data = Data(pixels)
    let texture = SKTexture(data: data, size: CGSize(width: w, height: h), flipped: true)
    texture.filteringMode = .linear
    textures[key] = texture
    return texture
  }

  // MARK: Enemies

  private func actor(_ u: Unit) -> SKNode {
    let root = SKNode()
    let b = game?.run.battle
    let lord = u.kind == .boss && b?.mission.delve == true && b?.wave == 7
    let width: CGFloat =
      lord ? 190 : u.kind == .boss ? 150 : u.kind == .golem ? 96 : u.kind == .golemling ? 62
      : u.kind == .warden ? 92 : 82
    let art: SKSpriteNode
    if u.kind == .wisp {
      // Wisps are abstract: a bright core in a soft halo, circled by two motes.
      art = SKSpriteNode(texture: glow("mote", .cyan))
      art.size = CGSize(width: 70, height: 70)
      art.blendMode = .add
      let core = SKSpriteNode(texture: glow("mote", .white))
      core.size = CGSize(width: 26, height: 26)
      core.blendMode = .add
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
        orbit.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 1.1)))
        art.addChild(orbit)
      }
      art.anchorPoint = CGPoint(x: 0.5, y: 0.5)
    } else {
      art = sprite(u.kind.art, width: width)
      art.anchorPoint = CGPoint(x: 0.5, y: 0.12)
    }
    art.name = "body"
    if u.kind.veiled { art.alpha = 0.55 }
    if u.kind == .warden {
      let shield = SKSpriteNode(texture: glow("ring", UIColor(red: 1, green: 0.75, blue: 0.35, alpha: 1)))
      shield.size = CGSize(width: 108, height: 108)
      shield.position.y = 44
      shield.alpha = 0.85
      shield.zPosition = 0.15
      shield.name = "shield"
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
      let period = u.kind == .wolf ? 0.11 : 0.21
      let hop = SKAction.moveBy(x: 0, y: u.kind == .shade ? 13 : 6, duration: period)
      art.run(.repeatForever(.sequence([hop, hop.reversed()])))
    }
    root.addChild(art)
    let bar = SKSpriteNode(color: .black, size: CGSize(width: art.size.width * 0.78, height: 11))
    bar.position.y = art.size.height + 4
    let life = SKSpriteNode(color: .systemRed, size: CGSize(width: bar.size.width - 4, height: 7))
    life.position.x = -life.size.width / 2
    life.name = "hp"
    life.anchorPoint.x = 0
    life.zPosition = 0.1
    bar.addChild(life)
    bar.name = "bar"
    bar.zPosition = 0.2
    root.addChild(bar)
    actors[u.id] = root
    addChild(root)
    return root
  }

  func sync(interpolation: Double = 1) {
    guard let b = game?.run.battle else { return }
    for u in b.units {
      let node = actors[u.id] ?? actor(u)
      var shown = u
      let start = previousDistances[u.id] ?? u.distance
      shown.distance = start + (u.distance - start) * interpolation
      let p = b.position(shown)
      node.position = p.sk
      if u.kind.flies { node.position.y += 70 + 8 * sin(CGFloat(u.distance) / 30) }
      node.zPosition = 5 + p.y / 1500
      if let body = node.childNode(withName: "body") as? SKSpriteNode {
        var ahead = shown
        ahead.distance += 2
        body.xScale = b.position(ahead).x < p.x ? -1 : 1
        let boss = u.kind == .boss && (b.mission.land != .vale || b.mission.delve)
        let tint: UIColor =
          u.stun > 0 ? .yellow : u.burn > 0 ? .orange : u.shock > 0 ? .systemPurple
          : u.chill > 0 ? .cyan : u.sear > 0 ? UIColor(red: 1, green: 0.9, blue: 0.5, alpha: 1)
          : u.kind == .warden ? UIColor(red: 0.85, green: 0.55, blue: 0.25, alpha: 1)
          : u.kind == .mender ? UIColor(red: 0.45, green: 0.95, blue: 0.5, alpha: 1)
          : b.mission.delve ? .systemPurple : b.mission.land == .abbey ? .systemOrange : .systemIndigo
        if u.kind != .wisp {
          body.color = tint
          let status = u.stun > 0 || u.burn > 0 || u.shock > 0 || u.chill > 0 || u.sear > 0
          body.colorBlendFactor =
            status ? 0.45 : boss ? 0.46 : u.kind == .warden || u.kind == .mender ? 0.55 : 0
          if u.kind == .mender { body.alpha = 1 }
        }
      }
      node.childNode(withName: "shield")?.isHidden = u.shield <= 0
      node.childNode(withName: "bar/hp")?.xScale = max(0, u.hp / u.maxHP)
    }
    for (i, node) in actors where !b.units.contains(where: { $0.id == i }) {
      node.removeFromParent()
      actors[i] = nil
    }
    // Burning ground, blizzards and static fields.
    while hazardNodes.count < b.hazards.count {
      let fire = SKSpriteNode(texture: glow("mote", .orange))
      fire.blendMode = .add
      fire.zPosition = 3
      addChild(fire)
      hazardNodes.append(fire)
    }
    while hazardNodes.count > b.hazards.count { hazardNodes.removeLast().removeFromParent() }
    let colours: [UIColor] = [.orange, .cyan, .systemPurple]
    for (h, node) in zip(b.hazards, hazardNodes) {
      let colour = colours[min(h.kind, 2)]
      if node.userData?["kind"] as? Int != h.kind {
        node.texture = glow(h.kind == 1 ? "frost" : "mote", colour)
        node.userData = ["kind": h.kind]
      }
      if h.kind == 1 { node.zRotation += 0.05 }
      node.position = h.at.sk
      node.size = CGSize(width: h.radius * 2.2, height: h.radius * 1.6)
      node.alpha = min(0.8, h.time) * (0.85 + 0.15 * sin(CACurrentMediaTime() * 20))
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
    spark.setScale(0.3)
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
  private func recoil(_ fort: Int) {
    guard game?.reducedMotion == false, towers.indices.contains(fort),
      let art = towers[fort].childNode(withName: "art")
    else { return }
    art.removeAction(forKey: "recoil")
    art.run(
      .sequence([
        .group([.scaleX(to: 1.07, duration: 0.05), .scaleY(to: 0.93, duration: 0.05)]),
        .scale(to: 1, duration: 0.14),
      ]), withKey: "recoil")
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
  private func lightning(_ points: [CGPoint], _ color: UIColor, thick: CGFloat) {
    let path = CGMutablePath()
    for (a, b) in zip(points, points.dropFirst()) { path.addPath(bolt(a, b, width: 16)) }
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

  func effects(_ effects: [Effect]) {
    let lite = game?.run.profile.economy == true
    for effect in effects {
      switch effect {
      case .shot(let fort, let from, let to, let t, let heavy):
        recoil(fort)
        var a = from.sk
        // Ricochets start at the struck foe rather than a tower top.
        a.y += t == .sun || (fort < 0 && t == .archer) ? 0 : 70
        var z = to.sk
        z.y += 30
        let distance = hypot(z.x - a.x, z.y - a.y)
        switch t {
        case .archer:
          let arrow = SKSpriteNode(texture: glow("arrow", heavy ? .systemYellow : .white))
          arrow.size = heavy ? CGSize(width: 64, height: 16) : CGSize(width: 42, height: 10)
          arrow.position = a
          arrow.zRotation = atan2(z.y - a.y, z.x - a.x)
          arrow.zPosition = 9
          addChild(arrow)
          let time = TimeInterval(distance / 1900)
          arrow.run(.sequence([.move(to: z, duration: time), .removeFromParent()]))
          if heavy { flash(z, .systemYellow, 50, 0.25, delay: time) }
        case .kiln:
          // A lobbed fireball on an arc. The blast effect that follows waits for it to land.
          let ball = SKSpriteNode(texture: glow("mote", .orange))
          ball.size = CGSize(width: 44, height: 44)
          ball.blendMode = .add
          ball.position = a
          ball.zPosition = 9
          addChild(ball)
          let arc = CGMutablePath()
          arc.move(to: a)
          arc.addQuadCurve(to: z, control: CGPoint(x: (a.x + z.x) / 2, y: max(a.y, z.y) + 140))
          ball.run(.sequence([.follow(arc, asOffset: false, orientToPath: false, duration: 0.34), .removeFromParent()]))
          landing = 0.34
        case .sun:
          let pillar = SKSpriteNode(texture: glow("pillar", Tower.sun.tint))
          pillar.size = CGSize(width: heavy ? 70 : 48, height: 360)
          pillar.anchorPoint = CGPoint(x: 0.5, y: 0)
          pillar.position = CGPoint(x: z.x, y: z.y - 20)
          pillar.blendMode = .add
          pillar.zPosition = 9
          pillar.yScale = 0.2
          addChild(pillar)
          pillar.run(.sequence([.scaleY(to: 1, duration: 0.07), .fadeOut(withDuration: 0.3), .removeFromParent()]))
          flash(CGPoint(x: z.x, y: z.y - 20), Tower.sun.tint, 46, 0.3)
        default:
          break
        }
      case .chain(let fort, let points):
        recoil(fort)
        var pts = points.map(\.sk)
        pts[0].y += 90
        lightning(pts, .systemPurple, thick: lite ? 3 : 4)
        for p in pts.dropFirst() { flash(p, .systemPurple, 30, 0.2) }
      case .pulse(let fort, let at, let radius):
        recoil(fort)
        flash(at.sk, .cyan, radius, 0.45, texture: "frost")
        if !lite { embers(at.sk, .white, count: 6, spread: CGFloat(radius) * 0.7, texture: "shard") }
      case .blast(let at, let radius):
        let delay = landing
        landing = 0
        flash(at.sk, delay > 0 ? .systemOrange : Tower.sun.tint, radius, 0.32, delay: delay)
        if delay > 0 && !lite { embers(at.sk, .orange, count: 7, spread: CGFloat(radius) * 0.8, delay: delay) }
      case .strike(let at, let radius, let kind):
        strike(at.sk, radius, kind)
      case .shatter(let at):
        embers(at.sk, .cyan, count: 8, spread: 70, texture: "shard")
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
      case .mercy(let at):
        popup("+1 ♥", at.sk, UIColor(red: 1, green: 0.5, blue: 0.55, alpha: 1))
        flash(at.sk, Tower.sun.tint, 60, 0.4)
      case .fall(let p, _): flash(p.sk, .yellow, 34, 0.25)
      case .breach(let p): flash(p.sk, .red, 110)
      case .cast:
        for n in actors.values { flash(n.position, .cyan, 70) }
      }
    }
  }
  private var landing: TimeInterval = 0

  private func strike(_ p: CGPoint, _ radius: Double, _ kind: Strike) {
    switch kind {
    case .arrows:
      for k in 0..<12 {
        let arrow = SKSpriteNode(texture: glow("arrow", .white))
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
      flash(p, .white, radius, 0.35, delay: 0.3)
    case .meteor:
      let rock = SKSpriteNode(texture: glow("mote", .systemOrange))
      rock.size = CGSize(width: 90, height: 90)
      rock.blendMode = .add
      rock.position = CGPoint(x: p.x + 260, y: p.y + 520)
      rock.zPosition = 11
      addChild(rock)
      rock.run(.sequence([.move(to: p, duration: 0.4), .removeFromParent()]))
      flash(p, .systemOrange, radius * 1.3, 0.45, delay: 0.4)
      embers(p, .yellow, count: 10, spread: CGFloat(radius), delay: 0.4)
      shake(delay: 0.4)
    case .freeze:
      flash(p, .cyan, radius, 0.6, texture: "frost")
      flash(p, .white, radius * 0.9, 0.5)
      embers(p, .cyan, count: 12, spread: CGFloat(radius) * 0.9, texture: "shard")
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
      flash(p, .systemPurple, 70, 0.3)
    case .phoenix:
      // Two sweeping wings of fire rise from the fallen foe.
      flash(p, .systemOrange, radius, 0.4)
      guard game?.reducedMotion == false else { return }
      for side in [-1.0, 1.0] {
        for k in 0..<5 {
          let feather = SKSpriteNode(texture: glow("shard", k % 2 == 0 ? .orange : .yellow))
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
      embers(p, .cyan, count: 14, spread: CGFloat(radius), texture: "shard")
    case .gale, .beam:
      break
    }
  }

  // MARK: Reactions and legendary effects

  private var lastPopup = [String: TimeInterval]()
  private func popup(_ text: String, _ p: CGPoint, _ color: UIColor) {
    let now = CACurrentMediaTime()
    if let last = lastPopup[text], now - last < 0.35 { return }
    lastPopup[text] = now
    let label = SKLabelNode(fontNamed: "Georgia-Bold")
    label.text = text
    label.fontSize = 30
    label.fontColor = color
    label.position = CGPoint(x: p.x, y: p.y + 90)
    label.zPosition = 40
    label.setScale(0.6)
    let shadow = SKLabelNode(fontNamed: "Georgia-Bold")
    shadow.text = text
    shadow.fontSize = 30
    shadow.fontColor = UIColor.black.withAlphaComponent(0.7)
    shadow.position = CGPoint(x: 2, y: -2)
    shadow.zPosition = -0.1
    label.addChild(shadow)
    addChild(label)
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
      flash(p, .orange, 60, 0.3)
      embers(p, UIColor(white: 0.95, alpha: 1), count: 8, spread: 70)
      popup("Thermal Shock", p, UIColor(red: 1, green: 0.8, blue: 0.6, alpha: 1))
    case .superconduct:
      flash(p, .cyan, 110, 0.4, texture: "frost")
      let spokes = (0..<5).map { k -> CGPoint in
        let a = CGFloat(k) / 5 * 2 * .pi
        return CGPoint(x: p.x + cos(a) * 90, y: p.y + sin(a) * 70)
      }
      for s in spokes { lightning([p, s], .cyan, thick: 2) }
      popup("Superconduct", p, UIColor(red: 0.6, green: 0.9, blue: 1, alpha: 1))
    case .overload:
      flash(p, .systemPurple, 95, 0.35)
      flash(p, .orange, 70, 0.3, delay: 0.05)
      embers(p, .orange, count: 10, spread: 95)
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
    if previous != 0 { elapsed += min(0.2, currentTime - previous) * Double(game.speed) }
    previous = currentTime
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
