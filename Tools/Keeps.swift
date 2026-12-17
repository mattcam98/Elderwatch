// swift Tools/Keeps.swift — base art for the Thorn, Ballista and Belfry.
// Each keeps the watch's illustrated stone body from the Archer art, cut below its balcony, and
// gains a carved collar, its own banner and a top drawn in the same inked facets as the rank art.
import AppKit

let ink = 0x171323
let stone = 0x8e8a94, stoneLight = 0xbcb8c2, stoneDark = 0x5f5a68
let wood = 0x8a5630, woodLight = 0xc08048, woodDark = 0x55331e
let gold = 0xe6b453, brass = 0xa8692a, sun = 0xf8ecbc
let iron = 0x4a4152, steel = 0xc7d0d8, steelDark = 0x7d8794
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let width = 254, height = 314
let cut: CGFloat = 190
var c: CGContext!

func colour(_ n: Int, _ a: CGFloat = 1) -> CGColor {
  CGColor(
    colorSpace: space,
    components: [CGFloat(n >> 16) / 255, CGFloat(n >> 8 & 255) / 255, CGFloat(n & 255) / 255, a])!
}
func face(_ fill: Int, _ xy: [CGFloat], _ border: CGFloat = 0) {
  c.beginPath()
  c.move(to: CGPoint(x: xy[0], y: xy[1]))
  for k in stride(from: 2, to: xy.count, by: 2) { c.addLine(to: CGPoint(x: xy[k], y: xy[k + 1])) }
  c.closePath()
  c.setFillColor(colour(fill))
  c.setStrokeColor(colour(ink))
  c.setLineWidth(border)
  c.drawPath(using: border > 0 ? .fillStroke : .fill)
}
func place(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat = 1, _ a: CGFloat = 0, _ draw: () -> Void) {
  c.saveGState()
  c.translateBy(x: x, y: y)
  c.rotate(by: a)
  c.scaleBy(x: s, y: s)
  draw()
  c.restoreGState()
}
/// Mirrors a drawing about the tower's centre line.
func both(_ draw: () -> Void) {
  draw()
  c.saveGState()
  c.translateBy(x: 127, y: 0)
  c.scaleBy(x: -1, y: 1)
  c.translateBy(x: -127, y: 0)
  draw()
  c.restoreGState()
}
/// A closed shape approximating an ellipse, faceted like the rest of the art.
func oval(_ fill: Int, _ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ border: CGFloat = 0,
  sides: Int = 12)
{
  var p = [CGFloat]()
  for k in 0..<sides {
    let a = 2 * CGFloat.pi * CGFloat(k) / CGFloat(sides)
    p += [cx + rx * cos(a), cy + ry * sin(a)]
  }
  face(fill, p, border)
}

/// A carved stone band that hides the cut through the balcony.
func collar() {
  face(stone, [50, 176, 204, 176, 210, 198, 44, 198], 4)
  face(stoneLight, [52, 178, 202, 178, 204, 186, 50, 186])
  for x in stride(from: 70.0, through: 190, by: 24) {
    face(stoneDark, [x, 187, x + 3, 187, x + 3, 197, x, 197])
  }
}
/// The tower's banner, painted over the Archer's.
func banner(_ cloth: Int, _ shade: Int, _ emblem: () -> Void) {
  face(cloth, [136, 196, 188, 196, 188, 246, 162, 236, 136, 246], 4)
  face(shade, [174, 198, 186, 198, 186, 243, 174, 239])
  face(gold, [134, 192, 190, 192, 190, 200, 134, 200], 3)
  place(162, 218, 0.9) { emblem() }
}

// MARK: Thorn

func leafShape(_ fill: Int, _ vein: Int) {
  face(fill, [0, -22, 11, -8, 9, 10, 0, 20, -9, 10, -11, -8], 3)
  face(vein, [-1, -18, 1, -18, 1, 17, -1, 17])
}
func thornSpike(_ fill: Int) {
  face(fill, [-5, 0, 0, -16, 5, 0], 2)
}
func thorn() {
  // Earthen planter on the collar.
  face(woodDark, [56, 160, 198, 160, 204, 180, 50, 180], 4)
  face(0x3c2a1e, [60, 160, 194, 160, 190, 168, 64, 168])
  // Twisting briar walls.
  both {
    face(0x2f5a2a, [64, 168, 54, 120, 70, 84, 96, 62, 104, 72, 84, 96, 80, 130, 92, 168], 4)
    face(0x4f8a3a, [66, 160, 60, 122, 74, 90, 94, 70, 84, 98, 78, 132, 86, 160])
    for (x, y, a) in [(56.0, 126.0, -1.9), (66.0, 96.0, -1.4), (84.0, 72.0, -0.9), (60.0, 150.0, -2.2)] {
      place(x, y, 1, a) { thornSpike(0xd9e8a6) }
    }
  }
  // Leaves around the crown.
  for (x, y, a, s) in [
    (88.0, 128.0, -0.6, 1.0), (166.0, 128.0, 0.6, 1.0), (104.0, 150.0, -0.2, 0.9), (150.0, 150.0, 0.2, 0.9),
    (127.0, 158.0, 0.0, 0.8),
  ] {
    place(x, y, s, a) { leafShape(0x6fae45, 0x2f5a2a) }
  }
  // The thornbloom: a closed violet pod with a glowing heart.
  place(127, 92) {
    face(0x4a2a6e, [0, -58, 30, -26, 34, 12, 0, 40, -34, 12, -30, -26], 4)
    face(0x7a4aa8, [0, -54, 26, -24, 28, 10, 0, 34, -2, -10])
    face(0xc6a2ea, [0, -54, -2, -10, -26, -24])
    face(0xe9ffa0, [0, -16, 10, 0, 0, 18, -10, 0], 2)
    face(0xffffff, [0, -10, 4, 0, 0, 8, -4, 0])
    for a in [-0.9, 0.9] { place(0, 34, 1, a) { leafShape(0x4f8a3a, 0x2f5a2a) } }
  }
  banner(0x2f6b33, 0x1f4a24) {
    face(0x9bd85e, [0, -16, 10, -2, 8, 10, 0, 18, -8, 10, -10, -2], 2)
    face(0xdaf7a8, [0, -14, 0, 16, -7, 9, -8, -2])
  }
}

// MARK: Ballista

func ballista() {
  // Timber deck and a squat iron turntable.
  face(woodDark, [52, 158, 202, 158, 206, 180, 48, 180], 4)
  face(woodLight, [56, 160, 198, 160, 196, 168, 58, 168])
  for x in stride(from: 74.0, through: 182, by: 22) { face(woodDark, [x, 168, x + 2, 168, x + 2, 178, x, 178]) }
  face(iron, [96, 128, 158, 128, 164, 160, 90, 160], 4)
  face(0x6b6075, [98, 130, 156, 130, 158, 138, 96, 138])
  // The great bow, tilted up towards the road.
  place(127, 104, 1, -0.32) {
    // Stock.
    face(wood, [-62, -9, 58, -9, 62, 9, -58, 9], 4)
    face(woodLight, [-60, -7, 56, -7, 57, -1, -59, -1])
    // Bow arms.
    face(iron, [34, -12, 26, -56, 34, -78, 44, -54, 42, -12], 4)
    face(iron, [34, 12, 26, 56, 34, 78, 44, 54, 42, 12], 4)
    face(steelDark, [30, -20, 28, -54, 33, -70, 38, -54])
    face(steelDark, [30, 20, 28, 54, 33, 70, 38, 54])
    face(gold, [30, -76, 38, -86, 44, -76, 36, -70], 2)
    face(gold, [30, 76, 38, 86, 44, 76, 36, 70], 2)
    // Bowstring, drawn back.
    face(sun, [33, -76, 35, -76, -32, 1, -34, -1])
    face(sun, [33, 76, 35, 76, -32, -1, -34, 1])
    // The bolt with a steel head and red fletching.
    face(0xe8d8b0, [-40, -3, 74, -3, 74, 3, -40, 3], 2)
    face(steel, [74, -9, 98, 0, 74, 9], 3)
    face(0xffffff, [76, -6, 92, 0, 76, 0])
    face(0xd9572e, [-44, -10, -28, -3, -28, 3, -44, 10, -38, 0], 2)
  }
  // Riveted mantlet in front of the turntable.
  face(iron, [100, 134, 154, 134, 150, 166, 104, 166], 4)
  face(steelDark, [104, 138, 150, 138, 148, 146, 106, 146])
  for x in [112.0, 127, 142] { oval(gold, x, 156, 3, 3, 1.5, sides: 6) }
  banner(0x8e2f2a, 0x5e1d1b) {
    face(steel, [-12, 10, 8, -10, 4, -14, 14, -14, 14, -4, 10, -8, -10, 12], 2)
  }
}

// MARK: Belfry

func bellShape() {
  face(0xb8732c, [0, -34, 14, -30, 20, -14, 22, 10, 34, 24, -34, 24, -22, 10, -20, -14, -14, -30], 4)
  face(0xe9a64a, [-2, -32, 12, -28, 17, -14, 18, 12, 6, 20, -8, 20, -16, 10, -16, -14])
  face(0xffe2a0, [-10, -26, -4, -30, -6, 8, -12, 12])
  face(0x7a4318, [-34, 24, 34, 24, 30, 30, -30, 30], 2)
  oval(0x7a4318, 0, 34, 6, 6, 2, sides: 8)
}
func belfry() {
  // Open upper storey: two stone piers and an arch.
  both {
    face(stone, [62, 176, 62, 84, 88, 84, 88, 176], 4)
    face(stoneLight, [64, 172, 64, 88, 72, 88, 72, 172])
    face(stoneDark, [64, 128, 86, 128, 86, 131, 64, 131])
  }
  face(0x2a2235, [88, 172, 88, 100, 127, 84, 166, 100, 166, 172])
  face(stone, [58, 92, 127, 64, 196, 92, 196, 104, 166, 104, 127, 88, 88, 104, 58, 104], 4)
  face(stoneLight, [62, 92, 127, 68, 192, 92, 127, 76])
  // The bell on its beam.
  face(woodDark, [86, 100, 168, 100, 168, 108, 86, 108], 3)
  place(127, 136, 1.05) { bellShape() }
  // Slate roof with a gold finial.
  face(0x3d4660, [44, 96, 127, 14, 210, 96], 4)
  face(0x6d7a98, [50, 92, 127, 20, 127, 92])
  face(0x56617e, [127, 20, 204, 92, 127, 92])
  face(0x2b3247, [40, 92, 214, 92, 214, 100, 40, 100], 3)
  face(gold, [123, 22, 127, 2, 131, 22], 2)
  oval(gold, 127, 4, 5, 5, 2, sides: 8)
  banner(0x2f4f86, 0x1f355c) {
    place(0, 2, 0.42) { bellShape() }
  }
}

let body = NSImage(contentsOfFile: "Game/Art/archer.png")!.cgImage(
  forProposedRect: nil, context: nil, hints: nil)!
for (name, top) in [("thorn", thorn), ("ballista", ballista), ("belfry", belfry)] {
  c = CGContext(
    data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: space,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
  // Image space is y-up; draw the body clipped below the cut, then switch to top-down for facets.
  c.saveGState()
  c.clip(to: CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height) - cut))
  c.draw(body, in: CGRect(x: 0, y: 0, width: width, height: height))
  c.restoreGState()
  c.translateBy(x: 0, y: CGFloat(height))
  c.scaleBy(x: 1, y: -1)
  c.setLineJoin(.round)
  top()
  collar()
  let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
  try png.write(to: URL(fileURLWithPath: "Game/Art/\(name).png"))
}
