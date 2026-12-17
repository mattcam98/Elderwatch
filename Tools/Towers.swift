// swift Tools/Towers.swift [kinds…] — draw the watch's upgrades onto the original transparent tower art.
// Four columns by three rows per family. No runtime compositing, file IO or path drawing on a shot.
import AppKit

let ink = 0x171323
let brass = 0xa8692a
let gold = 0xe6b453
let sun = 0xf8ecbc
let sea = 0x2f7f8a
let cyan = 0x86cfd2
let snow = 0xeef6f2
let iron = 0x453951
let red = 0xd9572e
let plum = 0x67489e
let violet = 0xc6a2ea
let blue = 0x3b5a9e
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let cell = 192
let height = 224
let c = CGContext(
  data: nil, width: cell * 4, height: height * 3, bitsPerComponent: 8, bytesPerRow: 0,
  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
c.translateBy(x: 0, y: CGFloat(height * 3))
c.scaleBy(x: 1, y: -1)
c.setLineJoin(.round)
c.interpolationQuality = .high
func colour(_ n: Int) -> CGColor {
  CGColor(
    colorSpace: space,
    components: [CGFloat(n >> 16) / 255, CGFloat(n >> 8 & 255) / 255, CGFloat(n & 255) / 255, 1])!
}
func face(_ fill: Int, _ xy: [CGFloat], _ border: CGFloat = 0) {
  c.beginPath()
  c.move(to: CGPoint(x: xy[0], y: xy[1]))
  for k in stride(from: 2, to: xy.count, by: 2) { c.addLine(to: CGPoint(x: xy[k], y: xy[k + 1])) }
  c.closePath()
  c.setFillColor(colour(fill))
  c.setStrokeColor(colour(ink))
  c.setLineWidth(border * 0.8)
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
func both(_ draw: () -> Void) {
  draw()
  c.saveGState()
  c.scaleBy(x: -1, y: 1)
  draw()
  c.restoreGState()
}
func crystal(_ mid: Int, _ dark: Int, _ hi: Int) {
  face(mid, [0, -32, 17, -4, 12, 16, 0, 29, -12, 16, -17, -4], 3)
  face(dark, [0, -31, 16, -4, 11, 15, 0, 27, 6, -5])
  face(hi, [-16, -4, 0, -30, -7, -4, 0, 26, -11, 15])
  face(0xffffff, [-8, -5, 0, -19, 6, -5, 0, 8])
}
func ring(_ mid: Int, _ dark: Int) {
  face(dark, [-33, -12, 0, -21, 33, -12, 33, 6, 0, 16, -33, 6], 3)
  face(mid, [-32, -11, 0, -2, 32, -11, 32, -5, 0, 6, -32, -5])
  face(sun, [-32, -11, 0, -19, 32, -11, 0, -4])
  face(iron, [-24, -11, 0, -16, 24, -11, 0, -7])
}
func fire() {
  face(0xb72d13, [-8, 28, -19, 11, -14, -13, -6, -5, 3, -35, 19, -4, 21, 14, 9, 28], 3)
  face(0xff8200, [-9, 26, -15, 6, -8, 12, 5, -23, 18, 8, 7, 26])
  face(sun, [0, 28, -9, 16, 3, -6, 9, 16])
}
func fin(_ mid: Int, _ dark: Int, _ hi: Int) {
  face(dark, [-13, 39, -27, 9, -18, -33, -3, -9, 19, 12, 16, 29], 3)
  face(mid, [-12, 35, -24, 8, -17, -30, -10, 5, 16, 25])
  face(hi, [-25, 8, -17, -28, -18, 6, -8, 30])
  face(dark, [-17, 2, 16, 16, 19, 24, -12, 15], 2)
  face(hi, [-16, 4, 15, 17, 14, 20, -13, 10])
}
func vane() {
  face(brass, [0, 26, -35, 14, -58, -17, -15, -7], 3)
  face(gold, [-55, -14, -13, -4, 0, 13, -34, 5])
  face(sun, [-54, -15, -14, -5, -19, 0, -44, -8])
}
func spire(_ mid: Int, _ dark: Int) {
  face(iron, [-15, 33, -18, 3, 18, 3, 14, 33, 0, 39], 3)
  face(mid, [-13, 7, -4, 10, -4, 31, -12, 26])
  face(dark, [-23, 4, 0, -37, 23, 4, 0, 13], 3)
  face(mid, [-20, 3, 0, -34, -2, 9])
  face(snow, [-18, 2, 0, -34, -13, 2])
  face(gold, [-22, 2, 0, 9, 22, 2, 22, 7, 0, 15, -22, 7], 2)
}
func coil() {
  face(iron, [-8, -22, 7, -22, 12, 39, -11, 39], 3)
  for y in [-7, 6, 19] { place(0, CGFloat(y), 0.49) { ring(cyan, plum) } }
  place(0, -22, 0.68) { crystal(violet, plum, snow) }
}
let leaf = 0x6fae45, moss = 0x2f5a2a, pale = 0xd9e8a6, bloom = 0x7a4aa8
let steel = 0xc7d0d8, wood = 0x8a5630, bronze = 0xb8732c, gilt = 0xe9a64a
func briar() {
  face(moss, [-6, 38, -16, 6, -8, -30, 4, -6, 8, 38], 3)
  face(leaf, [-4, 34, -12, 6, -7, -22, 2, -4])
  for (x, y, a) in [(-14.0, 14.0, -1.9), (-9.0, -12.0, -1.3), (5.0, 10.0, 1.6)] {
    place(x, y, 0.7, a) { face(pale, [-5, 0, 0, -14, 5, 0], 2) }
  }
}
func pod(_ mid: Int, _ dark: Int) {
  face(dark, [0, -30, 15, -12, 16, 8, 0, 24, -16, 8, -15, -12], 3)
  face(mid, [0, -27, 13, -11, 13, 6, 0, 20, -2, -4])
  face(0xe9ffa0, [0, -6, 5, 2, 0, 10, -5, 2], 1.5)
}
func bolt() {
  face(wood, [-4, 36, -4, -16, 4, -16, 4, 36], 3)
  face(steel, [-9, -14, 0, -36, 9, -14], 3)
  face(0xffffff, [-5, -16, 0, -31, 0, -16])
  face(red, [-9, 38, -4, 26, 4, 26, 9, 38, 0, 33], 2)
}
func bell(_ mid: Int = bronze, _ hi: Int = gilt) {
  face(mid, [0, -26, 11, -22, 14, -8, 16, 10, 24, 20, -24, 20, -16, 10, -14, -8, -11, -22], 3)
  face(hi, [-2, -24, 9, -20, 11, -8, 12, 12, -6, 16, -12, 8, -11, -8])
  face(sun, [-8, -18, -3, -22, -5, 6, -9, 9])
  face(0x7a4318, [-24, 20, 24, 20, 21, 25, -21, 25], 2)
}
func flank(_ kind: String, _ path: Int) {
  switch (kind, path) {
  case ("archer", 0):
    // Fletched crest.
    face(iron, [-14, 34, -23, -10, -14, -42, -1, -21, 17, 27], 3)
    face(gold, [-16, 23, -20, -11, -14, -36, -13, -6, -6, 17])
    face(snow, [-14, -36, -3, -21, 9, 6, -12, -11])
    face(brass, [-20, 3, 8, -4, 12, 6, -19, 13], 2)
  case ("archer", 1): spire(0x91cf47, 0x195533)
  case ("kiln", 0):
    face(iron, [-14, -6, 17, -6, 8, 42, -8, 42], 3)
    place(0, 0, 0.58) { ring(gold, brass) }
    place(0, -24, 0.86) { fire() }
  case ("kiln", 1):
    place(0, 0, 1, -0.41) {
      face(iron, [-18, -23, 18, -23, 18, 27, 0, 40, -18, 27], 4)
      face(0x807481, [-13, -18, -5, -18, -5, 27, -13, 21])
      place(0, 16, 0.58) { ring(gold, brass) }
      place(0, -20, 0.70) { ring(gold, brass) }
      face(ink, [-16, -28, 0, -31, 16, -28, 0, -24])
    }
  case ("rime", 0):
    place(0, -2, 1.3, -0.38) { crystal(cyan, blue, snow) }
    place(-13, 15, 0.64, -0.8) { crystal(snow, blue, cyan) }
  case ("rime", 1): spire(cyan, blue)
  case ("storm", 0): fin(violet, plum, gold)
  case ("storm", 1): coil()
  case ("sun", 0):
    for k in 0...2 { place(14, CGFloat(13 - k * 14), 0.7, -0.11) { vane() } }
  case ("thorn", 0):
    briar()
    place(0, -26, 0.7) { pod(bloom, plum) }
  case ("thorn", 1):
    place(-4, 0, 1, -0.2) { briar() }
    place(6, 4, 0.9, 0.25) { briar() }
  case ("ballista", 0):
    place(0, 0, 1, -0.3) { bolt() }
  case ("ballista", 1):
    face(iron, [-14, 38, -16, -6, 16, -6, 14, 38], 3)
    place(0, -8, 0.62) { ring(steel, iron) }
    place(0, -22, 0.62) { ring(steel, iron) }
  case ("belfry", 0):
    face(iron, [-3, 38, -3, -10, 3, -10, 3, 38], 2)
    place(0, -14, 0.8) { bell() }
  case ("belfry", 1):
    face(iron, [-3, 38, -3, -10, 3, -10, 3, 38], 2)
    place(0, -14, 0.8) { bell(0x4b5578, 0x8090b8) }
  default:
    face(brass, [-14, 29, -17, -20, 16, -20, 14, 29, 0, 39], 3)
    face(sun, [-10, -16, 9, -16, 8, 22, 0, 31, -9, 22])
    place(0, -17, 0.68) { ring(cyan, sea) }
    place(0, -30, 0.52) { crystal(cyan, sea, snow) }
  }
}
func crown(_ kind: String, _ path: Int) {
  switch (kind, path) {
  case ("archer", 0):
    both { for i in 0...1 { place(-9, CGFloat(i * 13), 1, -0.12) { vane() } } }
    crystal(gold, brass, sun)
  case ("archer", 1):
    both { place(-28, 12, 0.9) { spire(0x6dad2c, 0x125131) } }
    place(0, -2, 1.04) { spire(cyan, 0x125131) }
  case ("kiln", 0):
    both { place(-26, 12, 0.9, -0.28) { fire() } }
    place(0, -3, 1.24) { fire() }
  case ("kiln", 1):
    both { place(-17, 9, 0.89) { flank("kiln", 1) } }
    place(0, 30, 0.58) { crystal(red, brass, sun) }
  case ("rime", 0):
    both { place(-30, 18, 1, -0.58) { crystal(snow, blue, cyan) } }
    place(0, 0, 1.4) { crystal(cyan, blue, snow) }
  case ("rime", 1):
    place(0, 20, 1.55) { ring(snow, sea) }
    for k in -2...2 {
      place(CGFloat(k * 17), CGFloat(abs(k) * 8), 0.8, CGFloat(k) * 0.27) {
        crystal(cyan, blue, snow)
      }
    }
  case ("storm", 0):
    both { place(-39, 12, 1.08, -0.25) { fin(gold, brass, sun) } }
    face(sun, [1, -40, 24, -40, 5, -8, 22, -8, -14, 31, -5, 4, -21, 4], 3)
  case ("storm", 1):
    both { place(-30, 8, 0.97) { coil() } }
    place(0, -4, 1.1) { coil() }
  case ("sun", 0):
    both { place(-22, 8, 0.82, 0.22) { vane() } }
    place(0, 0, 1.25) { crystal(sun, brass, snow) }
  case ("thorn", 0):
    both { place(-26, 12, 0.85, -0.3) { pod(bloom, plum) } }
    place(0, -4, 1.3) { pod(violet, plum) }
  case ("thorn", 1):
    both { place(-24, 10, 1, -0.35) { briar() } }
    place(0, -2, 1.2) { briar() }
  case ("ballista", 0):
    both { place(-22, 10, 0.9, -0.35) { bolt() } }
    place(0, -6, 1.25) { bolt() }
  case ("ballista", 1):
    for k in -2...2 { place(CGFloat(k * 14), CGFloat(abs(k) * 6), 0.75, CGFloat(k) * 0.22) { bolt() } }
  case ("belfry", 0):
    both { place(-26, 14, 0.7) { bell() } }
    place(0, 0, 1.15) { bell(gold, sun) }
  case ("belfry", 1):
    place(0, 20, 1.5) { ring(0x8090b8, 0x4b5578) }
    place(0, -4, 1.1) { bell(0x4b5578, 0x8090b8) }
  default:
    place(0, 10, 1.1) { spire(gold, brass) }
    place(0, 21, 0.64) { crystal(sun, sea, snow) }
    place(0, -27, 0.6) { ring(cyan, sea) }
  }
}
let ranks = [
  (0, 0), (1, 0), (2, 0), (3, 0), (1, 1), (0, 1), (0, 2), (0, 3), (2, 1), (3, 1), (1, 2), (1, 3),
]
let kinds = CommandLine.arguments.count > 1 ? Array(CommandLine.arguments.dropFirst())
  : ["archer", "kiln", "rime", "storm", "sun", "thorn", "ballista", "belfry"]
for kind in kinds {
  let image = NSImage(contentsOfFile: "Game/Art/\(kind).png")!.cgImage(
    forProposedRect: nil, context: nil, hints: nil)!
  c.clear(CGRect(x: 0, y: 0, width: cell * 4, height: height * 3))
  for (i, (a, b)) in ranks.enumerated() {
    let path = b > a ? 1 : 0
    let level = max(a, b)
    let top = path == 0 ? gold : cyan
    let dark = path == 0 ? brass : sea
    let w = 132 + CGFloat(level * 4)
    let h = w * CGFloat(image.height) / CGFloat(image.width)
    place(CGFloat(i % 4 * cell + 96), CGFloat(i / 4 * height)) {
      c.clip(to: CGRect(x: -96, y: 0, width: cell, height: height))
      // Upgrade pieces stand behind the tower, so the silhouette grows while the roof, flame,
      // crystal, orb or sun that names the family stays in front.
      if level > 0 {
        // The opposite flank keeps its own trim on a hybrid. Deep paths also gain a matching pair.
        for side in 0...1 where (side == 0 ? a : b) > 0 || level >= 2 {
          c.saveGState()
          if side == 1 { c.scaleBy(x: -1, y: 1) }
          let branch = level == 1 ? side : path
          let y: CGFloat = [126, 118, 100, 88][level]
          let x: CGFloat = level == 1 ? -54 : -60
          place(x, y, level == 3 ? 1.0 : 0.92) { flank(kind, branch) }
          place(x + 1, y + 30, 0.52) { ring(branch == 0 ? gold : cyan, branch == 0 ? brass : sea) }
          c.restoreGState()
        }
        if level >= 2 {
          both {
            face(dark, [-66, 112, -46, 122, -46, 172, -62, 160], 2)
            face(top, [-65, 114, -57, 120, -53, 163, -61, 158])
          }
        }
        if level == 3 { place(0, 40, 0.95) { crown(kind, path) } }
      }
      c.saveGState()
      c.translateBy(x: 0, y: 204)
      c.scaleBy(x: 1, y: -1)
      c.draw(image, in: CGRect(x: -w / 2, y: 0, width: w, height: h))
      c.restoreGState()
      if level == 3 { place(0, 150, 0.62) { crystal(top, dark, snow) } }
      if min(a, b) > 0 && level > 1 {
        place(path == 0 ? 44 : -44, 170, 0.62) {
          crystal(path == 0 ? cyan : gold, path == 0 ? sea : brass, snow)
        }
      }
    }
  }
  let data = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
  try data.write(to: URL(fileURLWithPath: "Game/Art/ranks-\(kind).png"))
}
