import CoreGraphics
import Foundation

/// Paints a low-poly terrain image from a map layout. Uses only CoreGraphics so the same code
/// renders in the app and in Tools/maps.sh. Output is deterministic for each land.
///
/// One key light from the upper left shades every facet, prop and shadow. Facet heights follow
/// smooth noise, so the ground reads as rolling land rather than scattered triangles. Colours come
/// from a short ramp per land and a final grade ties the scene together.
enum Painter {
  private struct Noise {
    var state: UInt64
    mutating func next() -> Double {
      state &+= 0x9E37_79B9_7F4A_7C15
      var z = state
      z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
      z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
      return Double((z ^ (z >> 31)) >> 11) / Double(1 << 53)
    }
    mutating func range(_ a: Double, _ b: Double) -> Double { a + (b - a) * next() }
  }

  struct RGB {
    var r, g, b: Double
    init(_ r: Double, _ g: Double, _ b: Double) {
      self.r = r
      self.g = g
      self.b = b
    }
    init(hex: Int) {
      self.init(Double(hex >> 16) / 255, Double(hex >> 8 & 255) / 255, Double(hex & 255) / 255)
    }
    func shade(_ k: Double) -> RGB { RGB(min(1, r * k), min(1, g * k), min(1, b * k)) }
    func mix(_ o: RGB, _ t: Double) -> RGB {
      RGB(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t)
    }
    func cg(_ a: Double = 1) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }
  }

  private struct Palette {
    /// Dry to lush, sampled continuously by a low-frequency field.
    var ground: [RGB]
    var rise: RGB
    var cliff: RGB
    var road: [RGB]
    var water: [RGB]
    var shallows: RGB
    var foliage: [RGB]
    var trunk: RGB
    var stone: RGB
    var roof: RGB
    var banner: RGB
    var bloom: [RGB]
    var portal: RGB
    var glow: RGB
    /// Soft-light grade: warm key from the upper left, cooler fill toward the gate.
    var key: RGB
    var fill: RGB
    var conifers: Double
  }

  private static func palette(_ land: Land) -> Palette {
    switch land {
    case .vale:
      // Late-summer meadow in afternoon light: sage and olive, slate water, oak and pine.
      return Palette(
        ground: [RGB(hex: 0x8A9A5B), RGB(hex: 0x6F8A4C), RGB(hex: 0x587A45)],
        rise: RGB(hex: 0x95A563), cliff: RGB(hex: 0x7C6E58),
        road: [RGB(hex: 0xCDB48A), RGB(hex: 0xBFA67D)],
        water: [RGB(hex: 0x2F6670), RGB(hex: 0x3A7580)], shallows: RGB(hex: 0x7FA79A),
        foliage: [RGB(hex: 0x4A6E3A), RGB(hex: 0x3E6136), RGB(hex: 0x587C41)],
        trunk: RGB(hex: 0x5E4632), stone: RGB(hex: 0xA39E92), roof: RGB(hex: 0x4F5868),
        banner: RGB(hex: 0x9C3A2E), bloom: [RGB(hex: 0xE9D9A0), RGB(hex: 0xC9A3B4)],
        portal: RGB(hex: 0x1A2216), glow: RGB(hex: 0xFFD27A),
        key: RGB(hex: 0xFFE3B0), fill: RGB(hex: 0x3B4A63), conifers: 0.45)
    case .abbey:
      // Autumn ruins: ochre grass, russet copses, grey flagstones and an ember-lit rift.
      return Palette(
        ground: [RGB(hex: 0xA08F55), RGB(hex: 0x887F4A), RGB(hex: 0x6E7042)],
        rise: RGB(hex: 0xA99A60), cliff: RGB(hex: 0x76665A),
        road: [RGB(hex: 0xC4BCAC), RGB(hex: 0xB3AB9B)],
        water: [RGB(hex: 0x3D6168), RGB(hex: 0x486E74)], shallows: RGB(hex: 0x8EA393),
        foliage: [RGB(hex: 0xB4582E), RGB(hex: 0xC98A3B), RGB(hex: 0x8E3F27)],
        trunk: RGB(hex: 0x4F3A2C), stone: RGB(hex: 0xABA392), roof: RGB(hex: 0x8A4A35),
        banner: RGB(hex: 0x2F4F5E), bloom: [RGB(hex: 0xE6C47A), RGB(hex: 0xC2694A)],
        portal: RGB(hex: 0x2A160D), glow: RGB(hex: 0xF08A3A),
        key: RGB(hex: 0xFFD8A0), fill: RGB(hex: 0x4A3B5A), conifers: 0.15)
    case .vault:
      // The Deep Choir: moss-dark cavern floor, pale slate roads, still lake and quiet crystals.
      return Palette(
        ground: [RGB(hex: 0x3E5752), RGB(hex: 0x324A48), RGB(hex: 0x293F41)],
        rise: RGB(hex: 0x4A625B), cliff: RGB(hex: 0x3A3F4A),
        road: [RGB(hex: 0x878693), RGB(hex: 0x7A7987)],
        water: [RGB(hex: 0x1E4B57), RGB(hex: 0x245866)], shallows: RGB(hex: 0x5F8E8E),
        foliage: [RGB(hex: 0x6A5A86), RGB(hex: 0x7B6A97), RGB(hex: 0x584B73)],
        trunk: RGB(hex: 0x3B3440), stone: RGB(hex: 0x7E8190), roof: RGB(hex: 0x3D4257),
        banner: RGB(hex: 0x7A4A8E), bloom: [RGB(hex: 0x9FD8CF), RGB(hex: 0xB9A6E0)],
        portal: RGB(hex: 0x241431), glow: RGB(hex: 0x8FE3D6),
        key: RGB(hex: 0xC9E4F0), fill: RGB(hex: 0x2A2145), conifers: 0.6)
    }
  }

  // MARK: Light

  private static let light = { () -> (Double, Double, Double) in
    let v = (-0.45, -0.55, 0.70)
    let n = (v.0 * v.0 + v.1 * v.1 + v.2 * v.2).squareRoot()
    return (v.0 / n, v.1 / n, v.2 / n)
  }()

  /// Brightness of a facet relative to flat ground, lit from the upper left. `k` sets contrast.
  private static func facet(_ a: (Double, Double, Double), _ b: (Double, Double, Double),
    _ c: (Double, Double, Double), _ k: Double = 0.9) -> Double
  {
    let u = (b.0 - a.0, b.1 - a.1, b.2 - a.2)
    let v = (c.0 - a.0, c.1 - a.1, c.2 - a.2)
    var n = (u.1 * v.2 - u.2 * v.1, u.2 * v.0 - u.0 * v.2, u.0 * v.1 - u.1 * v.0)
    if n.2 < 0 { n = (-n.0, -n.1, -n.2) }
    let len = max(1e-9, (n.0 * n.0 + n.1 * n.1 + n.2 * n.2).squareRoot())
    let d = (n.0 * light.0 + n.1 * light.1 + n.2 * light.2) / len
    return max(0.55, 1 + k * (d - light.2))
  }

  /// Brightness of an upright wall facing `(nx, ny)` in map space.
  private static func wall(_ nx: Double, _ ny: Double) -> Double {
    let len = max(1e-9, (nx * nx + ny * ny).squareRoot())
    return 0.74 + 0.34 * ((nx * light.0 + ny * light.1) / len)
  }

  // MARK: Smooth noise

  private static func lattice(_ i: Int, _ j: Int, _ seed: UInt64) -> Double {
    var n = Noise(state: seed &+ UInt64(truncatingIfNeeded: i &* 73_856_093 ^ j &* 19_349_663))
    return n.next()
  }
  private static func smooth(_ x: Double, _ y: Double, _ size: Double, _ seed: UInt64) -> Double {
    let fx = x / size, fy = y / size
    let i = Int(fx.rounded(.down)), j = Int(fy.rounded(.down))
    let tx = fx - fx.rounded(.down), ty = fy - fy.rounded(.down)
    let sx = tx * tx * (3 - 2 * tx), sy = ty * ty * (3 - 2 * ty)
    let a = lattice(i, j, seed), b = lattice(i + 1, j, seed)
    let c = lattice(i, j + 1, seed), d = lattice(i + 1, j + 1, seed)
    let top = a + (b - a) * sx, bottom = c + (d - c) * sx
    return top + (bottom - top) * sy
  }
  /// Rolling land in 0...1: broad swells with a little finer detail.
  private static func swell(_ x: Double, _ y: Double, _ seed: UInt64) -> Double {
    0.62 * smooth(x, y, 460, seed) + 0.28 * smooth(x, y, 190, seed &+ 1) + 0.1 * smooth(x, y, 80, seed &+ 2)
  }

  private static func ramp(_ list: [RGB], _ t: Double) -> RGB {
    let s = min(0.999, max(0, t)) * Double(list.count - 1)
    let i = Int(s)
    return list[i].mix(list[min(list.count - 1, i + 1)], s - Double(i))
  }

  // MARK: Drawing helpers

  private static func polygon(_ c: CGContext, _ pts: [CGPoint]) {
    guard let first = pts.first else { return }
    c.move(to: first)
    for p in pts.dropFirst() { c.addLine(to: p) }
    c.closePath()
  }
  private static func fill(_ c: CGContext, _ pts: [CGPoint], _ color: RGB, _ alpha: Double = 1) {
    c.setFillColor(color.cg(alpha))
    polygon(c, pts)
    c.fillPath()
  }
  private static func stroke(_ c: CGContext, _ pts: [CGPoint], _ color: RGB, _ alpha: Double, _ width: Double) {
    c.setStrokeColor(color.cg(alpha))
    c.setLineWidth(width)
    polygon(c, pts)
    c.strokePath()
  }

  /// A soft elliptical contact shadow, darkest at the centre.
  private static func blob(_ c: CGContext, _ x: Double, _ y: Double, _ rx: Double, _ ry: Double,
    _ alpha: Double = 0.34, _ tint: RGB = RGB(0.05, 0.05, 0.08))
  {
    let g = CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
      colors: [tint.cg(alpha), tint.cg(alpha * 0.55), tint.cg(0)] as CFArray, locations: [0, 0.55, 1])!
    c.saveGState()
    c.translateBy(x: x, y: y)
    c.scaleBy(x: 1, y: ry / rx)
    c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: rx, options: [])
    c.restoreGState()
  }

  /// Blurred drop shadow for the next draws. Offsets are in map units, down and to the right.
  private static func castShadow(_ c: CGContext, _ dx: Double, _ dy: Double, _ blur: Double, _ alpha: Double) {
    let s = Double(c.ctm.a)
    c.setShadow(
      offset: CGSize(width: dx * s, height: -dy * s), blur: blur * s,
      color: CGColor(srgbRed: 0.04, green: 0.04, blue: 0.07, alpha: alpha))
  }

  /// Shared jittered triangle mesh. Heights follow the swell field so neighbouring facets agree.
  private static func mesh(
    _ c: CGContext, _ seed: UInt64, cell: Double, relief: Double, jitter: Double, contrast: Double,
    color: (Double, Double, Double) -> RGB
  ) {
    var n = Noise(state: seed)
    let cols = Int(Layout.width / cell) + 3
    let rows = Int(Layout.height / cell) + 3
    var grid = [[(Double, Double, Double)]]()
    for j in 0..<rows {
      var row = [(Double, Double, Double)]()
      for i in 0..<cols {
        let x = (Double(i) - 1) * cell + n.range(-0.3, 0.3) * cell
        let y = (Double(j) - 1) * cell + n.range(-0.3, 0.3) * cell
        row.append((x, y, swell(x, y, seed) * relief + n.next() * jitter))
      }
      grid.append(row)
    }
    for j in 0..<(rows - 1) {
      for i in 0..<(cols - 1) {
        let a = grid[j][i], b = grid[j][i + 1], d = grid[j + 1][i], e = grid[j + 1][i + 1]
        // Alternate the diagonal so the mesh doesn't read as a woven grid.
        let tris = (i + j) % 2 == 0 ? [(a, b, e), (a, e, d)] : [(a, b, d), (b, e, d)]
        for tri in tris {
          let cx = (tri.0.0 + tri.1.0 + tri.2.0) / 3
          let cy = (tri.0.1 + tri.1.1 + tri.2.1) / 3
          let shaded = color(cx, cy, n.next()).shade(facet(tri.0, tri.1, tri.2, contrast))
          let pts = [CGPoint(x: tri.0.0, y: tri.0.1), CGPoint(x: tri.1.0, y: tri.1.1), CGPoint(x: tri.2.0, y: tri.2.1)]
          fill(c, pts, shaded)
          // Hairline seams in the facet's own colour hide anti-aliasing gaps.
          stroke(c, pts, shaded, 1, 0.8)
        }
      }
    }
  }

  private static func roadPath(_ layout: Layout) -> CGPath {
    let p = CGMutablePath()
    for road in layout.paths {
      p.addLines(between: road.points.map { CGPoint(x: $0.x, y: $0.y) })
    }
    return p
  }

  // MARK: Paint

  static func paint(_ land: Land, scale: Double = 1) -> CGImage? {
    let w = Int(Layout.width * scale)
    let h = Int(Layout.height * scale)
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    guard
      let c = CGContext(
        data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    c.translateBy(x: 0, y: CGFloat(h))
    c.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
    c.setLineJoin(.round)
    c.setLineCap(.round)
    let layout = land.layout
    let pal = palette(land)
    let seed = UInt64(land.index + 1) * 7919
    var n = Noise(state: seed &* 31)
    let groundAt = { (x: Double, y: Double) -> RGB in
      ramp(pal.ground, smooth(x, y, 330, seed &+ 40) * 0.8 + smooth(x, y, 120, seed &+ 41) * 0.2)
    }

    mesh(c, seed, cell: 54, relief: 95, jitter: 8, contrast: 0.75) { x, y, s in
      groundAt(x, y).shade(0.975 + s * 0.05)
    }

    // Soft occlusion along every lane so roads sit into the land.
    let roads = roadPath(layout)
    let half = Layout.roadHalf
    c.saveGState()
    c.addPath(roads)
    c.setStrokeColor(RGB(0.06, 0.05, 0.04).cg(0.16))
    c.setLineWidth(half * 2 + 46)
    c.strokePath()
    c.restoreGState()

    rises(c, layout, pal, &n)
    waters(c, layout, pal, seed, &n)
    chasms(c, layout, pal, &n)

    // Roads: a packed-earth verge, faceted surface, worn centre and darker edges.
    let verge = pal.road[1].mix(pal.ground[2], 0.45).shade(0.82)
    c.saveGState()
    castShadow(c, 0, 3, 10, 0.35)
    c.addPath(roads)
    c.setStrokeColor(verge.cg())
    c.setLineWidth(half * 2 + 12)
    c.strokePath()
    c.restoreGState()
    let surface = roads.copy(strokingWithWidth: half * 2, lineCap: .round, lineJoin: .round, miterLimit: 1)
    let inner = roads.copy(strokingWithWidth: half * 2 - 14, lineCap: .round, lineJoin: .round, miterLimit: 1)
    let wood = RGB(hex: 0x7A5A3E)
    // Bridge rails sit just outside the deck over water.
    for poly in layout.water {
      c.saveGState()
      polygon(c, poly.map { CGPoint(x: $0.x, y: $0.y) })
      c.clip()
      castShadow(c, 3, 5, 5, 0.5)
      c.addPath(roads)
      c.setStrokeColor(wood.shade(0.66).cg())
      c.setLineWidth(half * 2 + 12)
      c.strokePath()
      c.restoreGState()
    }
    // The surface is meshed twice with the same seed: a darker edge band, then the worn middle.
    for (clip, tone) in [(surface, 0.86), (inner, 1.0)] {
      c.saveGState()
      c.addPath(clip)
      c.clip()
      mesh(c, seed &+ 9, cell: 38, relief: 30, jitter: 5, contrast: 0.6) { x, y, s in
        ramp(pal.road, smooth(x, y, 140, seed &+ 9)).shade((0.98 + s * 0.04) * tone)
      }
      c.restoreGState()
    }
    c.saveGState()
    c.addPath(surface)
    c.clip()
    c.addPath(roads)
    c.setStrokeColor(RGB(1, 0.97, 0.9).cg(0.08))
    c.setLineWidth(half * 0.8)
    c.strokePath()
    // Bridge decks where a road crosses water.
    for poly in layout.water {
      c.saveGState()
      polygon(c, poly.map { CGPoint(x: $0.x, y: $0.y) })
      c.clip()
      c.setFillColor(wood.cg())
      c.fill(CGRect(x: 0, y: 0, width: Layout.width, height: Layout.height))
      var y = 0.0, k = 0
      while y < Layout.height {
        c.setFillColor(wood.shade(k % 3 == 0 ? 1.1 : k % 3 == 1 ? 0.96 : 1.02).cg())
        c.fill(CGRect(x: 0, y: y, width: Layout.width, height: 14))
        c.setFillColor(wood.shade(0.62).cg())
        c.fill(CGRect(x: 0, y: y + 12, width: Layout.width, height: 2))
        y += 14
        k += 1
      }
      c.restoreGState()
    }
    c.restoreGState()

    // Stones along the verges, sparse and set into the ground.
    for road in layout.paths {
      var d = n.range(0, 80)
      while d < road.length {
        let p = road.at(d)
        let side = n.next() < 0.5 ? -1.0 : 1.0
        let q = Point(p.x + side * n.range(half + 6, half + 26), p.y + n.range(-16, 16))
        if layout.ground(q) == .open {
          let r = n.range(2.5, 5)
          blob(c, q.x + 1.5, q.y + 1.5, r * 1.4, r * 0.8, 0.25)
          gem(c, CGPoint(x: q.x, y: q.y), r, sides: 5, tilt: n.range(0, 1), squash: 0.75,
            pal.stone.mix(verge, 0.35), contrast: 0.5)
        }
        d += n.range(70, 140)
      }
    }

    // Short grass and the odd flower: close in value to the ground so they read as texture.
    for _ in 0..<240 {
      let p = Point(n.range(0, Layout.width), n.range(0, Layout.height))
      guard layout.ground(p) == .open || layout.ground(p) == .rise else { continue }
      if layout.paths.contains(where: { $0.gap(p) < half + 14 }) { continue }
      let flower = n.next() < 0.1
      let base = groundAt(p.x, p.y)
      let col = flower ? pal.bloom[Int(n.next() * 2) % 2] : base.shade(0.78).mix(pal.foliage[1], 0.25)
      let tall = n.range(6, 11)
      for k in 0..<3 {
        let dx = Double(k - 1) * 3.6
        fill(
          c,
          [CGPoint(x: p.x + dx - 1.8, y: p.y), CGPoint(x: p.x + dx * 1.7, y: p.y - tall * (k == 1 ? 1 : 0.75)),
            CGPoint(x: p.x + dx + 1.8, y: p.y)], col, flower ? 0.9 : 0.85)
      }
    }

    // Entry fog where lanes come in from the edge.
    for road in layout.paths {
      let e = road.at(30)
      let g = CGGradient(colorsSpace: space, colors: [pal.portal.cg(0.8), pal.portal.cg(0)] as CFArray,
        locations: [0, 1])!
      c.drawRadialGradient(g, startCenter: CGPoint(x: e.x, y: e.y), startRadius: 0,
        endCenter: CGPoint(x: e.x, y: e.y), endRadius: 150, options: [])
    }

    // Obstacles and gatehouses, back to front.
    var drawnGates = [Point]()
    var props: [(Double, () -> Void)] = []
    for road in layout.paths {
      let g = road.at(road.length - 110)
      guard !drawnGates.contains(where: { $0.distance(g) < 40 }) else { continue }
      drawnGates.append(g)
      props.append((g.y + 40, { gatehouse(c, g, pal) }))
    }
    for o in layout.obstacles {
      props.append((o.at.y, {
        var local = Noise(state: UInt64(o.at.x * 131 + o.at.y * 7))
        switch o.kind {
        case .tree: tree(c, o, pal, &local)
        case .rock: rock(c, o.at, o.r, pal.stone, &local)
        case .ruin: ruin(c, o, pal, &local)
        case .column: column(c, o, pal)
        case .crystal: crystal(c, o, pal, &local)
        case .mushroom: mushroom(c, o, pal, &local)
        }
      }))
    }
    for (_, draw) in props.sorted(by: { $0.0 < $1.0 }) { draw() }

    // Grade: warm key light from the upper left, cool fill toward the lower right.
    c.saveGState()
    c.setBlendMode(.softLight)
    let grade = CGGradient(
      colorsSpace: space, colors: [pal.key.cg(0.6), RGB(0.5, 0.5, 0.5).cg(0), pal.fill.cg(0.65)] as CFArray,
      locations: [0, 0.48, 1])!
    c.drawLinearGradient(grade, start: CGPoint(x: 0, y: 0), end: CGPoint(x: Layout.width, y: Layout.height),
      options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    c.restoreGState()

    // A gentle vignette keeps the eye on the lanes.
    let vg = CGGradient(
      colorsSpace: space,
      colors: [pal.portal.cg(0), pal.portal.cg(0.32)] as CFArray, locations: [0.6, 1])!
    c.drawRadialGradient(
      vg, startCenter: CGPoint(x: Layout.width / 2, y: Layout.height / 2), startRadius: 0,
      endCenter: CGPoint(x: Layout.width / 2, y: Layout.height / 2), endRadius: 1000,
      options: [.drawsAfterEndLocation])
    return c.makeImage()
  }

  // MARK: Land features

  /// High ground: a plateau with lit and shaded cliff faces and a gently faceted top.
  private static func rises(_ c: CGContext, _ layout: Layout, _ pal: Palette, _ n: inout Noise) {
    let lift = 14.0
    for rise in layout.rises {
      let sides = 16
      let wobble = n.range(0, 6)
      let ring = (0..<sides).map { k -> CGPoint in
        let a = Double(k) / Double(sides) * 2 * .pi
        let r = rise.r * (0.97 + 0.06 * sin(a * 3 + wobble)) * n.range(0.96, 1.03)
        return CGPoint(x: rise.at.x + cos(a) * r, y: rise.at.y + sin(a) * r * 0.86)
      }
      blob(c, rise.at.x + 10, rise.at.y + lift + 8, rise.r * 1.15, rise.r * 0.95, 0.3)
      // Cliff faces on the near side, drawn as quads from the rim down to the ground.
      for k in ring.indices {
        let a = ring[k], b = ring[(k + 1) % sides]
        let mid = CGPoint(x: (a.x + b.x) / 2 - rise.at.x, y: (a.y + b.y) / 2 - rise.at.y)
        guard mid.y > -rise.r * 0.2 else { continue }
        let tone = pal.cliff.shade(wall(mid.x, mid.y) * (k % 2 == 0 ? 1 : 0.93))
        let face = [a, b, CGPoint(x: b.x, y: b.y + lift), CGPoint(x: a.x, y: a.y + lift)]
        fill(c, face, tone)
        stroke(c, face, tone, 1, 0.8)
        // A darker foot where the cliff meets the ground.
        fill(c, [CGPoint(x: a.x, y: a.y + lift * 0.6), CGPoint(x: b.x, y: b.y + lift * 0.6),
          CGPoint(x: b.x, y: b.y + lift), CGPoint(x: a.x, y: a.y + lift)], tone.shade(0.8))
      }
      let top = (rise.at.x - rise.r * 0.1, rise.at.y - rise.r * 0.08, rise.r * 0.22)
      let crown = pal.rise.mix(pal.ground[1], 0.35)
      for k in ring.indices {
        let a = ring[k], b = ring[(k + 1) % sides]
        let tone = crown.shade(facet(top, (a.x, a.y, 0), (b.x, b.y, 0), 0.8) * (k % 2 == 0 ? 1.0 : 0.97))
        fill(c, [CGPoint(x: top.0, y: top.1), a, b], tone)
        stroke(c, [CGPoint(x: top.0, y: top.1), a, b], tone, 1, 0.8)
      }
      // A lit lip along the far rim.
      c.setStrokeColor(RGB(1, 0.97, 0.88).cg(0.16))
      c.setLineWidth(3)
      c.move(to: ring[sides / 2])
      for k in (sides / 2 + 1)...sides { c.addLine(to: ring[k % sides]) }
      c.strokePath()
    }
  }

  private static func waters(_ c: CGContext, _ layout: Layout, _ pal: Palette, _ seed: UInt64, _ n: inout Noise) {
    for poly in layout.water {
      let pts = poly.map { CGPoint(x: $0.x, y: $0.y) }
      // A damp bank, then the water itself.
      stroke(c, pts, pal.ground[2].shade(0.78).mix(pal.road[1], 0.25), 1, 24)
      stroke(c, pts, pal.ground[2].shade(0.6), 0.45, 12)
      c.saveGState()
      polygon(c, pts)
      c.clip()
      mesh(c, seed &+ 5, cell: 52, relief: 40, jitter: 6, contrast: 0.5) { x, y, s in
        ramp(pal.water, smooth(x, y, 160, seed &+ 5)).shade(0.98 + s * 0.04)
      }
      // Shallows lighten toward the bank, leaving depth in the middle.
      for width in stride(from: 84.0, through: 6, by: -6) { stroke(c, pts, pal.shallows, 0.055, width) }
      // Sparse ripples catching the key light.
      c.setStrokeColor(RGB(0.92, 0.97, 1).cg(0.2))
      c.setLineWidth(2)
      let box = c.boundingBoxOfClipPath
      for _ in 0..<12 {
        let x = n.range(Double(box.minX), Double(box.maxX))
        let y = n.range(Double(box.minY), Double(box.maxY))
        let len = n.range(18, 36)
        c.move(to: CGPoint(x: x, y: y))
        c.addQuadCurve(to: CGPoint(x: x + len, y: y), control: CGPoint(x: x + len / 2, y: y - 5))
      }
      c.strokePath()
      c.restoreGState()
      stroke(c, pts, RGB(0.92, 0.96, 0.94), 0.3, 2)
    }
  }

  private static func chasms(_ c: CGContext, _ layout: Layout, _ pal: Palette, _ n: inout Noise) {
    for poly in layout.chasms {
      let pts = poly.map { CGPoint(x: $0.x, y: $0.y) }
      let cx = poly.map(\.x).reduce(0, +) / Double(poly.count)
      let cy = poly.map(\.y).reduce(0, +) / Double(poly.count)
      let reach = poly.map { Point(cx, cy).distance($0) }.max() ?? 100
      stroke(c, pts, pal.cliff.shade(0.7), 1, 16)
      fill(c, pts, RGB(hex: 0x1A0E0B))
      c.saveGState()
      polygon(c, pts)
      c.clip()
      // Heat rising from below: brightest in the depths, cracks of light in the floor.
      let heat = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
        colors: [pal.glow.cg(0.55), pal.glow.shade(0.6).cg(0.22), pal.glow.cg(0)] as CFArray,
        locations: [0, 0.5, 1])!
      c.drawRadialGradient(heat, startCenter: CGPoint(x: cx, y: cy + 10), startRadius: 0,
        endCenter: CGPoint(x: cx, y: cy + 10), endRadius: reach * 0.95, options: [])
      c.setStrokeColor(pal.glow.mix(RGB(1, 0.95, 0.8), 0.3).cg(0.6))
      c.setLineWidth(2.5)
      let box = c.boundingBoxOfClipPath
      for _ in 0..<6 {
        var p = CGPoint(x: n.range(Double(box.minX), Double(box.maxX)), y: n.range(Double(box.minY), Double(box.maxY)))
        c.move(to: p)
        for _ in 0..<3 {
          p = CGPoint(x: p.x + n.range(-24, 24), y: p.y + n.range(-28, 28))
          c.addLine(to: p)
        }
      }
      c.strokePath()
      // The near lip casts shadow into the rift.
      stroke(c, pts, RGB(0.05, 0.02, 0.02), 0.55, 22)
      c.restoreGState()
    }
  }

  // MARK: Props

  private static func gem(_ c: CGContext, _ centre: CGPoint, _ r: Double, sides: Int, tilt: Double,
    squash: Double, _ color: RGB, contrast: Double = 0.55)
  {
    let ring = (0..<sides).map { k -> CGPoint in
      let a = Double(k) / Double(sides) * 2 * .pi + tilt
      return CGPoint(x: centre.x + cos(a) * r, y: centre.y + sin(a) * r * squash)
    }
    let top = (Double(centre.x) - r * 0.22, Double(centre.y) - r * 0.28, r * 0.8)
    for k in ring.indices {
      let a = ring[k], b = ring[(k + 1) % ring.count]
      let tone = color.shade(facet(top, (a.x, a.y, 0), (b.x, b.y, 0), contrast))
      fill(c, [CGPoint(x: top.0, y: top.1), a, b], tone)
      stroke(c, [CGPoint(x: top.0, y: top.1), a, b], tone, 1, 0.6)
    }
  }

  private static func tree(_ c: CGContext, _ o: Obstacle, _ pal: Palette, _ n: inout Noise) {
    // Large obstacles become small copses.
    let count = o.r > 44 ? 3 : 1
    var spots = [(Point, Double)]()
    for k in 0..<count {
      let a = Double(k) / Double(count) * 2 * .pi + n.range(0, 1)
      let off = count == 1 ? 0 : o.r * 0.45
      spots.append((Point(o.at.x + cos(a) * off, o.at.y + sin(a) * off * 0.7), o.r * (count == 1 ? 1 : 0.64)))
    }
    for (p, r) in spots { blob(c, p.x + r * 0.45, p.y + r * 0.2, r * 1.15, r * 0.5, 0.36) }
    for (p, r) in spots.sorted(by: { $0.0.y < $1.0.y }) {
      let leaf = pal.foliage[Int(n.next() * 3) % 3]
      if n.next() < pal.conifers {
        conifer(c, p, r * n.range(0.92, 1.08), leaf.mix(pal.foliage[1], 0.3).shade(0.9), pal.trunk)
      } else {
        c.setFillColor(pal.trunk.cg())
        c.fill(CGRect(x: p.x - r * 0.08, y: p.y - r * 0.35, width: r * 0.16, height: r * 0.45))
        c.setFillColor(pal.trunk.shade(0.7).cg())
        c.fill(CGRect(x: p.x, y: p.y - r * 0.35, width: r * 0.08, height: r * 0.45))
        for (lift, size, tone) in [(0.45, 0.95, 0.94), (0.9, 0.74, 1.0), (1.3, 0.5, 1.06)] {
          gem(c, CGPoint(x: p.x, y: p.y - r * lift), r * size, sides: 7, tilt: n.range(0, 1),
            squash: 0.82, leaf.shade(tone), contrast: 0.6)
        }
      }
    }
  }

  /// A three-tier pine: lit left halves, shaded right halves.
  private static func conifer(_ c: CGContext, _ p: Point, _ r: Double, _ leaf: RGB, _ trunk: RGB) {
    c.setFillColor(trunk.cg())
    c.fill(CGRect(x: p.x - r * 0.07, y: p.y - r * 0.3, width: r * 0.14, height: r * 0.38))
    let lit = leaf.shade(1.1), dark = leaf.shade(0.74)
    for (width, apex, base) in [(0.8, -1.15, -0.15), (0.64, -1.55, -0.6), (0.46, -1.95, -1.05)] {
      let left = CGPoint(x: p.x - r * width, y: p.y + r * base)
      let right = CGPoint(x: p.x + r * width, y: p.y + r * base)
      let tip = CGPoint(x: p.x, y: p.y + r * apex)
      let foot = CGPoint(x: p.x + r * 0.06, y: p.y + r * (base + 0.1))
      fill(c, [left, tip, foot], lit)
      stroke(c, [left, tip, foot], lit, 1, 0.6)
      fill(c, [foot, tip, right], dark)
      stroke(c, [foot, tip, right], dark, 1, 0.6)
    }
  }

  private static func rock(_ c: CGContext, _ p: Point, _ r: Double, _ stone: RGB, _ n: inout Noise) {
    blob(c, p.x + r * 0.35, p.y + r * 0.3, r * 1.2, r * 0.6, 0.38)
    gem(c, CGPoint(x: p.x, y: p.y), r, sides: 7, tilt: n.range(0, 1), squash: 0.74, stone, contrast: 0.7)
  }

  private static func ruin(_ c: CGContext, _ o: Obstacle, _ pal: Palette, _ n: inout Noise) {
    blob(c, o.at.x + o.r * 0.35, o.at.y + o.r * 0.4, o.r * 1.3, o.r * 0.55, 0.38)
    // A broken wall: front face, top face, coursing and a few fallen blocks.
    let w = o.r * 1.7
    let hgt = o.r * n.range(0.8, 1.2)
    let x0 = o.at.x - w / 2
    let y0 = o.at.y + o.r * 0.3
    var top = [CGPoint(x: x0, y: y0 - hgt)]
    for k in 1...5 {
      top.append(CGPoint(x: x0 + w * Double(k) / 5, y: y0 - hgt * n.range(0.55, 1.05)))
    }
    fill(c, top + [CGPoint(x: x0 + w, y: y0), CGPoint(x: x0, y: y0)], pal.stone.shade(0.8))
    fill(c, top + top.reversed().map { CGPoint(x: $0.x + 9, y: $0.y - 10) }, pal.stone.shade(1.08))
    c.setStrokeColor(pal.stone.shade(0.62).cg(0.8))
    c.setLineWidth(1.5)
    for row in stride(from: y0 - hgt * 0.3, to: y0, by: 15) {
      c.move(to: CGPoint(x: x0, y: row))
      c.addLine(to: CGPoint(x: x0 + w, y: row))
    }
    c.strokePath()
    // Moss along the foot.
    fill(c, [CGPoint(x: x0, y: y0), CGPoint(x: x0 + w * 0.3, y: y0 - 6), CGPoint(x: x0 + w * 0.6, y: y0 - 3),
      CGPoint(x: x0 + w, y: y0 - 7), CGPoint(x: x0 + w, y: y0)], pal.foliage[1].mix(pal.ground[1], 0.5), 0.8)
    for _ in 0..<3 {
      rock(c, Point(o.at.x + n.range(-o.r, o.r), y0 + n.range(4, 18)), n.range(6, 10), pal.stone, &n)
    }
  }

  private static func column(_ c: CGContext, _ o: Obstacle, _ pal: Palette) {
    blob(c, o.at.x + o.r * 0.6, o.at.y + o.r * 0.4, o.r * 1.4, o.r * 0.5, 0.36)
    let w = o.r * 1.1
    let rect = CGRect(x: o.at.x - w / 2, y: o.at.y - o.r * 2.2, width: w, height: o.r * 2.6)
    c.setFillColor(pal.stone.shade(0.8).cg())
    c.fill(rect)
    c.setFillColor(pal.stone.shade(1.06).cg())
    c.fill(CGRect(x: rect.minX, y: rect.minY, width: w * 0.42, height: rect.height))
    c.setFillColor(pal.stone.shade(0.92).cg())
    c.fill(CGRect(x: rect.minX + w * 0.42, y: rect.minY, width: w * 0.2, height: rect.height))
    c.setFillColor(pal.stone.shade(1.14).cg())
    c.fillEllipse(in: CGRect(x: rect.minX - 3, y: rect.minY - 6, width: w + 6, height: 12))
  }

  private static func crystal(_ c: CGContext, _ o: Obstacle, _ pal: Palette, _ n: inout Noise) {
    let glow = CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
      colors: [pal.bloom[0].cg(0.22), pal.bloom[0].cg(0)] as CFArray, locations: [0, 1])!
    c.drawRadialGradient(
      glow, startCenter: CGPoint(x: o.at.x, y: o.at.y - o.r * 0.4), startRadius: 0,
      endCenter: CGPoint(x: o.at.x, y: o.at.y - o.r * 0.4), endRadius: o.r * 1.8, options: [])
    blob(c, o.at.x + o.r * 0.4, o.at.y + o.r * 0.3, o.r * 1.1, o.r * 0.45, 0.34)
    for k in [0, 3, 1, 2] {
      let x = o.at.x + Double(k - 2) * o.r * 0.38 + n.range(-4, 4) + o.r * 0.19
      let tall = o.r * n.range(1.1, 1.8) * (k == 1 || k == 2 ? 1.2 : 0.8)
      let w = o.r * 0.3
      let base = o.at.y + o.r * 0.2
      let lean = n.range(-7, 7)
      let colour = pal.bloom[k % 2].mix(pal.stone, 0.3)
      fill(c, [CGPoint(x: x - w, y: base), CGPoint(x: x - w + lean, y: base - tall),
        CGPoint(x: x + lean, y: base - tall - w * 1.4), CGPoint(x: x, y: base)], colour.shade(1.1))
      fill(c, [CGPoint(x: x, y: base), CGPoint(x: x + lean, y: base - tall - w * 1.4),
        CGPoint(x: x + w + lean, y: base - tall), CGPoint(x: x + w, y: base)], colour.shade(0.68))
      c.setStrokeColor(RGB(1, 1, 1).cg(0.35))
      c.setLineWidth(1.2)
      c.move(to: CGPoint(x: x, y: base))
      c.addLine(to: CGPoint(x: x + lean, y: base - tall - w * 1.4))
      c.strokePath()
    }
  }

  private static func mushroom(_ c: CGContext, _ o: Obstacle, _ pal: Palette, _ n: inout Noise) {
    blob(c, o.at.x + o.r * 0.4, o.at.y + o.r * 0.25, o.r * 1.1, o.r * 0.45, 0.34)
    let stem = RGB(hex: 0xC9C0AE)
    c.setFillColor(stem.cg())
    c.fill(CGRect(x: o.at.x - o.r * 0.16, y: o.at.y - o.r * 0.9, width: o.r * 0.32, height: o.r))
    c.setFillColor(stem.shade(0.74).cg())
    c.fill(CGRect(x: o.at.x + o.r * 0.02, y: o.at.y - o.r * 0.9, width: o.r * 0.14, height: o.r))
    let cap = pal.foliage[Int(n.next() * 3) % 3]
    let rim = (0...8).map { k -> CGPoint in
      let a = Double.pi + Double(k) / 8 * .pi
      return CGPoint(x: o.at.x + cos(a) * o.r, y: o.at.y - o.r * 0.85 + sin(a) * o.r * 0.7)
    }
    let peak = (o.at.x - o.r * 0.2, o.at.y - o.r * 1.3, o.r)
    for k in 0..<(rim.count - 1) {
      let a = rim[k], b = rim[k + 1]
      let tone = cap.shade(facet(peak, (a.x, a.y, 0), (b.x, b.y, 0), 0.55))
      fill(c, [CGPoint(x: peak.0, y: peak.1), a, b], tone)
      stroke(c, [CGPoint(x: peak.0, y: peak.1), a, b], tone, 1, 0.6)
    }
    fill(c, rim + [CGPoint(x: o.at.x, y: o.at.y - o.r * 0.7)], cap.shade(0.55), 0.6)
    for _ in 0..<3 {
      let s = n.range(3.5, 6)
      c.setFillColor(RGB(0.95, 0.92, 0.84).cg(0.75))
      c.fillEllipse(in: CGRect(x: o.at.x + n.range(-o.r * 0.6, o.r * 0.4), y: o.at.y - o.r * n.range(1.0, 1.35), width: s, height: s * 0.7))
    }
  }

  /// Two square towers with pyramid roofs, an arch over the road and a hanging banner.
  private static func gatehouse(_ c: CGContext, _ g: Point, _ pal: Palette) {
    let stone = pal.stone
    blob(c, g.x + 26, g.y + 44, 160, 48, 0.42)
    // The arch spans the road; its underside shades the lane.
    let arch = CGRect(x: g.x - 52, y: g.y - 62, width: 104, height: 34)
    c.setFillColor(RGB(0.04, 0.03, 0.03).cg(0.28))
    c.fill(CGRect(x: g.x - 48, y: arch.maxY, width: 96, height: 14))
    c.setFillColor(stone.shade(0.86).cg())
    c.fill(arch)
    c.setFillColor(stone.shade(1.1).cg())
    c.fill(CGRect(x: arch.minX, y: arch.minY - 6, width: arch.width, height: 8))
    c.setStrokeColor(stone.shade(0.66).cg(0.7))
    c.setLineWidth(1.2)
    for x in stride(from: arch.minX + 13, to: arch.maxX, by: 13) {
      c.move(to: CGPoint(x: x, y: arch.minY + 2))
      c.addLine(to: CGPoint(x: x, y: arch.maxY))
    }
    c.strokePath()
    for side in [-1.0, 1.0] {
      let x = g.x + side * 78
      let topY = g.y - 70, foot = g.y + 40
      let lit = stone.shade(1.06), dark = stone.shade(0.76)
      c.setFillColor(stone.shade(0.62).cg())
      c.fill(CGRect(x: x - 33, y: foot - 12, width: 66, height: 14))
      c.setFillColor(lit.cg())
      c.fill(CGRect(x: x - 30, y: topY, width: 26, height: foot - topY - 10))
      c.setFillColor(dark.cg())
      c.fill(CGRect(x: x - 4, y: topY, width: 34, height: foot - topY - 10))
      // Coursing and an arrow slit.
      c.setStrokeColor(stone.shade(0.55).cg(0.45))
      c.setLineWidth(1.2)
      for y in stride(from: topY + 18, to: foot - 10, by: 18) {
        c.move(to: CGPoint(x: x - 30, y: y))
        c.addLine(to: CGPoint(x: x + 30, y: y))
      }
      c.strokePath()
      c.setFillColor(RGB(0.08, 0.07, 0.08).cg())
      c.fill(CGRect(x: x - 3, y: topY + 32, width: 6, height: 18))
      // Battlements.
      for k in 0..<3 {
        let mx = x - 30 + Double(k) * 22
        c.setFillColor((mx < x - 4 ? lit : dark).shade(1.04).cg())
        c.fill(CGRect(x: mx, y: topY - 11, width: 15, height: 12))
      }
      // Pyramid roof: lit and shaded halves.
      let apex = CGPoint(x: x + 2, y: topY - 74)
      let eaveL = CGPoint(x: x - 37, y: topY - 8), eaveR = CGPoint(x: x + 37, y: topY - 8)
      let mid = CGPoint(x: x + 4, y: topY - 4)
      fill(c, [eaveL, apex, mid], pal.roof.shade(1.12))
      fill(c, [mid, apex, eaveR], pal.roof.shade(0.74))
      c.setStrokeColor(pal.roof.shade(1.35).cg(0.5))
      c.setLineWidth(1.5)
      c.move(to: apex)
      c.addLine(to: mid)
      c.strokePath()
    }
    // Banner under the arch, with a brass rod.
    let top = arch.maxY - 2
    let cloth = [CGPoint(x: g.x - 12, y: top), CGPoint(x: g.x + 12, y: top), CGPoint(x: g.x + 12, y: top + 34),
      CGPoint(x: g.x, y: top + 25), CGPoint(x: g.x - 12, y: top + 34)]
    fill(c, cloth, pal.banner)
    fill(c, [CGPoint(x: g.x, y: top), CGPoint(x: g.x + 12, y: top), CGPoint(x: g.x + 12, y: top + 34),
      CGPoint(x: g.x, y: top + 25)], pal.banner.shade(0.75))
    c.setFillColor(RGB(hex: 0xC9A15E).cg())
    c.fill(CGRect(x: g.x - 15, y: top - 2, width: 30, height: 3))
    c.fillEllipse(in: CGRect(x: g.x - 3.5, y: top + 9, width: 7, height: 7))
  }
}
