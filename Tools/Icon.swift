// Run from the repository root with swift Tools/Icon.swift. All coordinates use a 100-point tile.
// Original brass, enamel and cut stone marks. Only the baked textures ship with the game.
import AppKit

let space = CGColorSpace(name: CGColorSpace.sRGB)!
let ink = 0x100f1c
let bronze = 0x844120
let gold = 0xf3ad44
let light = 0xffde81
let shine = 0xfff5c2
let ocean = 0x113554
let deep = 0x125275
let tide = 0x19bcae
let ice = 0x93ffee
let ruby = 0xeb4243
// Every colour passes through one grade so the marks sit with the interface: a fifth less
// saturation and a slight warm cast, the same treatment as the painted field.
func rgb(_ n: Int) -> CGColor {
  let r = CGFloat(n >> 16) / 255, g = CGFloat(n >> 8 & 255) / 255, b = CGFloat(n & 255) / 255
  let luma = 0.2126 * r + 0.7152 * g + 0.0722 * b
  let k: CGFloat = 0.22
  let grade = { (v: CGFloat, warm: CGFloat) in min(1, (v + (luma - v) * k) * warm) }
  return CGColor(
    colorSpace: space, components: [grade(r, 1.0), grade(g, 0.985), grade(b, 0.94), 1])!
}
var c: CGContext!
func tile(_ name: String, _ draw: () -> Void) {
  let app = name == "app"
  let size = app ? 1024 : name == "crest" ? 320 : 144
  let info: CGImageAlphaInfo = app ? .noneSkipLast : .premultipliedLast
  c = CGContext(
    data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
    space: space, bitmapInfo: info.rawValue)!
  c.translateBy(x: 0, y: CGFloat(size))
  c.scaleBy(x: CGFloat(size) / 100, y: -CGFloat(size) / 100)
  c.setLineJoin(.round)
  draw()
  let path = app ? "Game/Assets.xcassets/AppIcon.appiconset/Icon.png" : "Game/Marks/mark-\(name).png"
  let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
  try! png.write(to: URL(fileURLWithPath: path))
}
func poly(_ fill: Int, _ points: [CGFloat], _ border: CGFloat = 0, _ edge: Int = ink) {
  c.beginPath()
  c.move(to: CGPoint(x: points[0], y: points[1]))
  for i in stride(from: 2, to: points.count, by: 2) { c.addLine(to: CGPoint(x: points[i], y: points[i + 1])) }
  c.closePath()
  c.setFillColor(rgb(fill))
  c.setStrokeColor(rgb(edge))
  c.setLineWidth(border)
  c.drawPath(using: border > 0 ? .fillStroke : .fill)
}
func transform(
  _ x: CGFloat = 50, _ y: CGFloat = 50, _ size: CGFloat = 1, angle: CGFloat = 0,
  flip: Bool = false, _ draw: () -> Void
) {
  c.saveGState()
  c.translateBy(x: x, y: y)
  c.rotate(by: angle * .pi / 180)
  c.scaleBy(x: flip ? -size : size, y: size)
  c.translateBy(x: -50, y: -50)
  draw()
  c.restoreGState()
}
func mirror(_ draw: () -> Void) {
  draw()
  transform(flip: true, draw)
}
func radial(_ count: Int, _ draw: () -> Void) {
  for k in 0..<count { transform(angle: CGFloat(k) * 360 / CGFloat(count), draw) }
}
func disc(_ fill: Int, _ r: CGFloat, _ sides: Int = 12) {
  var p = [CGFloat]()
  for k in 0..<sides {
    let a = 2 * CGFloat.pi * CGFloat(k) / CGFloat(sides)
    p += [50 + r * sin(a), 50 - r * cos(a)]
  }
  poly(fill, p)
}
func gem(_ hi: Int = ice, _ mid: Int = tide, _ low: Int = deep) {
  poly(mid, [50, 4, 87, 50, 50, 96, 13, 50], 5)
  poly(hi, [50, 7, 50, 50, 16, 50])
  poly(0xffffff, [50, 7, 36, 43, 16, 50])
  poly(low, [50, 50, 84, 50, 50, 93])
  poly(mid, [35, 49, 50, 27, 65, 49, 50, 73])
}
func star() {
  poly(gold, [50, 1, 62, 38, 99, 50, 62, 62, 50, 99, 38, 62, 1, 50, 38, 38])
  poly(shine, [50, 1, 50, 50, 1, 50, 38, 38])
  poly(light, [50, 99, 50, 50, 99, 50, 62, 62])
  poly(0xffffff, [50, 23, 56, 44, 77, 50, 56, 56, 50, 77, 44, 56, 23, 50, 44, 44])
}
func shield() {
  poly(bronze, [7, 20, 50, 5, 93, 20, 86, 66, 74, 82, 50, 97, 26, 82, 14, 66], 4)
  poly(light, [9, 21, 50, 7, 91, 21, 84, 64, 50, 92, 16, 64])
  poly(gold, [50, 7, 91, 21, 84, 64, 50, 92])
  poly(shine, [9, 21, 50, 7, 50, 12, 17, 25, 16, 64])
  poly(deep, [18, 27, 50, 16, 82, 27, 77, 60, 50, 83, 23, 60], 2, bronze)
  poly(ocean, [50, 17, 81, 28, 76, 59, 50, 82])
  poly(tide, [20, 28, 50, 17, 28, 34, 24, 58])
}
func crest() {
  transform(50, 53, 0.96) { shield() }
  mirror {
    poly(bronze, [3, 30, 31, 42, 37, 77, 13, 62], 3)
    for k in 0..<3 {
      let x = CGFloat(k) * 4
      let y = CGFloat(k) * 12
      poly(gold, [4 + x, 31 + y, 31 + x, 42 + y, 34 + x, 55 + y, 11 + x, 45 + y])
      poly(shine, [4 + x, 31 + y, 31 + x, 42 + y, 32 + x, 46 + y, 10 + x, 38 + y])
      poly(0xbd6425, [11 + x, 45 + y, 32 + x, 46 + y, 34 + x, 55 + y])
    }
  }
  // The keep has an open, jewel-lit belfry and three battlements.
  poly(
    bronze,
    [
      27, 12, 40, 12, 40, 22, 44, 22, 44, 8, 56, 8, 56, 22, 60, 22, 60, 12, 73, 12,
      73, 33, 66, 41, 70, 70, 50, 83, 30, 70, 34, 41, 27, 33,
    ], 4)
  poly(light, [27, 12, 40, 12, 40, 22, 44, 22, 44, 8, 56, 8, 56, 22, 60, 22, 60, 12, 73, 12, 73, 32, 27, 32])
  poly(shine, [27, 12, 40, 12, 40, 15, 31, 16, 31, 30, 27, 32])
  poly(shine, [44, 8, 56, 8, 56, 11, 48, 13, 48, 21, 44, 22])
  poly(gold, [50, 26, 73, 19, 73, 32, 50, 35])
  poly(0xc37326, [27, 32, 50, 32, 66, 39, 34, 39])
  poly(shine, [27, 31, 73, 31, 70, 34, 30, 34])
  poly(light, [35, 41, 65, 41, 70, 69, 50, 80, 30, 69])
  poly(gold, [50, 41, 65, 41, 70, 69, 50, 80])
  poly(0xb46727, [62, 41, 65, 41, 70, 69, 61, 73])
  poly(shine, [35, 41, 43, 41, 36, 68, 30, 69])
  poly(ink, [39, 72, 41, 51, 50, 43, 59, 51, 61, 72, 50, 81])
  transform(50, 62, 0.34) { gem() }
  transform(50, 60, 0.21) { star() }
}
tile("crest") { crest() }
tile("app") {
  let gradient = CGGradient(
    colorsSpace: space, colors: [rgb(tide), rgb(deep), rgb(0x081329)] as CFArray,
    locations: [0, 0.52, 1])!
  c.drawRadialGradient(
    gradient, startCenter: CGPoint(x: 50, y: 41), startRadius: 0,
    endCenter: CGPoint(x: 50, y: 41), endRadius: 65, options: .drawsAfterEndLocation)
  c.saveGState()
  c.setAlpha(0.18)
  radial(16) { poly(0x65efda, [50, 45, 38, -23, 48, -27]) }
  c.restoreGState()
  transform(50, 52, 0.93) { crest() }
  transform(25, 13, 0.13) { star() }
  transform(79, 20, 0.08) { star() }
  transform(26, 79, 0.08) { star() }
}
tile("atlas") {
  poly(gold, [4, 23, 34, 9, 65, 22, 96, 8, 92, 78, 65, 93, 34, 81, 6, 93], 5)
  poly(shine, [7, 25, 34, 12, 34, 78, 8, 89])
  poly(light, [65, 25, 93, 12, 89, 76, 65, 89])
  poly(deep, [7, 56, 33, 39, 49, 43, 67, 61, 89, 49, 89, 62, 65, 74, 34, 54, 8, 71])
  poly(tide, [7, 56, 33, 39, 49, 43, 67, 61, 89, 49, 89, 54, 66, 67, 34, 46, 8, 62])
  transform(60, 40, 0.56) {
    poly(ruby, [50, 97, 14, 46, 14, 20, 33, 3, 68, 3, 87, 20, 87, 46], 6)
    disc(shine, 16, 8)
    poly(shine, [16, 20, 34, 6, 62, 6, 26, 25, 17, 42])
  }
}
tile("heroes") {
  poly(ruby, [44, 28, 49, 8, 70, 3, 88, 10, 95, 34, 76, 24, 61, 28], 5)
  poly(0xff9a5c, [49, 15, 66, 5, 86, 11, 66, 12])
  poly(gold, [14, 78, 16, 39, 31, 22, 56, 16, 78, 28, 85, 50, 77, 85, 52, 96, 28, 87], 5)
  poly(shine, [16, 44, 32, 24, 54, 19, 36, 41, 16, 59])
  poly(bronze, [62, 24, 76, 30, 82, 50, 75, 83, 62, 88, 69, 44])
  poly(ink, [22, 48, 50, 55, 76, 46, 71, 62, 60, 66, 58, 90, 42, 89, 39, 66, 26, 63])
  poly(light, [45, 49, 56, 49, 52, 80, 48, 80])
  transform(50, 36, 0.28) { gem() }
}
tile("forge") {
  transform(angle: 39) {
    poly(bronze, [40, 35, 60, 35, 59, 99, 41, 99], 5)
    poly(gold, [43, 39, 50, 39, 49, 95, 43, 95])
    poly(light, [39, 80, 61, 80, 62, 90, 38, 90], 3)
    poly(0x72a3bc, [3, 9, 87, 9, 98, 27, 87, 44, 3, 44], 5)
    poly(shine, [6, 11, 86, 11, 90, 19, 6, 19])
    poly(deep, [6, 33, 88, 33, 86, 41, 6, 41])
    poly(gold, [33, 4, 66, 4, 66, 50, 33, 50], 4)
    transform(50, 27, 0.39) { gem() }
  }
}
tile("runes") {
  poly(gold, [50, 3, 86, 19, 94, 58, 74, 85, 50, 97, 14, 81, 6, 41, 26, 15], 5)
  poly(shine, [50, 5, 84, 20, 25, 32, 16, 78, 8, 41, 27, 17])
  poly(0x412573, [49, 13, 78, 25, 85, 56, 68, 78, 50, 87, 22, 75, 15, 43, 31, 22], 3)
  poly(0x915bdb, [49, 14, 77, 26, 50, 29, 25, 73, 17, 43, 32, 23])
  poly(0xffebad, [48, 21, 72, 45, 55, 66, 55, 78, 45, 78, 45, 66, 28, 47])
  poly(0x621ca4, [49, 37, 60, 46, 49, 57, 40, 46])
}
tile("quests") {
  poly(bronze, [11, 18, 74, 5, 91, 16, 91, 86, 27, 96, 11, 86], 5)
  poly(shine, [15, 19, 75, 9, 86, 17, 25, 30])
  poly(0xb63832, [25, 29, 89, 17, 89, 84, 25, 93], 4)
  poly(light, [29, 32, 85, 21, 85, 26, 34, 36, 34, 86, 84, 78, 84, 82, 29, 90])
  poly(gold, [52, 10, 68, 8, 68, 42, 60, 35, 52, 45], 3)
  transform(60, 60, 0.38) { star() }
}
func heart() {
  poly(0xac223c, [5, 43, 7, 23, 23, 11, 39, 12, 50, 24, 61, 12, 80, 11, 95, 26, 95, 44, 82, 65, 50, 93, 17, 64], 4)
  poly(ruby, [7, 42, 9, 24, 24, 13, 38, 14, 50, 27, 63, 14, 79, 14, 92, 27, 88, 42, 50, 82])
  poly(0xff7462, [8, 40, 24, 14, 37, 15, 50, 28, 38, 44])
  poly(shine, [13, 31, 24, 17, 35, 19, 19, 34])
}
tile("heart") { heart() }
tile("coin") {
  disc(ink, 49)
  disc(0xbc631e, 46)
  transform(50, 46, 0.93) {
    disc(shine, 47)
    disc(gold, 42)
    disc(bronze, 36)
    disc(0xe19824, 30)
    transform(50, 50, 0.55) { gem(shine, light, gold) }
  }
}
tile("crit") { star() }
tile("target") {
  disc(light, 38)
  disc(ocean, 27)
  radial(4) { poly(gold, [44, 1, 56, 1, 56, 29, 44, 29]) }
  disc(shine, 13, 4)
}
tile("pause") {
  mirror {
    poly(gold, [16, 12, 40, 12, 40, 88, 16, 88], 4)
    poly(shine, [17, 14, 38, 14, 24, 23, 24, 80, 17, 86])
  }
}
tile("play") {
  poly(ocean, [20, 5, 93, 50, 20, 95], 4)
  poly(deep, [22, 8, 88, 50, 32, 50])
}
tile("close") {
  radial(4) {
    poly(gold, [50, 61, 12, 24, 12, 12, 24, 12, 61, 50])
    poly(shine, [12, 12, 24, 12, 50, 39, 50, 50])
  }
}
for (name, angle) in [("down", 0), ("right", -90)] {
  tile(name) {
    transform(angle: CGFloat(angle)) {
      poly(gold, [5, 20, 50, 48, 95, 20, 95, 45, 50, 84, 5, 45])
      poly(shine, [5, 20, 50, 48, 95, 20, 50, 63])
    }
  }
}
tile("auto") {
  radial(2) {
    poly(gold, [4, 53, 8, 31, 26, 13, 60, 12, 60, 1, 94, 24, 60, 49, 60, 34, 33, 34, 16, 53])
    poly(shine, [9, 33, 26, 14, 61, 12, 61, 3, 90, 23, 30, 23])
  }
}
for open in [true, false] {
  tile(open ? "unlock" : "lock") {
    poly(
      light,
      [
        23, 52, 23, 21, 38, 5, 62, 5, 77, 21, 77, open ? 30 : 52, 62, open ? 30 : 52, 62, 26, 54, 19, 45, 19, 38, 26,
        38, 52,
      ], 4)
    poly(gold, [12, 40, 88, 40, 88, 88, 50, 97, 12, 88], 5)
    poly(shine, [14, 42, 84, 42, 21, 51, 14, 85])
    poly(ink, [39, 64, 50, 52, 61, 64, 56, 70, 58, 83, 42, 83, 44, 70])
  }
}
tile("socket") {
  disc(gold, 44, 8)
  disc(ocean, 36, 8)
}
tile("checked") {
  disc(gold, 47, 8)
  disc(deep, 39, 8)
  poly(shine, [16, 52, 29, 42, 44, 56, 73, 23, 84, 34, 44, 80])
}
tile("unknown") {
  disc(0x839ab2, 46, 8)
  disc(ocean, 39, 8)
  poly(
    shine,
    [27, 40, 28, 27, 40, 18, 61, 18, 73, 30, 73, 45, 57, 58, 57, 64, 43, 64, 43, 51, 59, 39, 57, 31, 44, 31, 40, 40])
  transform(50, 76, 0.16) { disc(shine, 48, 4) }
}
tile("shield") { shield() }
tile("victory") {
  shield()
  transform(50, 47, 0.55) { star() }
}
tile("level") {
  poly(ruby, [20, 40, 80, 40, 91, 98, 54, 82, 47, 62, 30, 98, 8, 95], 4)
  transform(50, 40, 0.82) {
    disc(ink, 49, 10)
    disc(gold, 45, 10)
    disc(ocean, 37, 10)
    transform(50, 50, 0.73) { star() }
  }
}

// Runes share a cut stone and an engraved pictogram. Relics show the object itself.
func flame() {
  poly(0xff7333, [27, 93, 9, 65, 21, 28, 33, 45, 56, 1, 86, 42, 90, 68, 69, 93], 4)
  poly(light, [35, 91, 24, 66, 42, 70, 53, 32, 76, 67, 61, 92])
  poly(shine, [44, 93, 54, 62, 64, 92])
}
func frost() {
  radial(6) {
    poly(ice, [44, 51, 44, 28, 30, 17, 37, 11, 44, 17, 44, 2, 56, 2, 56, 17, 63, 11, 70, 17, 56, 28, 56, 51])
  }
}
func crown() {
  poly(gold, [4, 22, 32, 44, 50, 5, 68, 44, 96, 22, 82, 86, 18, 86], 5)
  poly(shine, [7, 27, 34, 48, 50, 9, 50, 32, 38, 57])
  poly(shine, [18, 71, 82, 71, 81, 79, 20, 79])
  transform(50, 53, 0.36) { gem(shine, ruby, bronze) }
}
func bolt() {
  poly(gold, [48, 2, 84, 2, 58, 39, 85, 39, 25, 99, 41, 57, 14, 57], 4)
  poly(shine, [48, 4, 71, 4, 34, 48, 78, 42, 31, 90, 54, 51, 17, 54])
}
func feather() {
  poly(tide, [13, 91, 23, 56, 34, 55, 31, 39, 52, 22, 93, 5, 85, 39, 58, 49, 78, 49, 60, 67, 32, 73], 4)
  poly(ice, [23, 56, 35, 55, 33, 39, 53, 23, 88, 10, 42, 58])
  poly(light, [5, 89, 82, 19, 14, 97])
}
func bell() {
  disc(gold, 15)
  transform(50, 84, 0.32) { disc(gold, 47) }
  poly(gold, [11, 81, 25, 60, 27, 28, 50, 11, 73, 28, 75, 60, 89, 81], 4)
  poly(shine, [28, 58, 30, 29, 51, 14, 42, 32, 38, 58])
  poly(bronze, [25, 61, 75, 61, 80, 68, 20, 68])
}
func leaf(_ fill: Int = 0x8fd45a, _ vein: Int = 0x2f6b2a) {
  poly(fill, [50, 4, 78, 32, 82, 62, 50, 96, 18, 62, 22, 32], 4)
  poly(0xd6f5a0, [50, 6, 50, 94, 20, 60, 24, 32])
  poly(vein, [48, 20, 52, 20, 53, 92, 47, 92])
}
func thorns() {
  disc(0x6b8f3a, 44, 10)
  disc(ink, 33, 10)
  radial(8) { poly(0xb9e07a, [44, 3, 50, 16, 56, 3, 50, 0], 2) }
}
func bolthead() {
  poly(light, [6, 44, 64, 44, 64, 30, 96, 50, 64, 70, 64, 56, 6, 56], 4)
  poly(shine, [8, 46, 64, 46, 66, 34, 92, 50, 66, 50, 8, 50])
}
let runes = [
  "ricochet", "seeker", "galeheart", "pitch", "twin", "phoenix", "glacial", "shackle", "crown",
  "coil", "field", "skyforge", "glass", "halo", "dawnbreaker",
  "nettle", "wildgrowth", "heartwood", "rails", "chainshot", "skypiercer", "bronze", "sanctus", "elderbell",
]
let facets = [(0x89eaff, 0x3784ea, 0x162f61), (0xefc4ff, 0xa765e6, 0x462260), (0xffea8a, 0xff9832, 0x762619)]
for (index, name) in runes.enumerated() {
  tile("rune-" + name) {
    let (a, b, d) = facets[index % 3]
    disc(ink, 50, 8)
    disc(b, 47, 8)
    poly(a, [4, 50, 17, 17, 50, 3, 83, 17, 50, 24, 17, 64])
    poly(d, [50, 97, 82, 82, 97, 50, 64, 59])
    disc(d, 39, 8)
    disc(ink, 33, 8)
    transform(50, 50, 0.61) {
      switch name {
      case "ricochet":
        poly(shine, [2, 76, 38, 19, 72, 56, 91, 13, 99, 83, 52, 80, 63, 69, 40, 47, 16, 92])
      case "seeker":
        disc(light, 38)
        disc(ink, 26)
        disc(shine, 14, 4)
        radial(4) { poly(shine, [45, 1, 55, 1, 55, 29, 45, 29]) }
      case "galeheart":
        feather()
        transform(28, 66, 0.56) { star() }
      case "pitch": flame()
      case "twin":
        transform(30, 57, 0.75) { star() }
        transform(72, 29, 0.62) { star() }
      case "phoenix":
        mirror { poly(gold, [2, 5, 50, 47, 50, 95, 16, 65, 33, 64, 7, 43, 29, 46, 9, 30]) }
        poly(shine, [36, 39, 47, 12, 69, 22, 58, 26, 50, 80])
      case "glacial":
        frost()
        transform(50, 50, 0.58) { heart() }
      case "shackle":
        radial(2) {
          transform(34, 34, 0.58) {
            disc(ice, 48, 8)
            disc(ink, 25, 8)
          }
        }
        poly(shine, [28, 42, 42, 28, 72, 58, 58, 72])
      case "crown": frost()
      case "coil": transform(angle: 40) { bolt() }
      case "field":
        disc(ice, 48)
        disc(ink, 37)
        bolt()
      case "skyforge":
        bolt()
        transform(29, 20, 0.42) { star() }
      case "glass":
        disc(light, 40, 8)
        disc(ink, 28, 8)
        transform(50, 50, 0.52) { gem() }
      case "halo":
        disc(shine, 48)
        disc(ink, 38)
        transform(50, 50, 0.82) { heart() }
      case "nettle":
        poly(0x9bd85e, [50, 2, 80, 52, 76, 78, 50, 96, 24, 78, 20, 52], 4)
        poly(0xdaf7a8, [50, 6, 50, 92, 26, 76, 24, 52])
      case "wildgrowth":
        transform(36, 56, 0.72, angle: -28) { leaf() }
        transform(64, 44, 0.72, angle: 28) { leaf() }
      case "heartwood":
        thorns()
        transform(50, 50, 0.6) { leaf() }
      case "rails":
        transform(angle: -35) { bolthead() }
      case "chainshot":
        disc(light, 20)
        transform(28, 28, 1) { disc(light, 20) }
        transform(72, 72, 1) { disc(light, 20) }
        poly(shine, [30, 26, 74, 70, 70, 74, 26, 30])
      case "skypiercer":
        transform(angle: -45) { bolthead() }
        transform(28, 24, 0.4) { star() }
      case "bronze": bell()
      case "sanctus":
        bell()
        transform(76, 22, 0.38) { star() }
      case "elderbell":
        radial(8) { poly(light, [46, 0, 54, 0, 52, 14, 48, 14]) }
        transform(50, 52, 0.78) { bell() }
      default:
        radial(8) { poly(light, [50, 0, 60, 30, 40, 30]) }
        disc(gold, 30)
        disc(shine, 21)
      }
    }
  }
}
for name in [
  "compass", "resin", "prism", "crown", "feather", "echo", "lantern", "ossuary", "censer", "brand", "fork", "shard",
] {
  tile("relic-" + name) {
    switch name {
    case "compass":
      disc(gold, 46)
      disc(ocean, 36)
      transform(angle: 32) {
        poly(shine, [50, 5, 66, 50, 50, 95, 34, 50])
        poly(ruby, [50, 5, 66, 50, 34, 50])
      }
    case "resin":
      disc(light, 45)
      disc(ink, 32)
      transform(50, 41, 0.8) { flame() }
    case "prism":
      gem()
      transform(50, 49, 0.45) { frost() }
    case "crown": crown()
    case "feather": feather()
    case "echo": bell()
    case "lantern":
      disc(gold, 41, 4)
      poly(gold, [16, 27, 84, 27, 72, 92, 28, 92], 4)
      poly(ocean, [27, 38, 73, 38, 65, 79, 35, 79])
      transform(50, 58, 0.52) { star() }
    case "ossuary":
      poly(shine, [12, 53, 17, 22, 50, 5, 83, 22, 88, 53, 71, 65, 68, 89, 32, 89, 29, 65], 5)
      mirror {
        poly(ink, [24, 36, 45, 44, 41, 59, 25, 55])
        poly(bronze, [36, 90, 39, 69, 42, 90])
      }
    case "censer":
      transform(50, 61, 0.77) { bell() }
      transform(50, 25, 0.54) { flame() }
    case "brand":
      shield()
      transform(50, 46, 0.49) { flame() }
    case "fork":
      transform(angle: 27) {
        poly(
          light, [20, 5, 38, 5, 38, 45, 50, 54, 62, 45, 62, 5, 80, 5, 80, 53, 59, 66, 59, 99, 41, 99, 41, 66, 20, 53], 4
        )
      }
    default:
      gem(0xf8c1ff, 0xb173f6, 0x572f8f)
      transform(37, 34, 0.37) { star() }
    }
  }
}
