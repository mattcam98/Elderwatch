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
  static let fxMoss = UIColor(fx: 0.58, 0.9, 0.32)
  static let fxIron = UIColor(fx: 0.3, 0.33, 0.4)
}
extension Tower {
  var tint: UIColor { [UIColor.fxGold, .fxEmber, .fxFrost, .fxArc, .fxSun, .fxBriar, .fxSteel, .fxBronze][index] }
}
extension Trait {
  /// One hue per elite: its ring on the field and its mark in the wave preview.
  var tint: UIColor { [UIColor.fxMoss, .fxFrost, .fxArc, .fxSteel][index] }
  /// The deeper colour of the ground an elite stands on, strong enough to show on grass and road.
  var pool: UIColor {
    [UIColor(fx: 0.2, 0.55, 0.1), UIColor(fx: 0.3, 0.66, 0.95), UIColor(fx: 0.46, 0.26, 0.86), .fxIron][index]
  }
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
    /// The walk cycle, advanced in `sync` rather than by a repeating action per foe.
    var frames: [SKTexture] = []
    var period = 1.0
    var frame = -1
    let phase = Double.random(in: 0..<1)
    /// Ice over a chilled foe, made on its first chill, and the tier it shows (0 hidden).
    var ice: SKSpriteNode?
    var iceTier = 0
  }
  /// Advances with the scene, at the simulation's speed, so feet keep pace at 2×. At 3× it stays
  /// at twice the pace: a faster cycle would skip frames of the walk rather than read as speed.
  private var gait = 0.0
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
  private var walks = [String: [SKTexture]]()
  private static var terrain = [Land: SKTexture]()
  private var previous = 0.0
  private var elapsed = 0.0
  private let focus = SKNode()
  let numbers = DamageNumbers()
  private var previousDistances = [Int: Double]()
  static let towerWidth: CGFloat = 116
  /// The Eclipse: a violet dusk over the land and a slow golden corona while Ascension burns.
  private let veil = SKSpriteNode(color: UIColor(red: 0.09, green: 0.03, blue: 0.16, alpha: 1), size: .zero)
  private let corona = SKSpriteNode()
  private var veiled = false

  static let board = CGSize(width: Layout.width, height: Layout.height)
  /// The board keeps its proportions on every iPhone. The scene grows to the view's aspect and
  /// a camera centres the board; up to a tenth of extra width the board stretches, past that the
  /// land painting carries on past its sides.
  private let eye = SKCameraNode()

  override init() {
    super.init(size: Self.board)
    scaleMode = .fill
    backgroundColor = .black
    eye.position = CGPoint(x: Layout.width / 2, y: Layout.height / 2)
    addChild(eye)
    camera = eye
  }

  /// How far the board may widen so its hedges and fences meet the sides of the screen.
  static let stretch: CGFloat = 1.1

  /// The scene size for a view of this width-to-height ratio; WatchView maps touches with it too.
  /// A view up to a tenth wider than the board stretches the board to fill it exactly. A wider one
  /// stretches it by that tenth and shows the painting past each side, which reaches a fifth of the
  /// board (Tools/Blender/lands/land.py BLEED). Past that, or on a view taller than the board, which
  /// no iPhone has, the scene stretches.
  static func scene(aspect: CGFloat) -> CGSize {
    let board = Layout.width / Layout.height
    let ratio = min(board * 1.4, max(board, aspect / stretch))
    return CGSize(width: (Layout.height * ratio).rounded(), height: Layout.height)
  }

  /// Sizes the scene to the view's width-to-height ratio. Returns true when it changed.
  @discardableResult func fit(aspect: CGFloat) -> Bool {
    guard aspect.isFinite, aspect > 0 else { return false }
    let target = Self.scene(aspect: aspect)
    guard abs(target.width - size.width) > 0.5 || abs(target.height - size.height) > 0.5 else { return false }
    size = target
    if game != nil { loadMap() }
    return true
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
    // The Blender bake (Tools/art.py lands) ships as a JPEG; Painter stays as the fallback.
    let baked = Bundle.main.path(forResource: "land-" + land.rawValue, ofType: "jpg")
      .flatMap(UIImage.init(contentsOfFile:)).map(SKTexture.init(image:))
    let image = baked ?? Painter.paint(land).map { SKTexture(cgImage: $0) } ?? SKTexture()
    terrain[land] = image
    return image
  }

  func loadMap() {
    guard let game else { return }
    let b = game.run.battle
    removeAllChildren()
    addChild(eye)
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
    ghostLayer.removeAllChildren()
    ghostKey = nil
    actors.removeAll()
    hazardNodes.removeAll()
    previousDistances.removeAll(keepingCapacity: true)
    let land = Self.texture(b.mission.land)
    let ground = SKSpriteNode(texture: land)
    // The bake is wider than the board; its height matches the board and its middle lines up with it.
    ground.size = CGSize(width: Layout.height * land.size().width / max(1, land.size().height), height: Layout.height)
    ground.anchorPoint = CGPoint(x: 0.5, y: 0)
    ground.position = CGPoint(x: Layout.width / 2, y: 0)
    ground.zPosition = -10
    addChild(ground)
    addChild(ghostLayer)
    if b.mission.delve {
      // Delves reuse the road beneath a cold, torchless dusk.
      let dusk = SKSpriteNode(
        color: UIColor(red: 0.42, green: 0.36, blue: 0.66, alpha: 1),
        size: CGSize(width: size.width + 8, height: size.height + 8))
      dusk.position = CGPoint(x: Layout.width / 2, y: Layout.height / 2)
      dusk.blendMode = .multiply
      dusk.zPosition = -9
      addChild(dusk)
    }
    focus.zPosition = 2
    addChild(focus)
    veil.removeAllActions()
    veil.size = CGSize(width: size.width + 8, height: size.height + 8)
    veil.position = CGPoint(x: Layout.width / 2, y: Layout.height / 2)
    veil.zPosition = -8
    veil.alpha = 0
    addChild(veil)
    corona.removeAllActions()
    corona.texture = glow("ring", .fxSun)
    corona.size = CGSize(width: 1500, height: 1500)
    corona.position = veil.position
    corona.blendMode = .add
    corona.zPosition = -7
    corona.alpha = 0
    addChild(corona)
    veiled = false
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
    drawPortals(b.mission.land, still: game.reducedMotion)
    drawForts()
    sync()
    // A Long Watch and the training yard can crown an Elder, and a Long Watch fields champions:
    // their lights are made here rather than in the frame the first one appears.
    if b.mission.long || b.mission.sandbox {
      for shape in ["mote", "rune", "beam", "pillar", "shard"] { _ = glow(shape, .fxPaper) }
    }
    if b.mission.long {
      for shape in ["mote", "ring", "frost", "shard"] { _ = glow(shape, .white) }
    }
    // Decode and pack the foe atlas off the main thread before the first wave needs it.
    if !Self.warmed {
      Self.warmed = true
      DispatchQueue.global(qos: .userInitiated).async { Self.foes.preload {} }
    }
  }
  private static var warmed = false

  /// The floating portal (Tools/fx.py fx-portal) is drawn this size, hovering a little above the road.
  static let portalSize = CGSize(width: 84, height: 110)
  /// A floating violet portal at the start of each road, at the first point where all of it shows,
  /// so foes come out of it as soon as they reach the board. Portals sort by depth with foes, so a
  /// foe stays hidden behind one until it steps through. Tools/art.py portal_spots is the Python twin.
  private func drawPortals(_ land: Land, still: Bool) {
    let size = Self.portalSize, hover: CGFloat = 4
    var spots = [(at: Point, ahead: Point)]()
    for road in land.layout.paths {
      let inside = stride(from: 0.0, through: road.length, by: 4).lazy.first {
        let p = road.at($0)
        return (24...Layout.width - 24).contains(p.x) && (116...Layout.height - 116).contains(p.y)
      }
      guard let d = inside, !spots.contains(where: { $0.at.distance(road.at(d)) < 1 }) else { continue }
      spots.append((road.at(d), road.at(d + 24)))
    }
    let violet = UIColor(fx: 0.72, 0.45, 1)
    for (p, ahead) in spots {
      let portal = SKNode()
      portal.position = p.sk
      portal.zPosition = 5 + CGFloat(p.y) / 1500
      addChild(portal)
      // Its light on the road beneath, under any foe standing there.
      let pool = SKSpriteNode(texture: glow("mote", violet))
      pool.size = CGSize(width: size.width * 1.5, height: 34)
      pool.blendMode = .add
      pool.alpha = 0.45
      pool.zPosition = -0.1
      portal.addChild(pool)
      // A road entering from a side sees the portal turned towards it, so it narrows.
      let body = SKNode()
      body.position = CGPoint(x: 0, y: hover + size.height / 2)
      body.xScale = abs(ahead.x - p.x) > abs(ahead.y - p.y) ? 0.45 : 1
      portal.addChild(body)
      let face = SKSpriteNode(texture: glow("portal", violet))
      face.size = size
      body.addChild(face)
      // The swirl turns inside the oval: a stretched parent keeps it filling the portal as it spins.
      let oval = SKNode()
      oval.yScale = size.height / size.width
      oval.zPosition = 0.01
      body.addChild(oval)
      let swirl = SKSpriteNode(texture: glow("swirl", violet))
      swirl.size = CGSize(width: size.width * 0.78, height: size.width * 0.78)
      swirl.blendMode = .add
      oval.addChild(swirl)
      guard !still else { continue }
      swirl.zRotation = .random(in: 0...(.pi * 2))
      swirl.run(.repeatForever(.rotate(byAngle: -.pi * 2, duration: 6)))
      let bob = SKAction.moveBy(x: 0, y: 4, duration: 1.8)
      bob.timingMode = .easeInEaseOut
      body.run(.repeatForever(.sequence([bob, bob.reversed()])))
      let brighten = SKAction.fadeAlpha(to: 0.7, duration: 1.6)
      let dim = SKAction.fadeAlpha(to: 0.35, duration: 1.6)
      brighten.timingMode = .easeInEaseOut
      dim.timingMode = .easeInEaseOut
      pool.run(.repeatForever(.sequence([brighten, dim])))
      // A few sparks drift up off the rim and fade.
      for _ in 0..<4 {
        let spark = SKSpriteNode(texture: glow("mote", violet))
        let side = CGFloat.random(in: 6...10)
        spark.size = CGSize(width: side, height: side)
        spark.blendMode = .add
        spark.alpha = 0
        spark.zPosition = 0.02
        spark.position = CGPoint(x: CGFloat.random(in: -0.4...0.4) * size.width, y: CGFloat.random(in: 0.2...0.8) * size.height)
        portal.addChild(spark)
        spark.run(.repeatForever(.sequence([
          .wait(forDuration: .random(in: 0...2.5)),
          .group([.moveBy(x: 0, y: 36, duration: 1.4), .sequence([.fadeAlpha(to: 0.8, duration: 0.5), .fadeOut(withDuration: 0.9)])]),
          .moveBy(x: 0, y: -36, duration: 0),
        ])))
      }
    }
  }

  // MARK: Textures

  /// Small pre-rendered textures replace SKShapeNode glow, which costs an off-screen pass.
  private struct GlowKey: Hashable {
    let shape: String
    let rgba: UInt32
  }
  private var glows = [GlowKey: SKTexture]()
  private var fxArt = [String: UIImage]()
  private func glow(_ shape: String, _ color: UIColor) -> SKTexture {
    var r: CGFloat = 0, g: CGFloat = 0, bl: CGFloat = 0, a: CGFloat = 0
    color.getRed(&r, green: &g, blue: &bl, alpha: &a)
    func byte(_ v: CGFloat) -> UInt32 { UInt32(max(0, min(255, (v * 255).rounded()))) }
    let id = GlowKey(shape: shape, rgba: byte(r) << 24 | byte(g) << 16 | byte(bl) << 8 | byte(a))
    if let t = glows[id] { return t }
    let image: UIImage
    if let art = fxArt[shape] ?? Bundle.main.path(forResource: "fx-" + shape, ofType: "png").flatMap(UIImage.init(contentsOfFile:)) {
      fxArt[shape] = art
      // Greyscale effect art from Tools/fx.py, hard-lit over the colour: mid-grey takes the colour,
      // light greys go white-hot and dark greys deepen. The art's alpha is kept.
      let format = UIGraphicsImageRendererFormat()
      format.scale = 1
      let rect = CGRect(origin: .zero, size: art.size)
      image = UIGraphicsImageRenderer(size: art.size, format: format).image { ctx in
        color.setFill()
        ctx.fill(rect)
        art.draw(in: rect, blendMode: .hardLight, alpha: 1)
        art.draw(in: rect, blendMode: .destinationIn, alpha: 1)
      }
    } else {
      // A soft round falloff: tower shadows, and the fallback if an effect texture is missing.
      let size = CGSize(width: 64, height: 64)
      image = UIGraphicsImageRenderer(size: size).image { ctx in
        let colors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
        let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
        let mid = CGPoint(x: 32, y: 32)
        ctx.cgContext.drawRadialGradient(gradient, startCenter: mid, startRadius: 0, endCenter: mid, endRadius: 32, options: [])
      }
    }
    let texture = SKTexture(image: image)
    glows[id] = texture
    return texture
  }
  /// A solid projectile rendered with the towers (Tools/fx.py), pointing right, `width` long.
  private func shot(_ name: String, width: CGFloat) -> SKSpriteNode {
    let n = sprite("shot-" + name, width: width)
    n.zPosition = 9
    return n
  }
  /// A short streak in the path's colour behind a projectile, so hue stays a secondary cue.
  private func trail(_ shot: SKSpriteNode, _ color: UIColor, length: CGFloat, thick: CGFloat) {
    let streak = SKSpriteNode(texture: glow("beam", color))
    streak.size = CGSize(width: length, height: thick)
    streak.position = CGPoint(x: -shot.size.width * 0.3 - length * 0.4, y: 0)
    streak.blendMode = .add
    streak.alpha = 0.7
    streak.zPosition = -0.1
    shot.addChild(streak)
  }
  /// A brief bright hit: a star that pops and fades in under a fifth of a second.
  private func spark(_ p: CGPoint, _ color: UIColor, _ size: CGFloat, delay: TimeInterval = 0) {
    let s = SKSpriteNode(texture: glow("spark", color))
    s.size = CGSize(width: size, height: size)
    s.position = p
    s.zRotation = CGFloat.random(in: 0...CGFloat.pi)
    s.blendMode = .add
    s.zPosition = 10
    s.setScale(0.5)
    s.alpha = 0
    addChild(s)
    s.run(.sequence([.wait(forDuration: delay), .fadeIn(withDuration: 0),
                     .group([.scale(to: 1, duration: 0.08), .fadeOut(withDuration: 0.16)]), .removeFromParent()]))
  }
  /// Two puffs that swell, drift up and thin out: smoke after fire, spores after blight.
  /// Cosmetic particles allowed per frame. Mass volleys keep their hits, flashes and numbers
  /// but drop the extra embers and smoke that would otherwise stack hundreds of nodes at once.
  private static let flourishBudget = 48
  private var flourish = 0
  private func smoke(_ p: CGPoint, _ color: UIColor, _ radius: CGFloat, delay: TimeInterval = 0) {
    guard game?.reducedMotion == false, flourish < Self.flourishBudget else { return }
    flourish += 2
    for k in 0..<2 {
      let puff = SKSpriteNode(texture: glow("puff", color))
      let side = radius * (k == 0 ? 0.9 : 0.65)
      puff.size = CGSize(width: side, height: side)
      puff.position = CGPoint(x: p.x + CGFloat(k * 2 - 1) * radius * 0.22, y: p.y + CGFloat(k) * radius * 0.1)
      puff.zPosition = 9.5
      puff.alpha = 0
      puff.setScale(0.5)
      addChild(puff)
      puff.run(.sequence([
        .wait(forDuration: delay + Double(k) * 0.05), .fadeAlpha(to: 0.8, duration: 0),
        .group([.scale(to: 1.25, duration: 0.65), .moveBy(x: 0, y: radius * 0.45, duration: 0.65),
                .sequence([.wait(forDuration: 0.2), .fadeOut(withDuration: 0.45)])]),
        .removeFromParent(),
      ]))
    }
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
    let shadow = SKSpriteNode(texture: glow("shadow", UIColor(fx: 0.04, 0.04, 0.07)))
    shadow.size = CGSize(width: 132, height: 52)
    shadow.alpha = 0.55
    shadow.position = CGPoint(x: 12, y: 2)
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
    // Veteran stars float over the crown. A Legend stands in a ring of gold that breathes.
    if f.stars > 0 {
      let stars = SKSpriteNode(texture: banner(String(repeating: "★", count: f.stars), f.stars == 3 ? .fxSun : UIColor(red: 0.95, green: 0.85, blue: 0.6, alpha: 1)))
      stars.setScale(f.stars == 3 ? 0.9 : 0.75)
      stars.position = CGPoint(x: 0, y: 182)
      stars.zPosition = 0.3
      base.addChild(stars)
    }
    if f.stars == 3 {
      let halo = SKSpriteNode(texture: glow("ring", .fxSun))
      halo.size = CGSize(width: 150, height: 66)
      halo.alpha = 0.7
      halo.zPosition = -0.15
      halo.blendMode = .add
      base.addChild(halo)
      if game?.reducedMotion == false {
        halo.run(.repeatForever(.sequence([.scale(to: 1.12, duration: 0.9), .scale(to: 0.95, duration: 0.9)])))
      }
    }
    if f.isElder { crown(base, above: f.stars > 0 ? 232 : 192) }
    return base
  }

  /// An Elder is crowned in pale light, apart from the Legend's gold: it stands in a bright pool
  /// with a wide seal turning slowly on the ground, a shaft of light rises behind it and a fan of
  /// five crystals hangs over its roof.
  private func crown(_ base: SKNode, above y: CGFloat) {
    let still = game?.reducedMotion != false
    let pool = SKSpriteNode(texture: glow("mote", .fxPaper))
    pool.size = CGSize(width: 250, height: 116)
    pool.blendMode = .add
    pool.alpha = 0.6
    pool.zPosition = -0.13
    base.addChild(pool)
    // The seal turns inside a flattened parent, so it stays an ellipse on the ground as it spins.
    let ground = SKNode()
    ground.yScale = 0.46
    ground.zPosition = -0.12
    base.addChild(ground)
    let seal = SKSpriteNode(texture: glow("rune", .fxPaper))
    seal.size = CGSize(width: 210, height: 210)
    seal.blendMode = .add
    ground.addChild(seal)
    // A soft shaft with the pillar's drifting sparks inside it, both behind the tower.
    let shaft = SKSpriteNode(texture: glow("beam", .fxPaper))
    shaft.size = CGSize(width: 330, height: 58)
    shaft.zRotation = .pi / 2
    shaft.position.y = 171
    shaft.blendMode = .add
    shaft.alpha = 0.4
    shaft.zPosition = -0.06
    base.addChild(shaft)
    let column = SKSpriteNode(texture: glow("pillar", .fxPaper))
    column.size = CGSize(width: 110, height: 330)
    column.anchorPoint = CGPoint(x: 0.5, y: 0)
    column.position.y = 6
    column.blendMode = .add
    column.alpha = 0.8
    column.zPosition = -0.05
    base.addChild(column)
    let jewels = SKNode()
    jewels.position.y = y
    jewels.zPosition = 0.35
    base.addChild(jewels)
    let shine = SKSpriteNode(texture: glow("mote", .fxPaper))
    shine.size = CGSize(width: 150, height: 96)
    shine.position.y = 6
    shine.blendMode = .add
    shine.alpha = 0.6
    shine.zPosition = -0.01
    jewels.addChild(shine)
    for k in -2...2 {
      let jewel = SKSpriteNode(texture: glow("shard", .fxPaper))
      let rank = CGFloat(abs(k))
      jewel.size = CGSize(width: 27 - rank * 4, height: 46 - rank * 8)
      jewel.position = CGPoint(x: CGFloat(k) * (25 - rank * 2), y: 8 - rank * rank * 4)
      jewel.zRotation = CGFloat(-k) * 0.27
      jewels.addChild(jewel)
    }
    guard !still else { return }
    seal.run(.repeatForever(.rotate(byAngle: .pi * 2, duration: 28)))
    let lift = SKAction.moveBy(x: 0, y: 5, duration: 1.9)
    lift.timingMode = .easeInEaseOut
    jewels.run(.repeatForever(.sequence([lift, lift.reversed()])))
    let wax = SKAction.fadeAlpha(to: 0.5, duration: 2.2), wane = SKAction.fadeAlpha(to: 0.28, duration: 2.2)
    wax.timingMode = .easeInEaseOut
    wane.timingMode = .easeInEaseOut
    shaft.run(.repeatForever(.sequence([wax, wane])))
  }

  func drawForts() {
    guard let game else { return }
    let b = game.run.battle
    focus.removeAllChildren()
    let keys = b.forts.map { "\($0.kind.rawValue)\($0.ranks)\($0.at.x),\($0.at.y)★\($0.stars)\($0.isElder ? "♛" : "")" }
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
      shade.size = Self.board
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
    drawGhost()
  }

  /// The placement ghost follows the finger without rebuilding anything else.
  private let ghostLayer = SKNode()
  private var ghostKey: (Tower, Double, Bool)?
  func drawGhost() {
    guard let game, let t = game.pick, let p = game.ghost else {
      ghostLayer.isHidden = true
      return
    }
    let b = game.run.battle
    let ok = b.canPlace(t, at: p) && b.gold >= t.cost
    let reach = b.reach(t, at: p, game.run.profile)
    if ghostKey?.0 != t || ghostKey?.1 != reach || ghostKey?.2 != ok {
      ghostKey = (t, reach, ok)
      ghostLayer.removeAllChildren()
      ghostLayer.zPosition = 2
      ghostLayer.addChild(circle(reach, color: ok ? .fxPaper : .fxBlood, fill: ok ? 0.08 : 0.14))
      ghostLayer.addChild(circle(Layout.footprint, color: ok ? .fxLeaf : .fxBlood, fill: 0.28))
      let ghost = sprite(t.rawValue, width: Self.towerWidth)
      ghost.anchorPoint = CGPoint(x: 0.5, y: 0.16)
      ghost.alpha = 0.7
      ghostLayer.addChild(ghost)
    }
    ghostLayer.isHidden = false
    ghostLayer.position = p.sk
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
      let frames = walk(u.kind.art, broken: u.broke)
      art = SKSpriteNode(texture: frames[0])
      art.size = CGSize(width: width, height: width * frames[0].size().height / frames[0].size().width)
      art.anchorPoint = CGPoint(x: 0.5, y: 0.12)
    }
    if u.veiled { art.alpha = 0.55 }
    if let trait = u.trait { mark(root, trait, width: art.size.width, height: art.size.height, aloft: u.kind.flies) }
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
    // Walk strips carry each foe's own gait (the wolf's lope, the shade's float, the ram's jolt).
    if u.kind == .wisp, game?.reducedMotion == false {
      let hop = SKAction.moveBy(x: 0, y: 6, duration: 0.21)
      art.run(.repeatForever(.sequence([hop, hop.reversed()])))
    }
    root.addChild(art)
    let bar = SKSpriteNode(
      color: UIColor(red: 0.07, green: 0.06, blue: 0.06, alpha: 0.82), size: CGSize(width: min(84, art.size.width * 0.7), height: 9))
    bar.position.y = art.size.height + 4
    let life = SKSpriteNode(color: UIColor(fx: 0.84, 0.3, 0.24), size: CGSize(width: bar.size.width - 4, height: 5))
    life.position.x = -life.size.width / 2
    life.anchorPoint.x = 0
    // Bars sit in their own depth band above effects, and fills in the band above that, so all
    // 130 bars draw in one batch and all fills in another instead of breaking every foe's batch.
    life.zPosition = 1
    bar.addChild(life)
    bar.zPosition = 8
    root.addChild(bar)
    var glint: SKSpriteNode?
    if u.kind != .wisp {
      let copy = SKSpriteNode(texture: art.texture)
      copy.size = art.size
      copy.anchorPoint = art.anchorPoint
      copy.blendMode = .add
      copy.zPosition = 0.01
      copy.alpha = 0
      // Hidden between blows, so 130 idle glints cost no draws.
      copy.isHidden = true
      art.addChild(copy)
      glint = copy
    }
    var actor = Actor(root: root, life: life, body: art, shield: shieldNode, glint: glint)
    if u.kind != .wisp { pace(&actor, walk(u.kind.art, broken: u.broke), u.kind) }
    actors[u.id] = actor
    addChild(root)
    return actor
  }

  /// An elite stands in a pool of its own colour inside a ring, and carries a gem of that colour
  /// over a health bar framed in it, so it reads in a crowd and under any status tint: moss that
  /// breathes for Trollblood, a spiked ring of frost for Rimebound, violet for Veiled and a dark
  /// pool in a steel ring for Ironbound. White textures tinted per foe, so every elite on the
  /// field shares the same few batches.
  private func mark(_ root: SKNode, _ trait: Trait, width: CGFloat, height: CGFloat, aloft: Bool) {
    // A flier carries its ring around itself; a walker stands in one, flattened on the ground.
    let size = aloft ? CGSize(width: 112, height: 112) : CGSize(width: width * 1.7, height: width * 0.76)
    let pool = SKSpriteNode(texture: glow("mote", .white))
    pool.size = CGSize(width: size.width * 1.3, height: size.height * 1.3)
    pool.color = trait.pool
    pool.colorBlendFactor = 1
    pool.alpha = 0.85
    pool.zPosition = -0.12
    root.addChild(pool)
    let ring = SKSpriteNode(texture: glow(trait == .rime ? "frost" : "ring", .white))
    ring.size = size
    ring.color = trait.tint
    ring.colorBlendFactor = 1
    ring.zPosition = -0.11
    root.addChild(ring)
    let frame = SKSpriteNode(color: trait.tint, size: CGSize(width: min(84, width * 0.7) + 5, height: 14))
    frame.position.y = height + 4
    frame.zPosition = 7.9
    root.addChild(frame)
    let gem = SKSpriteNode(texture: glow("shard", .white))
    gem.size = CGSize(width: 24, height: 38)
    gem.color = trait.tint
    gem.colorBlendFactor = 1
    gem.position.y = height + 31
    // Above the band the health fills share (8 for bars, 9 for fills), so those still draw as one batch.
    gem.zPosition = 10.1
    root.addChild(gem)
    guard trait == .troll, game?.reducedMotion == false else { return }
    let swell = SKAction.group([.fadeAlpha(to: 0.95, duration: 1.3), .scale(to: 1.12, duration: 1.3)])
    let ebb = SKAction.group([.fadeAlpha(to: 0.45, duration: 1.3), .scale(to: 0.94, duration: 1.3)])
    swell.timingMode = .easeInEaseOut
    ebb.timingMode = .easeInEaseOut
    pool.run(.repeatForever(.sequence([swell, ebb])))
  }

  /// Walk cycles from Tools/art.py: a strip of square frames per foe. The Warden's strip holds
  /// four frames with its shield, then four with the shield broken.
  private func walk(_ name: String, broken: Bool) -> [SKTexture] {
    let key = "walk-\(name)\(broken ? "-broken" : "")"
    if let frames = walks[key] { return frames }
    let atlas = Self.foes  // Builds the atlas and the frame counts on first use.
    let count = Self.walkFrames[name] ?? 0
    let frames: [SKTexture]
    if count > 0 {
      let range = count == 8 ? (broken ? 4..<8 : 0..<4) : 0..<count
      frames = range.map { atlas.textureNamed("walk-\(name)-\($0)") }
    } else {
      frames = [SKTexture(imageNamed: "walk-" + name + ".png")]
    }
    walks[key] = frames
    return frames
  }

  /// Every walk frame of every foe in one runtime atlas, so a crowd of mixed foes draws in a
  /// few batches rather than one draw per body.
  private static var walkFrames = [String: Int]()
  private static let foes: SKTextureAtlas = {
    var images = [String: UIImage]()
    for name in ["goblin", "wolf", "golem", "shade", "boss", "warden", "mender", "ram"] {
      guard let path = Bundle.main.path(forResource: "walk-" + name, ofType: "png"),
        let strip = UIImage(contentsOfFile: path)?.cgImage
      else { continue }
      let side = strip.height
      let count = max(1, Int((Double(strip.width) / Double(side)).rounded()))
      for i in 0..<count {
        guard let frame = strip.cropping(to: CGRect(x: i * side, y: 0, width: side, height: side)) else { continue }
        images["walk-\(name)-\(i)"] = UIImage(cgImage: frame)
      }
      walkFrames[name] = count
    }
    // Chill ice, one frame per tier, rides in the same atlas so chilled crowds still batch.
    if let path = Bundle.main.path(forResource: "chill", ofType: "png"),
      let strip = UIImage(contentsOfFile: path)?.cgImage
    {
      let w = strip.width / 3
      for i in 0..<3 {
        guard let frame = strip.cropping(to: CGRect(x: i * w, y: 0, width: w, height: strip.height)) else { continue }
        images["chill-\(i)"] = UIImage(cgImage: frame)
      }
    }
    return SKTextureAtlas(dictionary: images)
  }()

  /// Loops a walk cycle with roughly one stride per half body width, so feet keep pace with the lane.
  private func pace(_ actor: inout Actor, _ frames: [SKTexture], _ kind: Foe) {
    actor.body.texture = frames[0]
    actor.frame = 0
    actor.frames = game?.reducedMotion == false ? frames : [frames[0]]
    actor.period = min(1, max(0.3, Double(actor.body.size.width) * 0.5 / kind.speed))
  }

  /// The chill ground line: Tools/Blender/foes/chill.py renders the feet 26 px up a 112 px frame.
  private static let chillGround: CGFloat = 26 / 112

  /// Ice at the feet while a foe is chilled: a light rime, crystal clusters, then a crust with tall
  /// shards, by the strongest Frost rank behind the chill. A still child of the body, so it flips
  /// with the foe, costs no actions and draws in the foe atlas's batch.
  private func chill(_ actor: inout Actor, _ tier: Int) {
    actor.iceTier = tier
    guard tier > 0 else {
      actor.ice?.isHidden = true
      return
    }
    let texture = Self.foes.textureNamed("chill-\(tier - 1)")
    if let ice = actor.ice {
      ice.texture = texture
      ice.isHidden = false
      return
    }
    let ice = SKSpriteNode(texture: texture)
    let width = actor.body.size.width
    ice.size = CGSize(width: width, height: width * texture.size().height / texture.size().width)
    ice.anchorPoint = CGPoint(x: 0.5, y: Self.chillGround)
    ice.zPosition = 0.005  // over its own body, under the hit glint
    actor.body.addChild(ice)
    actor.ice = ice
  }

  func sync(interpolation: Double = 1) {
    guard let b = game?.run.battle else { return }
    let reduced = game?.reducedMotion == true
    liveIDs.removeAll(keepingCapacity: true)
    for u in b.units {
      liveIDs.insert(u.id)
      var actor = actors[u.id] ?? actor(u)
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
          // Trollblood is mossy and Ironbound dark as plate whenever no status colours them.
          : u.trait == .troll ? .fxMoss : u.trait == .iron ? .fxIron
          : b.mission.delve ? .fxArc : b.mission.land == .abbey ? .fxEmber : .fxDusk
        if body.color != tint { body.color = tint }
        let status = u.stun > 0 || u.burn > 0 || u.shock > 0 || u.chill > 0 || u.sear > 0 || u.blight > 0
          || u.snare > 0
        body.colorBlendFactor = status ? 0.45 : boss ? 0.46 : u.trait == .troll ? 0.42 : u.trait == .iron ? 0.72 : 0
        // A broken boss flashes white-gold; a raging one burns red.
        if u.kind == .boss && u.reeling > 0 {
          body.color = .white
          body.colorBlendFactor = 0.35 + 0.25 * CGFloat(sin(gait * 18) * 0.5 + 0.5)
        } else if u.kind == .boss && u.surge > 0 {
          body.color = .fxBlood
          body.colorBlendFactor = 0.6
        }
      }
      var changed = false
      // Rimebound wears the heaviest ice for good: it is the cold, so no chill can take hold.
      let tier = u.kind == .wisp ? 0 : u.trait == .rime ? 3 : u.chill > 0 ? min(3, max(1, u.frostRank ?? 0)) : 0
      if tier != actor.iceTier {
        chill(&actor, tier)
        changed = true
      }
      if let shield = actor.shield, u.shield <= 0, !shield.isHidden {
        shield.isHidden = true
        pace(&actor, walk(u.kind.art, broken: true), u.kind)
        changed = true
      }
      // A Siege Ram cracks at half health, a warning that its wolves are about to spill out.
      if u.kind == .ram, u.broke, body.userData?["cracked"] == nil {
        body.userData = ["cracked": true]
        pace(&actor, walk(u.kind.art, broken: true), u.kind)
        changed = true
      }
      if actor.frames.count > 1 {
        let cycle = (gait / actor.period + actor.phase).truncatingRemainder(dividingBy: 1)
        let frame = min(actor.frames.count - 1, Int(cycle * Double(actor.frames.count)))
        if frame != actor.frame {
          actor.frame = frame
          body.texture = actor.frames[frame]
          changed = true
        }
      }
      if changed {
        actors[u.id] = actor
        if let glint = actor.glint, !glint.isHidden { glint.texture = body.texture }
      }
      actor.life.xScale = max(0, u.hp / u.maxHP)
    }
    if actors.count > liveIDs.count {
      // Collect first: removing while iterating would copy the dictionary.
      let gone = actors.keys.filter { !liveIDs.contains($0) }
      for i in gone {
        guard let actor = actors.removeValue(forKey: i) else { continue }
        actor.root.removeFromParent()
        if fallen.remove(i) != nil && !reduced { pop(actor) }
      }
    }
    fallen.removeAll(keepingCapacity: true)
    if b.ascendant != veiled { eclipse(b.ascendant) }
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
    guard game?.reducedMotion == false, flourish < Self.flourishBudget else { return }
    flourish += count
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

  /// The Elder rite: light climbs the tower, the seal opens under it and the crown is named.
  func ordained(_ index: Int) {
    guard let game, towers.indices.contains(index), game.run.battle.forts.indices.contains(index) else { return }
    let f = game.run.battle.forts[index]
    let point = f.at.sk
    popup("\(f.kind.name) • Elder", point, .fxPaper)
    flash(point, .fxPaper, 150, 0.7, texture: "rune")
    guard !game.reducedMotion else { return }
    flash(point, .white, 100, 0.35, delay: 0.12)
    let column = SKSpriteNode(texture: glow("pillar", .fxPaper))
    column.size = CGSize(width: 150, height: 620)
    column.anchorPoint = CGPoint(x: 0.5, y: 0)
    column.position = point
    column.blendMode = .add
    column.zPosition = 9
    column.yScale = 0.1
    addChild(column)
    column.run(.sequence([.scaleY(to: 1, duration: 0.16), .wait(forDuration: 0.25), .fadeOut(withDuration: 0.6), .removeFromParent()]))
    embers(CGPoint(x: point.x, y: point.y + 150), .fxPaper, count: 9, spread: 120, texture: "shard")
    towers[index].run(.sequence([.scale(to: 1.13, duration: 0.12), .scale(to: 1, duration: 0.22)]), withKey: "upgrade")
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
  /// Jagged lightning built from glowing beam segments: one texture, batched, no shape nodes.
  private func lightning(_ points: [CGPoint], _ color: UIColor, thick: CGFloat, jitter: CGFloat = 16) {
    var path = [points[0]]
    for (a, b) in zip(points, points.dropFirst()) {
      let len = max(1, hypot(b.x - a.x, b.y - a.y))
      let nx = -(b.y - a.y) / len, ny = (b.x - a.x) / len
      for k in 1..<5 {
        let t = CGFloat(k) / 5
        let j = CGFloat.random(in: -jitter...jitter)
        path.append(CGPoint(x: a.x + (b.x - a.x) * t + nx * j, y: a.y + (b.y - a.y) * t + ny * j))
      }
      path.append(b)
    }
    let texture = glow("beam", color)
    for (a, b) in zip(path, path.dropFirst()) {
      let segment = SKSpriteNode(texture: texture)
      segment.size = CGSize(width: hypot(b.x - a.x, b.y - a.y) + thick * 3, height: thick * 4.5)
      segment.position = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
      segment.zRotation = atan2(b.y - a.y, b.x - a.x)
      segment.blendMode = .add
      segment.zPosition = 9
      addChild(segment)
      fade(segment, after: 0.2)
    }
  }

  private static let hitFlash = SKAction.sequence([.unhide(), .fadeAlpha(to: 0.48, duration: 0), .fadeOut(withDuration: 0.08), .hide()])
  private static let critFlash = SKAction.sequence([.unhide(), .fadeAlpha(to: 0.83, duration: 0), .fadeOut(withDuration: 0.14), .hide()])
  private func contact(_ hit: Damage, lite: Bool) {
    guard hit.delivery != .ongoing && hit.result != .miss else { return }
    if !lite, let actor = actors[hit.id], let glint = actor.glint {
      // One pulse per foe at a time; a new blow replaces the last instead of stacking fades.
      glint.texture = actor.body.texture
      glint.run(hit.result.critical ? Self.critFlash : Self.hitFlash, withKey: "glint")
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
    impacts.run(accent)
  }

  func effects(_ effects: [Effect]) {
    guard !effects.isEmpty else { return }
    let lite = game?.reducedMotion == true
    var landing: TimeInterval? = nil
    for effect in effects {
      switch effect {
      case .damage(let hit):
        // The battle reports a blow when its shot lands, so it shows at once.
        guard let game else { continue }
        contact(hit, lite: lite)
        guard game.run.profile.damageNumbers else { continue }
        numbers.receive(hit, tick: game.ticks, still: lite)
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
        // The battle counts a shot's flight in its own time, so at 2× and 3× the missile flies
        // that much faster and still arrives with its damage.
        let flight = t.flight(from, to) / Double(max(1, game?.speed ?? 1))
        if lite {
          if t == .kiln { landing = 0 }
          else { flash(z, colour, heavy ? 48 : 30, 0.22, texture: t == .sun ? "rune" : "ring") }
          continue
        }
        switch t {
        case .archer:
          let head: UIColor = heavy ? .fxSun : colour
          let deadshot = source.map { $0.has(0, 3) && $0.shots % 4 == 0 } ?? false
          let length = (heavy ? 58.0 : 42.0) + depth * (secondary ? 2 : 8)
          let arrow: SKSpriteNode
          if deadshot {
            arrow = SKSpriteNode(texture: glow("beam", head))
            arrow.size = CGSize(width: 105, height: 23)
            arrow.zPosition = 9
          } else {
            arrow = shot(secondary ? "volley" : "arrow", width: length * 1.2)
            trail(arrow, head, length: length * 0.9, thick: 8 + depth * 2)
          }
          arrow.position = a
          arrow.zRotation = atan2(z.y - a.y, z.x - a.x)
          addChild(arrow)
          arrow.run(.sequence([.move(to: z, duration: flight), .removeFromParent()]))
          spark(z, head, (heavy || deadshot ? 46 : 30) + depth * 3, delay: flight)
        case .kiln:
          // A lobbed fireball on an arc. The blast effect that follows waits for it to land.
          let diameter = 42 + depth * 5
          let ball = shot(secondary ? "shell" : "ember", width: diameter * (secondary ? 0.7 : 0.75))
          let heat = SKSpriteNode(texture: glow("mote", secondary ? .fxSun : colour))
          heat.size = CGSize(width: diameter * (secondary ? 0.6 : 1.6), height: diameter * (secondary ? 0.6 : 1.6))
          heat.position = secondary ? CGPoint(x: ball.size.width * 0.2, y: ball.size.height * 0.45) : .zero
          heat.blendMode = .add
          heat.zPosition = secondary ? 0.1 : -0.1
          ball.addChild(heat)
          ball.run(.rotate(byAngle: secondary ? .pi * 2 : .pi * 0.6, duration: flight))
          ball.position = a
          addChild(ball)
          let arc = CGMutablePath()
          arc.move(to: a)
          arc.addQuadCurve(to: z, control: CGPoint(x: (a.x + z.x) / 2, y: max(a.y, z.y) + (secondary ? 85 : 140)))
          ball.run(.sequence([.follow(arc, asOffset: false, orientToPath: false, duration: flight), .removeFromParent()]))
          landing = flight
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
          let shard = shot("barb", width: (26 + depth * 3) * 1.3)
          shard.position = a
          addChild(shard)
          let arc = CGMutablePath()
          arc.move(to: a)
          arc.addQuadCurve(to: z, control: CGPoint(x: (a.x + z.x) / 2, y: max(a.y, z.y) + 40))
          shard.run(.group([.rotate(byAngle: .pi * 3, duration: flight),
                            .sequence([.follow(arc, asOffset: false, orientToPath: false, duration: flight), .removeFromParent()])]))
          flash(z, .fxBlight, heavy ? 34 : 24, 0.3, texture: "mote", delay: flight)
          smoke(z, .fxBlight, heavy ? 58 : 42, delay: flight)
        case .ballista:
          // A long iron bolt that flies the tower's full reach. Lances and barrage bolts are heavier.
          let bolt = shot(heavy ? "lance" : "bolt", width: heavy ? 120 : 70 + depth * 6)
          trail(bolt, heavy ? .fxSun : colour, length: heavy ? 90 : 60, thick: heavy ? 18 : 10)
          bolt.position = a
          bolt.zRotation = atan2(z.y - a.y, z.x - a.x)
          addChild(bolt)
          bolt.run(.sequence([.move(to: z, duration: flight), .fadeOut(withDuration: 0.06), .removeFromParent()]))
          spark(z, heavy ? .fxSun : colour, heavy ? 60 : 40, delay: flight)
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
        if let landing, !lite {
          embers(at.sk, .fxEmber, count: 7, spread: CGFloat(radius) * 0.8, delay: landing)
          spark(at.sk, .fxSun, CGFloat(radius) * 0.9, delay: landing)
          smoke(at.sk, UIColor(fx: 0.3, 0.26, 0.24), CGFloat(radius) * 0.9, delay: landing + 0.04)
        }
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
          smoke(p.sk, UIColor(fx: 0.3, 0.26, 0.24), 150)
          shake(delay: 0)
          if !lite { hitstop = 0.14 }
          game?.impact()
        }
      case .loot(let at, let rarity):
        // A glint in the rarity's colour where the piece fell. Legendaries get a ring as well.
        let colour = UIColor(rarity.colour)
        var p = at.sk
        p.y += 30
        flash(p, colour, rarity >= .epic ? 70 : 48, 0.6, texture: "mote")
        if rarity == .legendary && !lite { flash(p, colour, 120, 0.8, delay: 0.1) }
        popup(rarity.name + " find", p, colour)
      case .breach(let p): flash(p.sk, .fxBlood, 110)
      case .cast:
        for n in actors.values { flash(n.root.position, .fxFrost, 70) }
      case .streak(let count, let at):
        let colour: UIColor = count >= 100 ? .fxBlood : count >= 50 ? .fxEmber : .fxSun
        popup("\(Carnage.name(count)) ×\(count)", CGPoint(x: Layout.width / 2, y: at.sk.y), colour)
        flash(at.sk, colour, count >= 50 ? 160 : 110, 0.5, texture: "rune")
        if count >= 50 { shake(delay: 0) }
      case .promote(let index, let stars):
        drawForts()
        guard let b = game?.run.battle, b.forts.indices.contains(index) else { continue }
        let f = b.forts[index], p = f.at.sk
        let colour: UIColor = stars == 3 ? .fxSun : UIColor(red: 0.95, green: 0.85, blue: 0.6, alpha: 1)
        popup("\(f.kind.name) • \(f.title) " + String(repeating: "★", count: stars), p, colour)
        flash(p, colour, stars == 3 ? 150 : 100, 0.6, texture: "rune")
        embers(CGPoint(x: p.x, y: p.y + 120), colour, count: 4 + stars * 3, spread: 90, texture: "shard")
        if stars == 3 { flash(p, .white, 90, 0.3) }
      case .wrath(let at, let phase):
        let p = at.sk
        let b = game?.run.battle
        let name = b.map { $0.wave == $0.mission.waves ? $0.mission.lord : $0.mission.land.boss } ?? "The boss"
        popup(phase == 1 ? "\(name) rages!" : "\(name) is desperate!", p, UIColor(red: 1, green: 0.4, blue: 0.35, alpha: 1))
        flash(p, .fxBlood, 220, 0.7)
        flash(p, .fxEmber, 140, 0.5, texture: "rune", delay: 0.1)
        embers(p, .fxBlood, count: 12, spread: 170, texture: "shard")
        shake(delay: 0)
        shake(delay: 0.18)
      case .stagger(let at):
        var p = at.sk
        p.y += 60
        popup("Broken!", p, .white)
        flash(p, .white, 150, 0.4)
        flash(p, .fxSun, 110, 0.5, texture: "rune", delay: 0.05)
        embers(p, .white, count: 12, spread: 140, texture: "shard")
        if !lite { hitstop = max(hitstop, 0.1) }
        shake(delay: 0)
      case .songFull:
        guard let b = game?.run.battle else { continue }
        for f in b.forts { flash(f.at.sk, .fxSun, 70, 0.6, texture: "rune") }
      case .ascend(let at, let radius):
        greatBell(at.sk, radius)
      case .finale:
        closingPeal()
      case .lastStand:
        guard let b = game?.run.battle else { continue }
        for road in b.layout.paths {
          let gate = road.at(road.length).sk
          flash(gate, .fxSun, 260, 0.9, texture: "rune")
          flash(gate, .fxBronze, 180, 0.7, delay: 0.15)
        }
        popup("Last Stand", CGPoint(x: Layout.width / 2, y: Layout.height * 0.55), .fxSun)
        shake(delay: 0)
      }
    }
  }

  /// Ascension: the Great Bell drops out of the sky onto the thickest pack and the land darkens.
  private func greatBell(_ p: CGPoint, _ radius: Double) {
    popup("Ascension", CGPoint(x: Layout.width / 2, y: Layout.height * 0.62), .fxSun)
    eclipse(true)
    guard game?.reducedMotion == false else {
      flash(p, .fxSun, radius * 1.4, 0.6)
      return
    }
    let bell = sprite("gear-bell", width: 230)
    bell.position = CGPoint(x: p.x, y: p.y + 900)
    bell.zPosition = 13
    let shadow = SKSpriteNode(texture: glow("shadow", UIColor(fx: 0.04, 0.04, 0.07)))
    shadow.size = CGSize(width: radius * 1.6, height: radius * 0.6)
    shadow.position = p
    shadow.zPosition = 3
    shadow.alpha = 0
    shadow.setScale(0.3)
    addChild(shadow)
    shadow.run(.sequence([.group([.fadeAlpha(to: 0.6, duration: 0.3), .scale(to: 1, duration: 0.3)]), .fadeOut(withDuration: 0.4), .removeFromParent()]))
    addChild(bell)
    let fall = SKAction.move(to: CGPoint(x: p.x, y: p.y + 40), duration: 0.3)
    fall.timingMode = .easeIn
    bell.run(.sequence([
      fall,
      .scaleX(to: 1.25, y: 0.8, duration: 0.06),
      .group([.scale(to: 1.4, duration: 0.5), .fadeOut(withDuration: 0.5)]),
      .removeFromParent(),
    ]))
    let impact = SKAction.run { [weak self] in
      guard let self else { return }
      for k in 0..<4 {
        self.flash(p, k % 2 == 0 ? .fxSun : .fxBronze, radius * (0.6 + Double(k) * 0.35), 0.6, delay: Double(k) * 0.08)
      }
      self.flash(p, .white, radius * 0.7, 0.25)
      self.embers(p, .fxSun, count: 18, spread: CGFloat(radius) * 1.3, texture: "shard")
      self.smoke(p, UIColor(fx: 0.3, 0.26, 0.24), CGFloat(radius) * 1.1)
      self.shake(delay: 0)
      self.shake(delay: 0.12)
      self.hitstop = max(self.hitstop, 0.16)
      self.game?.impact()
    }
    run(.sequence([.wait(forDuration: 0.3), impact]))
  }

  /// The Eclipse ends: rings of bronze roll out from the middle of the board.
  private func closingPeal() {
    let mid = CGPoint(x: Layout.width / 2, y: Layout.height / 2)
    for k in 0..<4 { flash(mid, .fxBronze, 300 + Double(k) * 220, 0.8, delay: Double(k) * 0.1) }
    eclipse(false)
    shake(delay: 0)
  }

  private func eclipse(_ on: Bool) {
    guard on != veiled else { return }
    veiled = on
    veil.removeAllActions()
    corona.removeAllActions()
    veil.run(.fadeAlpha(to: on ? 0.42 : 0, duration: on ? 0.35 : 0.8))
    corona.run(.fadeAlpha(to: on ? 0.22 : 0, duration: on ? 0.5 : 0.8))
    if on && game?.reducedMotion == false {
      corona.run(.repeatForever(.sequence([.scale(to: 1.06, duration: 0.7), .scale(to: 0.96, duration: 0.7)])), withKey: "breathe")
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
        let arrow = shot("volley", width: 46)
        let target = CGPoint(
          x: p.x + .random(in: -radius...radius) * 0.8, y: p.y + .random(in: -radius...radius) * 0.6)
        arrow.position = CGPoint(x: target.x - 60, y: target.y + 260)
        arrow.zRotation = atan2(-260, 60)
        arrow.zPosition = 11
        arrow.alpha = 0
        trail(arrow, .fxLeaf, length: 40, thick: 8)
        addChild(arrow)
        arrow.run(
          .sequence([
            .wait(forDuration: Double(k) * 0.025), .fadeIn(withDuration: 0),
            .move(to: target, duration: 0.18), .removeFromParent(),
          ]))
      }
      flash(p, .fxLeaf, radius, 0.35, delay: 0.3)
    case .meteor:
      let rock = shot("meteor", width: 76)
      let heat = SKSpriteNode(texture: glow("mote", .fxEmber))
      heat.size = CGSize(width: 150, height: 150)
      heat.blendMode = .add
      heat.zPosition = -0.1
      rock.addChild(heat)
      rock.position = CGPoint(x: p.x + 260, y: p.y + 520)
      rock.zPosition = 11
      addChild(rock)
      rock.run(.group([.rotate(byAngle: -.pi, duration: 0.4), .sequence([.move(to: p, duration: 0.4), .removeFromParent()])]))
      flash(p, .fxEmber, radius * 1.3, 0.45, delay: 0.4)
      spark(p, .fxSun, CGFloat(radius) * 1.2, delay: 0.4)
      smoke(p, UIColor(fx: 0.3, 0.26, 0.24), CGFloat(radius), delay: 0.45)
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
    let side: CGFloat = p.x < Layout.width / 2 ? 1 : -1
    let x = game?.run.profile.damageNumbers == true ? p.x + 212 * side : p.x
    let half = label.size.width * 0.55 + 7
    let center = min(Layout.width - half, max(half, x))
    for lift: CGFloat in [100, 160, 220, 40] {
      let y = min(Layout.height - 80, p.y + lift)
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
      let head = shot("lance", width: 96)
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

  #if DEBUG
    /// `-meter` prints frame pacing and update cost every ten seconds, for device profiling.
    private static let metering = ProcessInfo.processInfo.arguments.contains("-meter")
    private var meterFrames = [Double](), meterWork = [Double](), meterLast = 0.0, meterStart = 0.0
    private func meter(_ currentTime: TimeInterval, work: Double) {
      if meterLast > 0 { meterFrames.append((currentTime - meterLast) * 1000) }
      if meterLast > 0, currentTime - meterLast > 1.6 / Double(game?.fps ?? 60) || work > 0.012 {
        print(String(format: "SPIKE frame %.1f ms work %.1f ms", (currentTime - meterLast) * 1000, work * 1000))
      }
      meterLast = currentTime
      meterWork.append(work * 1000)
      if meterStart == 0 { meterStart = currentTime }
      guard currentTime - meterStart >= 10, meterFrames.count > 10 else { return }
      let f = meterFrames.sorted(), w = meterWork.sorted()
      func q(_ a: [Double], _ p: Double) -> Double { a[min(a.count - 1, Int(Double(a.count) * p))] }
      var nodes = 0
      enumerateChildNodes(withName: "//*") { _, _ in nodes += 1 }
      var info = task_vm_info_data_t()
      var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
      _ = withUnsafeMutablePointer(to: &info) {
        $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count) }
      }
      print(String(format: "METER footprint %.0f MB", Double(info.phys_footprint) / 1_048_576))
      print(String(format: "METER fps %.1f frame p50 %.2f p95 %.2f p99 %.2f max %.2f | update p50 %.2f p95 %.2f p99 %.2f ms | nodes %d units %d thermal %d",
        Double(f.count) / (currentTime - meterStart), q(f, 0.5), q(f, 0.95), q(f, 0.99), f.last!,
        q(w, 0.5), q(w, 0.95), q(w, 0.99), nodes, game?.run.battle.units.count ?? 0,
        ProcessInfo.processInfo.thermalState.rawValue))
      meterFrames.removeAll(keepingCapacity: true)
      meterWork.removeAll(keepingCapacity: true)
      meterStart = currentTime
    }
  #endif

  override func update(_ currentTime: TimeInterval) {
    #if DEBUG
      if Self.metering {
        let began = CACurrentMediaTime()
        advanceFrame(currentTime)
        meter(currentTime, work: CACurrentMediaTime() - began)
        return
      }
    #endif
    advanceFrame(currentTime)
  }

  private func advanceFrame(_ currentTime: TimeInterval) {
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
    flourish = 0
    if hitstop > 0 {
      // Hold the simulation for an impact frame. Effects keep moving at a crawl.
      hitstop -= frame
      speed = hitstop > 0 ? 0.25 : 1
      return
    }
    elapsed += frame * Double(game.speed)
    // After a hitch, catch up at most a few steps rather than spending the next frame too.
    elapsed = min(elapsed, Battle.step * Double(2 + game.speed))
    while elapsed >= Battle.step && game.active {
      elapsed -= Battle.step
      if elapsed < Battle.step {
        previousDistances.removeAll(keepingCapacity: true)
        for u in game.run.battle.units { previousDistances[u.id] = u.distance }
      }
      game.step()
    }
    gait += frame * Double(min(2, game.speed))
    sync(interpolation: elapsed / Battle.step)
  }
}
