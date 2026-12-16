import Foundation

struct Point: Codable, Equatable {
  var x, y: Double
  init(_ x: Double, _ y: Double) {
    self.x = x
    self.y = y
  }
  func distance(_ p: Point) -> Double { hypot(x - p.x, y - p.y) }
}

/// One lane from an entry to a gate. Map coordinates are points measured from the top left of a
/// 1086 × 1448 field. Lanes may share segments, split, cross and rejoin.
struct Road {
  let points: [Point]
  let lengths: [Double]
  var length: Double { lengths.last! }
  init(_ path: [Double]) {
    let knots = stride(from: 0, to: path.count, by: 2).map { Point(path[$0], path[$0 + 1]) }
    // Catmull-Rom smoothing turns the hand-placed knots into flowing curves.
    var smooth = [Point]()
    for i in 0..<(knots.count - 1) {
      let p0 = knots[max(0, i - 1)]
      let p1 = knots[i]
      let p2 = knots[i + 1]
      let p3 = knots[min(knots.count - 1, i + 2)]
      for step in 0..<8 {
        let t = Double(step) / 8
        let t2 = t * t
        let t3 = t2 * t
        func f(_ a: Double, _ b: Double, _ c: Double, _ d: Double) -> Double {
          0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3)
        }
        smooth.append(Point(f(p0.x, p1.x, p2.x, p3.x), f(p0.y, p1.y, p2.y, p3.y)))
      }
    }
    smooth.append(knots.last!)
    points = smooth
    var cumulative = [0.0]
    for (a, b) in zip(points, points.dropFirst()) {
      cumulative.append(cumulative.last! + a.distance(b))
    }
    lengths = cumulative
  }
  func at(_ distance: Double) -> Point {
    let d = min(length, max(0, distance))
    let i = lengths.firstIndex { $0 >= d } ?? lengths.count - 1
    if i == 0 { return points[0] }
    let a = points[i - 1]
    let b = points[i]
    let t = (d - lengths[i - 1]) / (lengths[i] - lengths[i - 1])
    return Point(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)
  }
  /// Shortest distance from a point to this lane's centreline.
  func gap(_ p: Point) -> Double {
    zip(points, points.dropFirst()).map { a, b in
      let dx = b.x - a.x
      let dy = b.y - a.y
      let t = max(0, min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / (dx * dx + dy * dy)))
      return p.distance(Point(a.x + dx * t, a.y + dy * t))
    }.min()!
  }
}

struct Obstacle {
  enum Kind { case tree, rock, ruin, crystal, mushroom, column }
  let kind: Kind
  let at: Point
  let r: Double
}

/// A circular rise that grants towers extra reach.
struct Rise {
  let at: Point
  let r: Double
}

enum Ground { case open, water, rise, blocked }

struct Layout {
  static let width = 1086.0
  static let height = 1448.0
  static let roadHalf = 44.0
  /// Towers keep their centres this far apart, and this far from road edges and obstacles.
  static let footprint = 38.0
  let paths: [Road]
  /// Flying foes cut straight from each entry to its gate.
  let skies: [Road]
  let water: [[Point]]
  let chasms: [[Point]]
  let rises: [Rise]
  let obstacles: [Obstacle]
  var gates: [Point] { paths.map { $0.points.last! } }
  /// Where each gatehouse stands, a little inside the field.
  var gatehouses: [Point] { paths.map { $0.at($0.length - 110) } }
  var entries: [Point] { paths.map { $0.points.first! } }

  init(
    paths: [[Double]], water: [[Double]] = [], chasms: [[Double]] = [], rises: [[Double]] = [],
    obstacles: [(Obstacle.Kind, Double, Double, Double)]
  ) {
    func poly(_ p: [Double]) -> [Point] {
      stride(from: 0, to: p.count, by: 2).map { Point(p[$0], p[$0 + 1]) }
    }
    self.paths = paths.map(Road.init)
    self.skies = self.paths.map { road in
      let a = road.points.first!, b = road.points.last!
      return Road([a.x, a.y, b.x, b.y])
    }
    self.water = water.map(poly)
    self.chasms = chasms.map(poly)
    self.rises = rises.map { Rise(at: Point($0[0], $0[1]), r: $0[2]) }
    self.obstacles = obstacles.map { Obstacle(kind: $0.0, at: Point($0.1, $0.2), r: $0.3) }
  }

  static func inside(_ p: Point, _ poly: [Point]) -> Bool {
    var hit = false
    var j = poly.count - 1
    for i in poly.indices {
      let a = poly[i]
      let b = poly[j]
      if (a.y > p.y) != (b.y > p.y), p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x {
        hit.toggle()
      }
      j = i
    }
    return hit
  }

  func road(_ p: Point) -> Double { paths.map { $0.gap(p) }.min()! }

  /// What a tower footprint centred here would stand on.
  func ground(_ p: Point) -> Ground {
    let f = Self.footprint
    guard p.x > f, p.x < Self.width - f, p.y > f, p.y < Self.height - f,
      road(p) >= Self.roadHalf + f * 0.7,
      !chasms.contains(where: { Self.inside(p, $0) }),
      !obstacles.contains(where: { $0.at.distance(p) < $0.r + f * 0.6 }),
      !gatehouses.contains(where: { $0.distance(p) < 125 })
    else { return .blocked }
    if water.contains(where: { Self.inside(p, $0) }) { return .water }
    return rises.contains { $0.at.distance(p) < $0.r } ? .rise : .open
  }
}

extension Land {
  var layout: Layout { Self.layouts[index] }
  var terrain: String {
    [
      "Two roads meet above the river, split around the grove and rejoin at the gate. The grove island covers both branches. High ground by the ford adds reach.",
      "One road enters, splits around the ruined abbey and crosses in the courtyard before leaving by two gates. Ember fissures cannot be built on.",
      "Two lanes cross twice in a figure of eight around the underground lake. Frost towers can stand on water.",
    ][index]
  }
  static let layouts: [Layout] = [
    // Thornvale: forked vale with a ford.
    Layout(
      paths: [
        [
          -40, 270, 140, 300, 310, 370, 470, 430, 520, 540, 530, 680, 540, 790, 410, 850, 310, 940,
          310, 1050, 410, 1135, 540, 1185, 545, 1300, 545, 1490,
        ],
        [
          770, -40, 735, 110, 640, 240, 540, 330, 470, 430, 520, 540, 530, 680, 540, 790, 680, 850,
          785, 945, 785, 1055, 675, 1140, 540, 1185, 545, 1300, 545, 1490,
        ],
      ],
      water: [
        [
          0, 590, 180, 615, 360, 600, 560, 640, 780, 625, 1086, 590, 1086, 690, 800, 725, 580, 740,
          380, 705, 190, 720, 0, 700,
        ]
      ],
      rises: [[330, 520, 95], [800, 450, 90], [545, 1000, 70]],
      obstacles: [
        (.tree, 60, 120, 60), (.tree, 170, 80, 50), (.tree, 60, 420, 55), (.tree, 1030, 120, 55),
        (.tree, 950, 260, 50), (.tree, 1020, 860, 60), (.tree, 60, 870, 55), (.tree, 40, 1060, 50),
        (.tree, 1040, 1070, 55), (.tree, 130, 1330, 60), (.tree, 960, 1350, 60), (.tree, 300, 1390, 45),
        (.tree, 800, 1400, 45), (.tree, 560, 930, 34), (.tree, 505, 1075, 30), (.rock, 240, 140, 34),
        (.rock, 900, 560, 32), (.rock, 160, 770, 36), (.rock, 900, 1210, 38), (.rock, 200, 1220, 34),
        (.column, 600, 1080, 22),
      ]),
    // Cinder Abbey: cloister split and courtyard crossing.
    Layout(
      paths: [
        [
          543, -40, 543, 150, 543, 220, 360, 270, 225, 380, 205, 560, 300, 670, 543, 770, 790, 880,
          885, 1040, 820, 1240, 790, 1490,
        ],
        [
          543, -40, 543, 150, 543, 220, 726, 270, 861, 380, 881, 560, 786, 670, 543, 770, 296, 880,
          201, 1040, 266, 1240, 296, 1490,
        ],
      ],
      chasms: [
        [486, 1010, 560, 980, 610, 1060, 640, 1180, 590, 1310, 520, 1330, 470, 1230, 500, 1120],
        [930, 140, 1010, 180, 1000, 260, 950, 230],
      ],
      rises: [[543, 455, 70], [100, 700, 80], [985, 700, 80]],
      obstacles: [
        (.ruin, 425, 330, 50), (.ruin, 660, 330, 50), (.ruin, 420, 590, 45), (.ruin, 665, 590, 45),
        (.column, 543, 330, 22), (.column, 470, 455, 18), (.column, 615, 455, 18),
        (.tree, 60, 90, 60), (.tree, 200, 70, 45), (.tree, 1030, 420, 50), (.tree, 60, 420, 50),
        (.tree, 50, 1100, 55), (.tree, 1040, 1100, 55), (.tree, 120, 1380, 55), (.tree, 960, 1390, 55),
        (.tree, 543, 1420, 50), (.rock, 380, 1000, 34), (.rock, 700, 1000, 34), (.rock, 320, 120, 30),
        (.ruin, 760, 120, 40),
      ]),
    // The Deep Choir: two lanes in a figure of eight around a lake.
    Layout(
      paths: [
        [
          200, -40, 200, 150, 300, 300, 543, 420, 800, 560, 880, 720, 800, 880, 543, 990, 300, 1090,
          255, 1250, 395, 1355, 543, 1395, 543, 1490,
        ],
        [
          886, -40, 886, 150, 786, 300, 543, 420, 286, 560, 206, 720, 286, 880, 543, 990, 786, 1090,
          831, 1250, 691, 1355, 543, 1395, 543, 1490,
        ],
      ],
      water: [
        [
          420, 610, 500, 570, 600, 575, 680, 640, 690, 740, 640, 820, 543, 850, 440, 815, 395, 720,
        ],
        [0, 1180, 90, 1150, 140, 1240, 110, 1330, 0, 1340],
      ],
      rises: [[543, 220, 80], [543, 1200, 75]],
      obstacles: [
        (.crystal, 100, 520, 40), (.crystal, 990, 520, 40), (.crystal, 140, 990, 42),
        (.crystal, 950, 990, 42), (.crystal, 543, 120, 34), (.crystal, 1010, 1230, 40),
        (.mushroom, 60, 120, 50), (.mushroom, 1030, 300, 45), (.mushroom, 40, 760, 40),
        (.mushroom, 1040, 760, 40), (.mushroom, 160, 1420, 50), (.mushroom, 930, 1420, 50),
        (.rock, 400, 160, 30), (.rock, 690, 160, 30), (.rock, 543, 1290, 26),
      ]),
  ]
}
