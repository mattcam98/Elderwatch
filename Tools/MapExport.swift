import Foundation

// swiftc Core/*.swift Tools/MapExport.swift -o MapExport && ./MapExport maps.json
// Writes every land's layout, plus a build grid, for the Blender terrain bake (Tools/Blender/lands).
@main enum MapExport {
  static func main() throws {
    func xy(_ p: Point) -> [Double] { [p.x, p.y] }
    var lands = [String: Any]()
    for land in Land.allCases {
      let l = land.layout
      // Ground class every 8 points, row-major from the top left: 0 open, 1 water, 2 rise, 3 blocked.
      var grid = [Int]()
      for y in stride(from: 4.0, to: Layout.height, by: 8) {
        for x in stride(from: 4.0, to: Layout.width, by: 8) {
          switch l.ground(Point(x, y)) {
          case .open: grid.append(0)
          case .water: grid.append(1)
          case .rise: grid.append(2)
          case .blocked: grid.append(3)
          }
        }
      }
      lands[land.rawValue] = [
        "paths": l.paths.map { $0.points.map(xy) },
        "water": l.water.map { $0.map(xy) },
        "chasms": l.chasms.map { $0.map(xy) },
        "rises": l.rises.map { [$0.at.x, $0.at.y, $0.r] },
        "obstacles": l.obstacles.map { o -> [Any] in ["\(o.kind)", o.at.x, o.at.y, o.r] },
        "gatehouses": l.gatehouses.map(xy),
        "entries": l.entries.map(xy),
        "grid": grid,
      ]
    }
    let root: [String: Any] = [
      "width": Layout.width, "height": Layout.height, "roadHalf": Layout.roadHalf, "lands": lands,
    ]
    let data = try JSONSerialization.data(withJSONObject: root, options: [.sortedKeys])
    try data.write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
  }
}
