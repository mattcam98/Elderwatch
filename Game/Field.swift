import SpriteKit

extension Point {
  fileprivate var sk: CGPoint { CGPoint(x: x, y: 1448 - y) }
}
extension Tower {
  fileprivate var tint: UIColor {
    [.systemYellow, .systemOrange, .cyan, .systemPurple, .yellow][index]
  }
}

final class Field: SKScene {
  weak var game: Game?
  private var actors = [Int: SKNode]()
  private var sites = [Int: SKNode]()
  private var textures = [String: SKTexture]()
  private var previous = 0.0
  private var elapsed = 0.0
  private let focus = SKNode()
  private var previousDistances = [Int: Double]()
  override init() {
    super.init(size: CGSize(width: 1086, height: 1448))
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
  /// Effects use small pre-rendered glow textures instead of SKShapeNode glow, which needs an
  /// extra off-screen pass for every node on every frame.
  private func glow(_ shape: String, _ color: UIColor) -> SKTexture {
    let key = shape + color.description
    if let t = textures[key] { return t }
    let size = shape == "beam" ? CGSize(width: 64, height: 24) : CGSize(width: 64, height: 64)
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
      case "ring":
        c.setFillColor(color.withAlphaComponent(0.35).cgColor)
        c.fillEllipse(in: rect.insetBy(dx: 6, dy: 6))
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(4)
        c.strokeEllipse(in: rect.insetBy(dx: 6, dy: 6))
      default:
        let colors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
        let gradient = CGGradient(
          colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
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
  func resetClock() {
    previous = 0
    elapsed = 0
  }
  func loadMap() {
    guard let game else { return }
    let b = game.run.battle
    removeAllChildren()
    sites.removeAll()
    actors.removeAll()
    previousDistances.removeAll(keepingCapacity: true)
    textures = textures.filter { !Land.allCases.map(\.rawValue).contains($0.key) }
    let terrain = sprite(b.mission.land.rawValue, width: 1086)
    terrain.anchorPoint = .zero
    terrain.zPosition = -10
    addChild(terrain)
    if b.mission.delve {
      // Delves reuse the road beneath a cold, torchless dusk.
      let dusk = SKSpriteNode(
        color: UIColor(red: 0.42, green: 0.36, blue: 0.66, alpha: 1), size: terrain.size)
      dusk.anchorPoint = .zero
      dusk.blendMode = .multiply
      dusk.zPosition = -9
      addChild(dusk)
    }
    focus.zPosition = 1
    addChild(focus)
    if !game.reducedMotion {
      for _ in 0..<18 {
        let speck = SKSpriteNode(texture: glow("mote", .yellow))
        let side = CGFloat.random(in: 10...20)
        speck.size = CGSize(width: side, height: side)
        speck.blendMode = .add
        speck.alpha = 0
        speck.position = CGPoint(x: Int.random(in: 0...1086), y: Int.random(in: 0...1400))
        speck.zPosition = 3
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
    drawSites()
    sync()
  }

  private func circle(_ radius: Double, color: UIColor, fill: CGFloat = 0.16) -> SKShapeNode {
    let ring = SKShapeNode(circleOfRadius: radius)
    ring.strokeColor = color
    ring.lineWidth = 5
    ring.fillColor = color.withAlphaComponent(fill)
    return ring
  }

  func drawSites() {
    guard let game else { return }
    let b = game.run.battle
    focus.removeAllChildren()
    for (i, p) in b.road.sites.enumerated() {
      let f = b.forts[i]
      let key = (f?.kind.rawValue ?? "site") + String(f?.branch ?? 0)
      if sites[i]?.name != key {
        sites[i]?.removeFromParent()
        let base = SKNode()
        base.name = key
        base.zPosition = 4 + p.y / 1600
        base.position = p.sk
        let shadow = SKShapeNode(ellipseOf: CGSize(width: 146, height: 62))
        shadow.fillColor = UIColor.black.withAlphaComponent(0.34)
        shadow.strokeColor = .clear
        shadow.position.y = -10
        shadow.zPosition = -0.1
        base.addChild(shadow)
        let art = sprite(f?.kind.rawValue ?? "site", width: f == nil ? 143 : 154)
        art.anchorPoint = CGPoint(x: 0.5, y: f == nil ? 0.40 : 0.22)
        art.name = "art"
        base.addChild(art)
        if f == nil {
          let disk = circle(31, color: UIColor(red: 1, green: 0.87, blue: 0.52, alpha: 1))
          disk.fillColor = UIColor(red: 0.10, green: 0.15, blue: 0.12, alpha: 0.9)
          disk.position.y = 11
          disk.zPosition = 0.1
          base.addChild(disk)
          for angle: CGFloat in [0, .pi / 2] {
            let bar = SKShapeNode(rectOf: CGSize(width: 34, height: 8), cornerRadius: 4)
            bar.zPosition = 0.1
            bar.zRotation = angle
            bar.fillColor = UIColor(red: 1, green: 0.91, blue: 0.68, alpha: 1)
            bar.strokeColor = .clear
            disk.addChild(bar)
          }
        } else if let f, f.branch != 0 {
          let badge = circle(23, color: .systemYellow)
          badge.fillColor = .black
          badge.zPosition = 0.1
          badge.position = CGPoint(x: 46, y: -12)
          let label = SKLabelNode(text: f.branch == 1 ? "↗" : "ϟ")
          label.verticalAlignmentMode = .center
          label.fontSize = 34
          label.zPosition = 0.1
          badge.addChild(label)
          base.addChild(badge)
        }
        addChild(base)
        sites[i] = base
      }
      if game.site == i || (game.pick != nil && f == nil) {
        let ring = circle(84, color: .yellow, fill: 0.3)
        ring.yScale = 0.67
        ring.position = p.sk
        focus.addChild(ring)
        if game.site == i {
          let area = circle(f.map { b.reach($0, game.run.profile) } ?? 96, color: .white)
          area.position = p.sk
          focus.addChild(area)
        }
      }
    }
  }

  private func actor(_ u: Unit) -> SKNode {
    let root = SKNode()
    let lord = u.kind == .boss && game?.run.battle.mission.delve == true && game?.run.battle.wave == 7
    let art = sprite(
      u.kind.rawValue, width: lord ? 214 : u.kind == .boss ? 169 : (u.kind == .golem ? 109 : 94))
    art.anchorPoint = CGPoint(x: 0.5, y: 0.12)
    art.name = "body"
    if game?.reducedMotion == false {
      let period = u.kind == .wolf ? 0.11 : 0.21
      let hop = SKAction.moveBy(x: 0, y: u.kind == .shade ? 13 : 6, duration: period)
      art.run(.repeatForever(.sequence([hop, hop.reversed()])))
    }
    root.addChild(art)
    let bar = SKSpriteNode(color: .black, size: CGSize(width: art.size.width * 0.78, height: 13))
    bar.position.y = art.size.height + 6
    let life = SKSpriteNode(color: .systemRed, size: CGSize(width: bar.size.width - 5, height: 8))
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
    let road = b.road
    for u in b.units {
      let node = actors[u.id] ?? actor(u)
      let start = previousDistances[u.id] ?? u.distance
      let distance = start + (u.distance - start) * interpolation
      let p = road.at(distance)
      node.position = p.sk
      node.zPosition = 6 + p.y / 1500
      if let body = node.childNode(withName: "body") as? SKSpriteNode {
        body.xScale = road.at(distance + 1).x < p.x ? -1 : 1
        let boss = u.kind == .boss && (b.mission.land != .vale || b.mission.delve)
        let tint: UIColor =
          b.mission.delve ? .systemPurple : b.mission.land == .abbey ? .systemOrange : .systemIndigo
        body.color = u.stun > 0 ? .yellow : u.chill > 0 ? .cyan : tint
        body.colorBlendFactor = u.chill > 0 || u.stun > 0 ? 0.48 : boss ? 0.46 : 0
      }
      node.childNode(withName: "bar/hp")?.xScale = max(0, u.hp / u.maxHP)
    }
    for (i, node) in actors where !b.units.contains(where: { $0.id == i }) {
      node.removeFromParent()
      actors[i] = nil
    }
  }

  func effects(_ effects: [Effect]) {
    for effect in effects {
      switch effect {
      case .shot(let site, let from, let to, let t):
        var a = from.sk
        var z = to.sk
        a.y += site >= 0 ? 114 : 35
        z.y += 35
        if game?.reducedMotion == false, let icon = sites[site]?.childNode(withName: "art") {
          icon.run(.sequence([.scale(to: 1.08, duration: 0.06), .scale(to: 1, duration: 0.13)]))
        }
        let line = SKSpriteNode(texture: glow("beam", t.tint))
        line.size = CGSize(width: hypot(z.x - a.x, z.y - a.y), height: t == .archer ? 14 : 24)
        line.position = CGPoint(x: (z.x + a.x) / 2, y: (z.y + a.y) / 2)
        line.zPosition = 8
        line.zRotation = atan2(z.y - a.y, z.x - a.x)
        line.blendMode = .add
        addChild(line)
        line.run(.sequence([.fadeOut(withDuration: 0.16), .removeFromParent()]))
        if t == .kiln { burst(z, t.tint, game?.run.profile.wears(.resin) == true ? 222 : 148) }
      case .fall(let p, _): burst(p.sk, .yellow, 43)
      case .breach(let p): burst(p.sk, .red, 124)
      case .cast:
        for n in actors.values { burst(n.position, .cyan, 94) }
      }
    }
  }

  private func burst(_ p: CGPoint, _ color: UIColor, _ size: Double) {
    let spark = SKSpriteNode(texture: glow("ring", color))
    spark.size = CGSize(width: size * 2.2, height: size * 2.2)
    spark.position = p
    spark.setScale(0.3)
    spark.zPosition = 9
    addChild(spark)
    spark.run(
      .sequence([
        .group([.scale(to: 1, duration: 0.29), .fadeOut(withDuration: 0.29)]), .removeFromParent(),
      ]))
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
