import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

// Renders each land with Painter. Pass --grid to overlay valid build spots (green), water spots
// that only Frost can use (blue) and high ground (gold).
@main enum MapPreview {
  static func main() throws {
    let out = URL(fileURLWithPath: CommandLine.arguments[1])
    let grid = CommandLine.arguments.contains("--grid")
    for land in Land.allCases {
      guard let image = Painter.paint(land) else { fatalError("paint failed") }
      var final = image
      if grid {
        let c = CGContext(
          data: nil, width: image.width, height: image.height, bitsPerComponent: 8,
          bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        for y in stride(from: 20.0, to: Layout.height, by: 28) {
          for x in stride(from: 20.0, to: Layout.width, by: 28) {
            let g = land.layout.ground(Point(x, y))
            let color: CGColor? =
              g == .open ? CGColor(srgbRed: 0, green: 1, blue: 0, alpha: 0.5)
              : g == .water ? CGColor(srgbRed: 0, green: 0.4, blue: 1, alpha: 0.6)
              : g == .rise ? CGColor(srgbRed: 1, green: 0.8, blue: 0, alpha: 0.7) : nil
            guard let color else { continue }
            c.setFillColor(color)
            c.fillEllipse(in: CGRect(x: x - 4, y: Layout.height - y - 4, width: 8, height: 8))
          }
        }
        final = c.makeImage()!
      }
      let url = out.appendingPathComponent(land.rawValue + (grid ? "-grid" : "") + ".png")
      let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
      CGImageDestinationAddImage(dest, final, nil)
      CGImageDestinationFinalize(dest)
      print(url.path)
    }
  }
}
