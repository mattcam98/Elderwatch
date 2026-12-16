import CoreGraphics
import Foundation

/// Paints a low-poly terrain image from a map layout. Uses only CoreGraphics so the same code
/// renders in the app and in Tools/maps.sh. Output is deterministic for each land.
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
    func shade(_ k: Double) -> RGB { RGB(min(1, r * k), min(1, g * k), min(1, b * k)) }
    func mix(_ o: RGB, _ t: Double) -> RGB {
      RGB(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t)
    }
    func cg(_ a: Double = 1) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: a) }
  }

  private struct Palette {
    var ground: [RGB]
    var rise: RGB
    var road: [RGB]
    var edge: RGB
    var water: [RGB]
    var foliage: [RGB]
    var stone: RGB
    var bloom: [RGB]
    var portal: RGB
  }

  private static func palette(_ land: Land) -> Palette {
    switch land {
    case .vale:
      return Palette(
        ground: [RGB(0.40, 0.63, 0.27), RGB(0.47, 0.70, 0.30), RGB(0.33, 0.55, 0.25)],
        rise: RGB(0.55, 0.74, 0.34), road: [RGB(0.84, 0.68, 0.43), RGB(0.76, 0.60, 0.37)],
        edge: RGB(0.47, 0.35, 0.21), water: [RGB(0.21, 0.55, 0.78), RGB(0.30, 0.67, 0.86)],
        foliage: [RGB(0.16, 0.42, 0.22), RGB(0.22, 0.52, 0.25), RGB(0.30, 0.60, 0.27)],
        stone: RGB(0.62, 0.62, 0.60), bloom: [RGB(0.98, 0.86, 0.35), RGB(0.75, 0.55, 0.90)],
        portal: RGB(0.10, 0.16, 0.10))
    case .abbey:
      return Palette(
        ground: [RGB(0.50, 0.55, 0.28), RGB(0.58, 0.58, 0.30), RGB(0.43, 0.48, 0.25)],
        rise: RGB(0.66, 0.62, 0.36), road: [RGB(0.70, 0.62, 0.52), RGB(0.62, 0.55, 0.47)],
        edge: RGB(0.38, 0.32, 0.27), water: [RGB(0.30, 0.50, 0.60), RGB(0.36, 0.58, 0.68)],
        foliage: [RGB(0.80, 0.36, 0.16), RGB(0.90, 0.58, 0.20), RGB(0.64, 0.22, 0.14)],
        stone: RGB(0.66, 0.62, 0.56), bloom: [RGB(0.95, 0.70, 0.25), RGB(0.85, 0.30, 0.20)],
        portal: RGB(0.20, 0.10, 0.06))
    case .vault:
      return Palette(
        ground: [RGB(0.17, 0.33, 0.33), RGB(0.21, 0.39, 0.37), RGB(0.14, 0.27, 0.30)],
        rise: RGB(0.26, 0.45, 0.44), road: [RGB(0.62, 0.60, 0.68), RGB(0.54, 0.52, 0.62)],
        edge: RGB(0.22, 0.20, 0.32), water: [RGB(0.08, 0.50, 0.64), RGB(0.16, 0.66, 0.78)],
        foliage: [RGB(0.55, 0.30, 0.75), RGB(0.70, 0.42, 0.88), RGB(0.42, 0.22, 0.60)],
        stone: RGB(0.46, 0.46, 0.56), bloom: [RGB(0.35, 0.95, 0.95), RGB(0.80, 0.50, 1.0)],
        portal: RGB(0.30, 0.08, 0.40))
    }
  }

  private static let light = { () -> (Double, Double, Double) in
    let v = (-0.45, -0.55, 0.70)
    let n = (v.0 * v.0 + v.1 * v.1 + v.2 * v.2).squareRoot()
    return (v.0 / n, v.1 / n, v.2 / n)
  }()

  /// Brightness of a facet from three points with heights, lit from the upper left.
  private static func facet(_ a: (Double, Double, Double), _ b: (Double, Double, Double),
    _ c: (Double, Double, Double)) -> Double
  {
    let u = (b.0 - a.0, b.1 - a.1, b.2 - a.2)
    let v = (c.0 - a.0, c.1 - a.1, c.2 - a.2)
    var n = (u.1 * v.2 - u.2 * v.1, u.2 * v.0 - u.0 * v.2, u.0 * v.1 - u.1 * v.0)
    if n.2 < 0 { n = (-n.0, -n.1, -n.2) }
    let len = (n.0 * n.0 + n.1 * n.1 + n.2 * n.2).squareRoot()
    let d = (n.0 * light.0 + n.1 * light.1 + n.2 * light.2) / len
    return 0.72 + 0.4 * d
  }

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

  /// Draws the shared jittered triangle mesh with a colour function. Used for ground, water and
  /// road surfaces so every surface shares the same faceted look.
  private static func mesh(
    _ c: CGContext, _ seed: UInt64, cell: Double, relief: Double,
    color: (Double, Double, Int) -> RGB
  ) {
    var n = Noise(state: seed)
    let cols = Int(Layout.width / cell) + 3
    let rows = Int(Layout.height / cell) + 3
    var grid = [[(Double, Double, Double)]]()
    for j in 0..<rows {
      var row = [(Double, Double, Double)]()
      for i in 0..<cols {
        let x = (Double(i) - 1) * cell + n.range(-0.32, 0.32) * cell
        let y = (Double(j) - 1) * cell + n.range(-0.32, 0.32) * cell
        row.append((x, y, n.next() * relief))
      }
      grid.append(row)
    }
    for j in 0..<(rows - 1) {
      for i in 0..<(cols - 1) {
        let a = grid[j][i]
        let b = grid[j][i + 1]
        let d = grid[j + 1][i]
        let e = grid[j + 1][i + 1]
        for (k, tri) in [(a, b, e), (a, e, d)].enumerated() {
          let cx = (tri.0.0 + tri.1.0 + tri.2.0) / 3
          let cy = (tri.0.1 + tri.1.1 + tri.2.1) / 3
          let base = color(cx, cy, (i * 7 + j * 13 + k * 5) % 97)
          fill(
            c,
            [CGPoint(x: tri.0.0, y: tri.0.1), CGPoint(x: tri.1.0, y: tri.1.1),
              CGPoint(x: tri.2.0, y: tri.2.1)],
            base.shade(facet(tri.0, tri.1, tri.2)))
          // Hairline seams hide anti-aliasing gaps between facets.
          c.setStrokeColor(base.shade(facet(tri.0, tri.1, tri.2)).cg())
          c.setLineWidth(0.8)
          polygon(
            c,
            [CGPoint(x: tri.0.0, y: tri.0.1), CGPoint(x: tri.1.0, y: tri.1.1),
              CGPoint(x: tri.2.0, y: tri.2.1)])
          c.strokePath()
        }
      }
    }
  }

  private static func blend(_ list: [RGB], _ x: Double, _ y: Double, _ salt: Int) -> RGB {
    // Low-frequency variation so meadows read as patches rather than noise.
    let t = (sin(x * 0.006 + y * 0.004) + sin(x * 0.011 - y * 0.007 + 1.7)) * 0.25 + 0.5
    let pick = t < 0.33 ? 0 : t < 0.66 ? 1 : 2
    let base = list[pick % list.count]
    return base.mix(list[(pick + 1) % list.count], Double(salt % 10) / 40)
  }

  private static func roadPath(_ layout: Layout) -> CGPath {
    let p = CGMutablePath()
    for road in layout.paths {
      p.addLines(between: road.points.map { CGPoint(x: $0.x, y: $0.y) })
    }
    return p
  }

  static func paint(_ land: Land, scale: Double = 1) -> CGImage? {
    let w = Int(Layout.width * scale)
    let h = Int(Layout.height * scale)
    guard
      let c = CGContext(
        data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    c.translateBy(x: 0, y: CGFloat(h))
    c.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
    c.setLineJoin(.round)
    c.setLineCap(.round)
    let layout = land.layout
    let pal = palette(land)
    let seed = UInt64(land.index + 1) * 7919
    var n = Noise(state: seed &* 31)

    mesh(c, seed, cell: 58, relief: 26) { x, y, s in blend(pal.ground, x, y, s) }

    // High ground: a cliff band with a lighter faceted top.
    for rise in layout.rises {
      let ring = (0..<12).map { k -> CGPoint in
        let a = Double(k) / 12 * 2 * .pi
        let r = rise.r * n.range(0.92, 1.06)
        return CGPoint(x: rise.at.x + cos(a) * r, y: rise.at.y + sin(a) * r * 0.86)
      }
      fill(c, ring.map { CGPoint(x: $0.x + 3, y: $0.y + 16) }, RGB(0, 0, 0), 0.22)
      fill(c, ring.map { CGPoint(x: $0.x, y: $0.y + 12) }, pal.edge.mix(pal.rise, 0.35))
      for k in ring.indices {
        let a = ring[k]
        let b = ring[(k + 1) % ring.count]
        let top = (rise.at.x - 6, rise.at.y - 8, 30.0)
        let k1 = facet(top, (a.x, a.y, 0), (b.x, b.y, 0))
        fill(c, [CGPoint(x: top.0, y: top.1), a, b], pal.rise.shade(k1))
      }
    }

    // Water and chasms.
    for poly in layout.water {
      let pts = poly.map { CGPoint(x: $0.x, y: $0.y) }
      c.setStrokeColor(pal.edge.mix(pal.road[0], 0.5).cg())
      c.setLineWidth(22)
      polygon(c, pts)
      c.strokePath()
      c.saveGState()
      polygon(c, pts)
      c.clip()
      mesh(c, seed &+ 5, cell: 46, relief: 14) { x, y, s in blend(pal.water + [pal.water[0]], x, y, s) }
      c.setStrokeColor(RGB(1, 1, 1).cg(0.25))
      c.setLineWidth(3)
      for _ in 0..<22 {
        let x = n.range(0, Layout.width)
        let y = n.range(0, Layout.height)
        c.move(to: CGPoint(x: x, y: y))
        c.addQuadCurve(to: CGPoint(x: x + 46, y: y), control: CGPoint(x: x + 23, y: y - 8))
      }
      c.strokePath()
      c.restoreGState()
      c.setStrokeColor(RGB(0.9, 0.97, 1).cg(0.6))
      c.setLineWidth(4)
      polygon(c, pts)
      c.strokePath()
    }
    for poly in layout.chasms {
      let pts = poly.map { CGPoint(x: $0.x, y: $0.y) }
      c.setStrokeColor(RGB(0.95, 0.45, 0.10).cg(0.55))
      c.setLineWidth(18)
      polygon(c, pts)
      c.strokePath()
      fill(c, pts, RGB(0.13, 0.05, 0.04))
      c.saveGState()
      polygon(c, pts)
      c.clip()
      c.setStrokeColor(RGB(1, 0.55, 0.12).cg(0.9))
      c.setLineWidth(5)
      for _ in 0..<6 {
        var p = CGPoint(x: n.range(470, 640), y: n.range(980, 1320))
        if poly.first!.x > 800 { p = CGPoint(x: n.range(930, 1000), y: n.range(150, 250)) }
        c.move(to: p)
        for _ in 0..<3 {
          p = CGPoint(x: p.x + n.range(-30, 30), y: p.y + n.range(-34, 34))
          c.addLine(to: p)
        }
      }
      c.strokePath()
      c.restoreGState()
    }

    // Roads: shadow, kerb, faceted surface and a worn centre.
    let roads = roadPath(layout)
    let half = Layout.roadHalf
    c.saveGState()
    c.translateBy(x: 0, y: 5)
    c.addPath(roads)
    c.setStrokeColor(RGB(0, 0, 0).cg(0.25))
    c.setLineWidth(half * 2 + 18)
    c.strokePath()
    c.restoreGState()
    c.addPath(roads)
    c.setStrokeColor(pal.edge.cg())
    c.setLineWidth(half * 2 + 10)
    c.strokePath()
    let surface = roads.copy(
      strokingWithWidth: half * 2, lineCap: .round, lineJoin: .round, miterLimit: 1)
    c.saveGState()
    c.addPath(surface)
    c.clip()
    mesh(c, seed &+ 9, cell: 40, relief: 10) { x, y, s in blend(pal.road + [pal.road[0]], x, y, s) }
    c.addPath(roads)
    c.setStrokeColor(RGB(1, 1, 1).cg(0.10))
    c.setLineWidth(half * 0.7)
    c.strokePath()
    // Bridges where a road crosses water.
    for poly in layout.water {
      c.saveGState()
      polygon(c, poly.map { CGPoint(x: $0.x, y: $0.y) })
      c.clip()
      c.setFillColor(RGB(0.55, 0.36, 0.20).cg())
      c.fill(CGRect(x: 0, y: 0, width: Layout.width, height: Layout.height))
      c.setStrokeColor(RGB(0.32, 0.20, 0.10).cg())
      c.setLineWidth(3)
      for y in stride(from: 0.0, to: Layout.height, by: 15) {
        c.move(to: CGPoint(x: 0, y: y))
        c.addLine(to: CGPoint(x: Layout.width, y: y))
      }
      c.strokePath()
      c.restoreGState()
    }
    c.restoreGState()
    // Pebbles along the verges.
    for road in layout.paths {
      var d = n.range(0, 50)
      while d < road.length {
        let p = road.at(d)
        let side = n.next() < 0.5 ? -1.0 : 1.0
        let q = CGPoint(x: p.x + side * n.range(10, 34), y: p.y + n.range(-20, 20))
        let r = n.range(3, 6)
        fill(
          c,
          (0..<5).map { k in
            let a = Double(k) / 5 * 2 * .pi
            return CGPoint(x: q.x + cos(a) * r, y: q.y + sin(a) * r * 0.8)
          }, pal.edge.mix(pal.stone, 0.6))
        d += n.range(40, 90)
      }
    }

    // Grass tufts and flowers on open ground.
    for _ in 0..<320 {
      let p = Point(n.range(0, Layout.width), n.range(0, Layout.height))
      guard layout.ground(p) == .open || layout.ground(p) == .rise else { continue }
      let col = n.next() < 0.18 ? pal.bloom[Int(n.next() * 2) % 2] : pal.ground[0].shade(0.75)
      for k in 0..<3 {
        let dx = Double(k - 1) * 5
        fill(
          c,
          [CGPoint(x: p.x + dx - 3, y: p.y), CGPoint(x: p.x + dx * 1.6, y: p.y - n.range(9, 15)),
            CGPoint(x: p.x + dx + 3, y: p.y)], col)
      }
    }

    // Entry portals and gatehouses.
    for road in layout.paths {
      let e = road.at(30)
      let colors = [pal.portal.cg(0.85), pal.portal.cg(0)] as CFArray
      let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: colors,
        locations: [0, 1])!
      c.drawRadialGradient(
        g, startCenter: CGPoint(x: e.x, y: e.y), startRadius: 0,
        endCenter: CGPoint(x: e.x, y: e.y), endRadius: 130, options: [])
    }
    var drawnGates = [Point]()
    for road in layout.paths {
      let g = road.at(road.length - 110)
      guard !drawnGates.contains(where: { $0.distance(g) < 40 }) else { continue }
      drawnGates.append(g)
      gatehouse(c, g, pal)
    }

    // Obstacles, back to front.
    for o in layout.obstacles.sorted(by: { $0.at.y < $1.at.y }) {
      var local = Noise(state: UInt64(o.at.x * 131 + o.at.y * 7))
      switch o.kind {
      case .tree: tree(c, o, pal, &local, autumn: land == .abbey)
      case .rock: rock(c, o.at, o.r, pal.stone, &local)
      case .ruin: ruin(c, o, pal, &local)
      case .column: column(c, o, pal)
      case .crystal: crystal(c, o, pal, &local)
      case .mushroom: mushroom(c, o, pal, &local)
      }
    }

    // Vignette.
    let vg = CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
      colors: [RGB(0, 0, 0).cg(0), RGB(0, 0, 0).cg(0.38)] as CFArray, locations: [0.55, 1])!
    c.drawRadialGradient(
      vg, startCenter: CGPoint(x: Layout.width / 2, y: Layout.height / 2), startRadius: 0,
      endCenter: CGPoint(x: Layout.width / 2, y: Layout.height / 2), endRadius: 980,
      options: [])
    return c.makeImage()
  }

  // MARK: Props

  private static func shadow(_ c: CGContext, _ p: Point, _ r: Double) {
    c.setFillColor(RGB(0, 0, 0).cg(0.28))
    c.fillEllipse(in: CGRect(x: p.x - r * 0.9 + r * 0.25, y: p.y - r * 0.15, width: r * 1.9, height: r * 0.8))
  }

  private static func gem(_ c: CGContext, _ centre: CGPoint, _ r: Double, sides: Int, tilt: Double,
    squash: Double, _ color: RGB)
  {
    let ring = (0..<sides).map { k -> CGPoint in
      let a = Double(k) / Double(sides) * 2 * .pi + tilt
      return CGPoint(x: centre.x + cos(a) * r, y: centre.y + sin(a) * r * squash)
    }
    let top = (Double(centre.x) - r * 0.25, Double(centre.y) - r * 0.3, r * 0.9)
    for k in ring.indices {
      let a = ring[k]
      let b = ring[(k + 1) % ring.count]
      fill(c, [CGPoint(x: top.0, y: top.1), a, b], color.shade(facet(top, (a.x, a.y, 0), (b.x, b.y, 0))))
    }
  }

  private static func tree(_ c: CGContext, _ o: Obstacle, _ pal: Palette, _ n: inout Noise,
    autumn: Bool)
  {
    // Large obstacles become small copses of three trees.
    let count = o.r > 44 ? 3 : 1
    var spots = [(Point, Double)]()
    for k in 0..<count {
      let a = Double(k) / Double(count) * 2 * .pi + n.range(0, 1)
      let off = count == 1 ? 0 : o.r * 0.45
      spots.append((Point(o.at.x + cos(a) * off, o.at.y + sin(a) * off * 0.7), o.r * (count == 1 ? 1 : 0.62)))
    }
    for (p, r) in spots.sorted(by: { $0.0.y < $1.0.y }) {
      shadow(c, Point(p.x, p.y + r * 0.35), r)
      c.setFillColor(RGB(0.36, 0.24, 0.14).cg())
      c.fill(CGRect(x: p.x - r * 0.1, y: p.y - r * 0.2, width: r * 0.2, height: r * 0.55))
      let leaf = pal.foliage[Int(n.next() * 3) % 3]
      for (lift, size) in [(0.25, 1.0), (0.75, 0.78), (1.2, 0.52)] {
        gem(c, CGPoint(x: p.x, y: p.y - r * lift), r * size, sides: 6, tilt: n.range(0, 1),
          squash: 0.8, autumn ? leaf.mix(pal.foliage[1], 0.2) : leaf.shade(1 + (1 - size) * 0.2))
      }
    }
  }

  private static func rock(_ c: CGContext, _ p: Point, _ r: Double, _ stone: RGB, _ n: inout Noise) {
    shadow(c, Point(p.x, p.y + r * 0.3), r)
    gem(c, CGPoint(x: p.x, y: p.y), r, sides: 7, tilt: n.range(0, 1), squash: 0.78, stone)
  }

  private static func ruin(_ c: CGContext, _ o: Obstacle, _ pal: Palette, _ n: inout Noise) {
    shadow(c, Point(o.at.x, o.at.y + o.r * 0.4), o.r * 1.1)
    // A broken wall: front face, top face and a few fallen blocks.
    let w = o.r * 1.7
    let hgt = o.r * n.range(0.8, 1.2)
    let x0 = o.at.x - w / 2
    let y0 = o.at.y + o.r * 0.3
    var top = [CGPoint(x: x0, y: y0 - hgt)]
    let steps = 5
    for k in 1...steps {
      top.append(CGPoint(x: x0 + w * Double(k) / Double(steps), y: y0 - hgt * n.range(0.55, 1.05)))
    }
    fill(c, top + [CGPoint(x: x0 + w, y: y0), CGPoint(x: x0, y: y0)], pal.stone.shade(0.78))
    fill(c, top.map { CGPoint(x: $0.x, y: $0.y) } + top.reversed().map { CGPoint(x: $0.x + 10, y: $0.y - 12) },
      pal.stone.shade(1.1))
    c.setStrokeColor(pal.stone.shade(0.55).cg())
    c.setLineWidth(2)
    for row in stride(from: y0 - hgt * 0.3, to: y0, by: 16) {
      c.move(to: CGPoint(x: x0, y: row))
      c.addLine(to: CGPoint(x: x0 + w, y: row))
    }
    c.strokePath()
    for _ in 0..<3 {
      rock(c, Point(o.at.x + n.range(-o.r, o.r), y0 + n.range(4, 18)), n.range(7, 12), pal.stone, &n)
    }
  }

  private static func column(_ c: CGContext, _ o: Obstacle, _ pal: Palette) {
    shadow(c, Point(o.at.x, o.at.y + o.r * 0.6), o.r)
    let w = o.r * 1.1
    let rect = CGRect(x: o.at.x - w / 2, y: o.at.y - o.r * 2.2, width: w, height: o.r * 2.6)
    c.setFillColor(pal.stone.shade(0.8).cg())
    c.fill(rect)
    c.setFillColor(pal.stone.shade(1.12).cg())
    c.fill(CGRect(x: rect.minX, y: rect.minY, width: w * 0.45, height: rect.height))
    c.setFillColor(pal.stone.shade(1.25).cg())
    c.fillEllipse(in: CGRect(x: rect.minX - 3, y: rect.minY - 7, width: w + 6, height: 14))
  }

  private static func crystal(_ c: CGContext, _ o: Obstacle, _ pal: Palette, _ n: inout Noise) {
    let glow = CGGradient(
      colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
      colors: [pal.bloom[0].cg(0.45), pal.bloom[0].cg(0)] as CFArray, locations: [0, 1])!
    c.drawRadialGradient(
      glow, startCenter: CGPoint(x: o.at.x, y: o.at.y - o.r * 0.6), startRadius: 0,
      endCenter: CGPoint(x: o.at.x, y: o.at.y - o.r * 0.6), endRadius: o.r * 2, options: [])
    shadow(c, Point(o.at.x, o.at.y + o.r * 0.3), o.r)
    for k in 0..<4 {
      let x = o.at.x + Double(k - 2) * o.r * 0.38 + n.range(-4, 4)
      let tall = o.r * n.range(1.1, 2.0) * (k == 1 || k == 2 ? 1.2 : 0.8)
      let w = o.r * 0.34
      let base = o.at.y + o.r * 0.2
      let lean = n.range(-8, 8)
      let colour = pal.bloom[k % 2].mix(pal.foliage[k % 3], 0.25)
      fill(c, [CGPoint(x: x - w, y: base), CGPoint(x: x - w + lean, y: base - tall),
        CGPoint(x: x + lean, y: base - tall - w * 1.4), CGPoint(x: x, y: base)], colour.shade(1.2))
      fill(c, [CGPoint(x: x, y: base), CGPoint(x: x + lean, y: base - tall - w * 1.4),
        CGPoint(x: x + w + lean, y: base - tall), CGPoint(x: x + w, y: base)], colour.shade(0.7))
    }
  }

  private static func mushroom(_ c: CGContext, _ o: Obstacle, _ pal: Palette, _ n: inout Noise) {
    shadow(c, Point(o.at.x, o.at.y + o.r * 0.3), o.r)
    c.setFillColor(RGB(0.85, 0.82, 0.74).cg())
    c.fill(CGRect(x: o.at.x - o.r * 0.18, y: o.at.y - o.r * 0.9, width: o.r * 0.36, height: o.r))
    let cap = pal.foliage[Int(n.next() * 3) % 3]
    let rim = (0...8).map { k -> CGPoint in
      let a = Double.pi + Double(k) / 8 * .pi
      return CGPoint(x: o.at.x + cos(a) * o.r, y: o.at.y - o.r * 0.85 + sin(a) * o.r * 0.7)
    }
    let peak = (o.at.x - o.r * 0.2, o.at.y - o.r * 1.3, o.r)
    for k in 0..<(rim.count - 1) {
      let a = rim[k]
      let b = rim[k + 1]
      fill(c, [CGPoint(x: peak.0, y: peak.1), a, b], cap.shade(facet(peak, (a.x, a.y, 0), (b.x, b.y, 0))))
    }
    fill(c, rim + [CGPoint(x: o.at.x, y: o.at.y - o.r * 0.7)], cap.shade(0.6), 0.5)
    for _ in 0..<4 {
      let s = n.range(4, 8)
      c.setFillColor(pal.bloom[0].cg(0.9))
      c.fillEllipse(in: CGRect(x: o.at.x + n.range(-o.r * 0.6, o.r * 0.5), y: o.at.y - o.r * n.range(1.0, 1.4), width: s, height: s * 0.7))
    }
  }

  private static func gatehouse(_ c: CGContext, _ g: Point, _ pal: Palette) {
    let stone = pal.stone.mix(RGB(0.7, 0.68, 0.64), 0.4)
    shadow(c, Point(g.x, g.y + 40), 120)
    for side in [-1.0, 1.0] {
      let x = g.x + side * 78
      let body = CGRect(x: x - 30, y: g.y - 70, width: 60, height: 110)
      c.setFillColor(stone.shade(side < 0 ? 1.05 : 0.8).cg())
      c.fill(body)
      c.setFillColor(stone.shade(side < 0 ? 1.25 : 0.95).cg())
      c.fill(CGRect(x: body.minX, y: body.minY, width: 22, height: body.height))
      for k in 0..<3 {
        c.setFillColor(stone.shade(1.1).cg())
        c.fill(CGRect(x: body.minX + Double(k) * 22, y: body.minY - 12, width: 16, height: 14))
      }
      fill(c, [CGPoint(x: x - 36, y: body.minY - 10), CGPoint(x: x, y: body.minY - 70),
        CGPoint(x: x + 36, y: body.minY - 10)], RGB(0.22, 0.32, 0.62))
      fill(c, [CGPoint(x: x - 36, y: body.minY - 10), CGPoint(x: x, y: body.minY - 70),
        CGPoint(x: x, y: body.minY - 10)], RGB(0.32, 0.44, 0.78))
    }
    // Arch and banner over the road.
    let arch = CGRect(x: g.x - 50, y: g.y - 60, width: 100, height: 34)
    c.setFillColor(stone.shade(0.95).cg())
    c.fill(arch)
    c.setFillColor(stone.shade(1.2).cg())
    c.fill(CGRect(x: arch.minX, y: arch.minY, width: arch.width, height: 8))
    fill(c, [CGPoint(x: g.x - 12, y: arch.maxY), CGPoint(x: g.x + 12, y: arch.maxY),
      CGPoint(x: g.x + 12, y: arch.maxY + 30), CGPoint(x: g.x, y: arch.maxY + 22),
      CGPoint(x: g.x - 12, y: arch.maxY + 30)], RGB(0.85, 0.65, 0.20))
  }
}
