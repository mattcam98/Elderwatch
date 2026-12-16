// Run swift Tools/Type.swift at the repository root. Bake a distance field from Alegreya Sans Black.
// Ten 64 × 96 cells, then three cells for Miss. Store signed distance in alpha to avoid gamma shifts.
import AppKit

let url = URL(fileURLWithPath: "Game/Fonts/AlegreyaSans-Black.ttf")
let descriptor = CTFontDescriptorCreateCopyWithFeature(
  (CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as! [CTFontDescriptor])[0],
  kNumberCaseType as CFNumber, kUpperCaseNumbersSelector as CFNumber)
let font = CTFontCreateWithFontDescriptor(descriptor, 96, nil)
let width = 64 * 13
let height = 96
let context = CGContext(
  data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
context.setFillColor(gray: 1, alpha: 1)
for (i, label) in (Array(0...9).map(String.init) + ["Miss"]).enumerated() {
  let line = CTLineCreateWithAttributedString(
    NSAttributedString(
      string: label,
      attributes: [.font: font, .foregroundColor: NSColor.white]))
  let box = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
  let span: CGFloat = i == 10 ? 192 : 64
  let scale = min(62 / box.height, (span - 20) / box.width)
  context.saveGState()
  context.translateBy(x: CGFloat(i * 64) + span / 2, y: 48)
  context.scaleBy(x: scale, y: scale)
  context.textPosition = CGPoint(x: -box.midX, y: -box.midY)
  CTLineDraw(line, context)
  context.restoreGState()
}
// Each antialiased edge contributes only within the eight-pixel smoothing/outline band.
let source = context.data!.assumingMemoryBound(to: UInt8.self)
var distances = [Double](repeating: 8, count: width * height)
for i in width..<(width * height - width) {
  let a = Double(source[i]) / 255
  if (a == 0 || a == 1) && [-1, 1, -width, width].allSatisfy({ source[i + $0] == source[i] }) { continue }
  let edge = abs(a - 0.5)
  for dy in -8...8 {
    for dx in -8...8 {
      let j = i + dy * width + dx
      guard distances.indices.contains(j), (source[i] < 128) == (source[j] < 128) else { continue }
      distances[j] = min(distances[j], hypot(Double(dx), Double(dy)) + edge)
    }
  }
}
let output = CGContext(
  data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
  space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let rgba = output.data!.assumingMemoryBound(to: UInt8.self)
for i in distances.indices {
  let alpha = UInt8(127.5 + (source[i] < 128 ? -1 : 1) * distances[i] * 127.5 / 8)
  for channel in 0..<4 { rgba[i * 4 + channel] = alpha }
}
let png = NSBitmapImageRep(cgImage: output.makeImage()!).representation(using: .png, properties: [:])!
try png.write(to: URL(fileURLWithPath: "Game/Fonts/Combat.png"))
