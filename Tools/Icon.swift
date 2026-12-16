import AppKit

let space = CGColorSpaceCreateDeviceRGB()
let c = CGContext(
  data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: space,
  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let gradient = CGGradient(
  colorsSpace: space,
  colors: [
    NSColor.cyan.cgColor, NSColor(red: 0.02, green: 0.25, blue: 0.52, alpha: 1).cgColor,
    NSColor(red: 0.02, green: 0.05, blue: 0.20, alpha: 1).cgColor,
  ] as CFArray, locations: [0, 0.65, 1])!
c.drawRadialGradient(
  gradient, startCenter: CGPoint(x: 560, y: 470), startRadius: 0,
  endCenter: CGPoint(x: 560, y: 470), endRadius: 700, options: .drawsAfterEndLocation)
let art = NSImage(contentsOfFile: "Game/Art/knight.png")!.cgImage(
  forProposedRect: nil, context: nil, hints: nil)!
c.interpolationQuality = .high
c.setShadow(offset: CGSize(width: 0, height: -22), blur: 40)
c.draw(art, in: CGRect(x: -107, y: -343, width: 1190, height: 1350))
let png = NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: "Game/Assets.xcassets/AppIcon.appiconset/Icon.png"))
