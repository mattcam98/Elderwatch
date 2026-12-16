import SpriteKit
import SwiftUI

extension Color {
  static let ink = Color(red: 0.045, green: 0.068, blue: 0.105)
  static let slate = Color(red: 0.115, green: 0.165, blue: 0.216)
  static let brass = Color(red: 0.72, green: 0.49, blue: 0.23)
  static let gold = Color(red: 1, green: 0.83, blue: 0.49)
  static let paper = Color(red: 1, green: 0.946, blue: 0.82)
  static let mist = Color(red: 0.73, green: 0.8, blue: 0.84)
  static let epic = Color(red: 0.78, green: 0.56, blue: 1)
}
extension View {
  func plaque(_ selected: Bool = false, radius: CGFloat = 11) -> some View {
    let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
    return background(
      LinearGradient(
        colors: selected ? [Color(red: 0.12, green: 0.40, blue: 0.34), .slate] : [.slate, .ink],
        startPoint: .top, endPoint: .bottom), in: shape
    )
    .overlay(
      shape.stroke(selected ? Color.gold : Color.brass.opacity(0.7), lineWidth: selected ? 2 : 1))
  }
  func primaryStyle() -> some View {
    self.font(.system(size: 18, weight: .bold, design: .serif))
      .foregroundStyle(Color.ink)
      .lineLimit(1).minimumScaleFactor(0.75)
      .frame(maxWidth: .infinity, minHeight: 46)
      .background(
        LinearGradient(colors: [.paper, .gold, .brass], startPoint: .top, endPoint: .bottom),
        in: .rect(cornerRadius: 11)
      )
      .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.gold))
  }
}

private struct Battlefield: UIViewRepresentable {
  let field: Field
  let paused: Bool
  let fps: Int
  func makeUIView(context: Context) -> SKView {
    let view = SKView()
    // Every node sets an explicit depth, so SpriteKit may batch draws freely.
    view.ignoresSiblingOrder = true
    view.presentScene(field)
    return view
  }
  func updateUIView(_ uiView: SKView, context: Context) {
    uiView.preferredFramesPerSecond = fps
    uiView.isPaused = paused
  }
}

struct Art: View {
  private static let cache = NSCache<NSString, UIImage>()
  static func image(_ name: String) -> Image {
    if let found = cache.object(forKey: name as NSString) { return Image(uiImage: found) }
    if ["bronze", "herbalist", "wings"].contains(name) {
      let art = Field.emblemImage(name)
      cache.setObject(art, forKey: name as NSString)
      return Image(uiImage: art)
    }
    guard let path = Bundle.main.path(forResource: name, ofType: "png"),
      let art = UIImage(contentsOfFile: path)
    else { return Image(systemName: "diamond") }
    cache.setObject(art, forKey: name as NSString)
    return Image(uiImage: art)
  }
  /// Small paintings of each map for the Atlas, rendered once.
  static func map(_ land: Land) -> Image {
    let key = "map-" + land.rawValue as NSString
    if let found = cache.object(forKey: key) { return Image(uiImage: found) }
    guard let cg = Painter.paint(land, scale: 0.14) else { return Image(systemName: "map") }
    let image = UIImage(cgImage: cg)
    cache.setObject(image, forKey: key)
    return Image(uiImage: image)
  }
  let name: String
  init(_ name: String) { self.name = name }
  var body: some View { Self.image(name).resizable().scaledToFit().accessibilityHidden(true) }
}

struct WatchView: View {
  @ObservedObject var game: Game
  private var b: Battle { game.run.battle }
  private var p: Profile { game.run.profile }
  private var selected: Fort? {
    game.selected.flatMap { b.forts.indices.contains($0) ? b.forts[$0] : nil }
  }
  private var info: String {
    if !game.note.isEmpty { return game.note }
    if let t = game.pick { return t.hint + "  •  Tap or drag on open ground" }
    if let (i, path) = game.armed, b.forts.indices.contains(i), let u = b.forts[i].next(path) {
      return u.name + " • " + u.perk
    }
    if b.forts.isEmpty { return "Choose a tower, then tap open ground" }
    if b.phase == .ready && b.wave == 0 && b.gold >= 45 {
      return "Build, upgrade or start the wave"
    }
    return b.preview
  }

  var body: some View {
    GeometryReader { geo in
      let compact = geo.size.height < 740
      let deck: CGFloat = compact ? 68 : 82
      VStack(spacing: 0) {
        header(compact)
        field
        VStack(spacing: 6) {
          HStack(spacing: 6) {
            if b.phase == .ready && !b.forts.isEmpty && game.selected == nil && game.pick == nil {
              Art(b.incoming.art).frame(width: 22, height: 20)
            }
            if let fort = selected, game.armed == nil, game.note.isEmpty {
              attackStats(fort)
            } else {
              Text(info).lineLimit(1).minimumScaleFactor(0.72)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.paper)
            }
          }.frame(height: 20)
          Group {
            if let i = game.selected, let fort = selected { management(i, fort) } else { shop(compact) }
          }.frame(height: deck)
          actions
          nav
        }
        .padding(.horizontal, 12)
        .padding(.top, 5).padding(.bottom, 3)
        .background(
          LinearGradient(
            colors: [Color.slate, Color.ink, Color.ink], startPoint: .top, endPoint: .bottom))
      }
      .foregroundStyle(Color.paper)
      .allowsHitTesting(game.page == nil)
      .accessibilityHidden(game.page != nil)
      .dynamicTypeSize(...DynamicTypeSize.large)
      if let page = game.page {
        Panels(game: game, page: page)
      }
    }
    .background(Color.ink.ignoresSafeArea())
    .buttonStyle(.plain)
    .onReceive(NotificationCenter.default.publisher(for: UIAccessibility.reduceMotionStatusDidChangeNotification)) { _ in
      game.field.loadMap()
      game.refresh()
    }
  }

  func header(_ compact: Bool) -> some View {
    HStack(spacing: 6) {
      Button {
        game.show(.atlas)
      } label: {
        VStack(alignment: .leading, spacing: 2) {
          HStack(spacing: 6) {
            Text(b.mission.place).font(.system(size: 22, weight: .bold, design: .serif))
            Image(systemName: "chevron.down").font(.caption.bold()).foregroundStyle(Color.gold)
          }
          Text(b.mission.hard ? "HEROIC  •  \(b.next) / \(b.mission.waves)" : b.mission.vigil ? "VIGIL  •  \(b.next)" : "WAVE  \(b.next) / \(b.mission.waves)")
            .font(.system(size: 11, weight: .heavy)).tracking(1.4)
            .foregroundStyle(Color.gold)
        }.frame(maxWidth: .infinity, alignment: .leading).frame(minHeight: 44)
      }
      HStack(spacing: 4) {
        Image(systemName: "heart.fill").foregroundStyle(.red)
        Text("\(b.lives)")
        Art("coin").frame(width: 23, height: 23).padding(.leading, 4)
        Text("\(b.gold)").foregroundStyle(Color.gold)
      }.font(.system(size: 17, weight: .bold, design: .rounded)).monospacedDigit()
        .accessibilityElement(children: .ignore).accessibilityLabel(
          "\(b.lives) health, \(b.gold) gold")
      Button {
        game.speed = game.speed == 1 ? 2 : 1
        game.feedback()
        game.refresh()
      } label: {
        Text("\(game.speed)×").font(.headline.bold()).frame(width: 42, height: 42).plaque(
          game.speed == 2)
      }.accessibilityLabel("Speed \(game.speed) times")
      Button {
        game.show(.options)
      } label: {
        Image(systemName: "pause.fill").frame(width: 42, height: 42).plaque()
      }.accessibilityLabel("Pause and settings")
    }.lineLimit(1).minimumScaleFactor(0.65)
      .padding(.horizontal, 12).padding(.vertical, compact ? 3 : 7)
  }

  var field: some View {
    GeometryReader { area in
      let sx = area.size.width / Layout.width
      let sy = area.size.height / Layout.height
      let map = { (p: CGPoint) in Point(p.x / sx, p.y / sy) }
      Battlefield(field: game.field, paused: !game.active, fps: game.fps)
        .allowsHitTesting(false)
      Color.clear.contentShape(Rectangle())
        .gesture(
          DragGesture(minimumDistance: 0)
            .onChanged { v in
              game.touch(
                map(v.location), dragging: hypot(v.translation.width, v.translation.height) > 12,
                ended: false)
            }
            .onEnded { v in
              game.touch(
                map(v.location), dragging: hypot(v.translation.width, v.translation.height) > 12,
                ended: true)
            }
        )
        .accessibilityIdentifier("field")
        .accessibilityLabel(game.pick.map { "Battlefield, tap to build \($0.name)" } ?? "Battlefield")
      // Invisible handles let VoiceOver and tests select towers. While placing, touches reach the field.
      ForEach(b.forts.indices, id: \.self) { i in
        let f = b.forts[i]
        Button {
          game.select(i)
        } label: {
          Color.clear.frame(width: max(40, 80 * sx), height: max(40, 100 * sy))
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier("tower-\(i)")
        .accessibilityLabel("\(f.kind.name), ranks \(f.ranks[0]) and \(f.ranks[1])")
        .position(x: f.at.x * sx, y: (f.at.y - 30) * sy)
        .allowsHitTesting(game.pick == nil)
      }
    }
    .clipped()
    .overlay(alignment: .top) { Rectangle().fill(Color.brass).frame(height: 2) }
    .overlay(alignment: .bottom) { Rectangle().fill(Color.brass).frame(height: 2) }
    .layoutPriority(-1)
  }

  func shop(_ compact: Bool) -> some View {
    HStack(spacing: 7) {
      ForEach(Tower.allCases, id: \.self) { t in
        let open = p.has(t)
        Button {
          game.choose(t)
        } label: {
          VStack(spacing: 0) {
            Art(t.rawValue).frame(height: compact ? 34 : 45).opacity(open ? 1 : 0.4)
            Text(t.name).font(.system(size: 12, weight: .bold, design: .serif))
            HStack(spacing: 3) {
              if open {
                Art("coin").frame(width: 14, height: 14)
                Text("\(t.cost)").foregroundStyle(b.gold >= t.cost ? Color.gold : .red)
              } else {
                Image(systemName: "lock.fill").foregroundStyle(Color.mist)
              }
            }.font(.system(size: 12, weight: .bold)).frame(height: 15)
          }.frame(maxWidth: .infinity, maxHeight: .infinity).plaque(game.pick == t)
        }.accessibilityIdentifier(t.rawValue).accessibilityLabel(
          open ? "\(t.name), \(t.cost) gold. \(t.hint)" : "\(t.name), locked")
      }
    }
  }

  private func attackStats(_ fort: Fort) -> some View {
    let guaranteed = fort.deadshotReady
    let hit = guaranteed ? 100 : fort.kind.hitChance
    let crit = guaranteed ? 100 : fort.critChance
    let power = guaranteed ? Int(AttackResult.deadshot.multiplier * 100) : AttackResult.criticalPercent
    return HStack(spacing: 10) {
      Text(fort.kind.name).foregroundStyle(Color.paper)
      Label("\(hit)% hit", systemImage: "scope").foregroundStyle(Color.mist)
      Label("\(crit)% crit", systemImage: "sparkle").foregroundStyle(Color.gold)
      Text("\(power)% dmg").foregroundStyle(Color.gold)
    }
    .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
    .lineLimit(1).minimumScaleFactor(0.8)
    .accessibilityElement(children: .ignore)
    .accessibilityIdentifier("attack-stats")
    .accessibilityLabel("\(fort.kind.name), \(hit)% hit chance, \(crit)% critical chance on hit, \(power)% critical damage")
  }

  func management(_ i: Int, _ f: Fort) -> some View {
    HStack(spacing: 6) {
      ForEach(0..<2, id: \.self) { path in pathButton(i, f, path) }
      if f.kind.aims {
        Button {
          let next = (f.aim.rawValue + 1) % Aim.allCases.count
          game.run.battle.forts[i].aim = Aim(rawValue: next)!
          game.feedback()
          game.changed()
        } label: {
          VStack(spacing: 2) {
            Text("Aim")
            Text(f.aim.name).foregroundStyle(Color.gold)
          }
          .frame(width: 58).frame(maxHeight: .infinity).plaque()
        }.accessibilityLabel("Aim \(f.aim.name)")
      }
      Button {
        game.sell(i)
      } label: {
        VStack(spacing: 2) {
          Text("Sell")
          Text("+\(b.refund(f, p))").foregroundStyle(Color.gold)
        }
        .frame(width: 58).frame(maxHeight: .infinity).plaque()
      }
      Button {
        game.select(nil)
      } label: {
        Image(systemName: "xmark").frame(width: 40).frame(maxHeight: .infinity).plaque()
      }.accessibilityLabel("Close tower")
    }.font(.system(size: 13, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
  }
  func pathButton(_ i: Int, _ f: Fort, _ path: Int) -> some View {
    let next = f.next(path)
    let armed = game.armed?.0 == i && game.armed?.1 == path
    let colour = path == 0 ? Color.gold : Color.teal
    return Button {
      game.upgrade(i, path)
    } label: {
      VStack(spacing: 3) {
        HStack(spacing: 3) {
          ForEach(0..<3, id: \.self) { r in
            Image(systemName: r < f.ranks[path] ? "diamond.fill" : "diamond")
              .font(.system(size: 8)).foregroundStyle(colour)
          }
        }
        Text(next?.name ?? (f.ranks[path] == 3 ? f.kind.upgrades[path][2].name : "Locked"))
          .foregroundStyle(next == nil ? Color.mist : Color.paper)
        if let next {
          HStack(spacing: 2) {
            Art("coin").frame(width: 14)
            Text(armed ? "Buy \(next.cost)" : "\(next.cost)")
              .foregroundStyle(b.gold >= next.cost ? Color.gold : .red)
          }.frame(height: 16)
        } else {
          Text(f.ranks[path] == 3 ? "Mastered" : f.kind.pathNames[path])
            .foregroundStyle(Color.mist).frame(height: 16)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity).plaque(armed)
    }
    .accessibilityIdentifier("path-\(path)")
    .accessibilityLabel(
      next.map {
        "\(f.kind.pathNames[path]) rank \(f.ranks[path] + 1), \($0.name), \($0.cost) gold. \($0.perk)"
      } ?? "\(f.kind.pathNames[path]) complete")
    .allowsHitTesting(next != nil)
  }

  var actions: some View {
    HStack(spacing: 8) {
      Button {
        game.cast()
      } label: {
        HStack(spacing: 3) {
          Art(p.hero.rawValue).frame(width: 42, height: 45)
          Text(b.silenced && b.phase == .fighting ? "Silenced" : b.cooldown > 0 && b.phase == .fighting ? "\(Int(ceil(b.cooldown)))s" : p.hero.spell)
            .font(.system(size: 14, weight: .bold, design: .serif))
        }.padding(.horizontal, 5).frame(minWidth: 112, minHeight: 46).plaque(
          !b.silenced && b.cooldown <= 0 && b.phase == .fighting)
      }.disabled(b.silenced && b.phase == .fighting)
      if b.phase == .fighting {
        Button {
          game.show(.options)
        } label: {
          HStack {
            Art(b.incoming.art).frame(width: 31, height: 32)
            Text("\(b.pending.count+b.units.count) left").monospacedDigit().bold()
          }.frame(maxWidth: .infinity, minHeight: 46).plaque()
        }
      } else {
        Button {
          game.start()
        } label: {
          HStack(spacing: 6) {
            Image(systemName: "play.fill").font(.callout)
            Text(p.auto && b.wave > 0 ? "Start in \(Int(ceil(b.rest)))s" : "Start wave \(b.next)")
          }.primaryStyle()
        }
      }
      Button {
        game.run.profile.auto.toggle()
        game.feedback()
        game.changed()
      } label: {
        VStack(spacing: 2) {
          Image(systemName: "arrow.triangle.2.circlepath")
          Text(p.auto ? "Auto on" : "Auto").font(.caption2.bold())
        }.frame(width: 59, height: 46).plaque(p.auto)
      }.accessibilityLabel("Automatic waves \(p.auto ? "on" : "off")")
    }.lineLimit(1).minimumScaleFactor(0.7)
  }
  var nav: some View {
    HStack(spacing: 0) {
      tab(.atlas, "map.fill", "Atlas")
      tab(.guild, "person.2.fill", "Heroes")
      tab(.forge, "hammer.fill", "Forge")
      tab(.runes, "seal.fill", "Runes")
        .overlay(alignment: .topTrailing) {
          // A free socket and an unsocketed rune that would fit it.
          if p.book.sockets.count < p.sockets
            && p.book.runes.contains(where: { p.rune($0.tower) == nil && p.has($0.tower) })
          {
            Circle().fill(Color.legend).frame(width: 8).padding(.trailing, 18)
          }
        }
      tab(.journal, "book.closed.fill", "Quests")
        .overlay(alignment: .topTrailing) {
          if Quest.allCases.contains(where: { $0.met(p) && !p.claimed.contains($0) }) {
            Circle().fill(Color.gold).frame(width: 8).padding(.trailing, 22)
          }
        }
    }
  }
  func tab(_ page: Page, _ icon: String, _ title: String) -> some View {
    Button {
      game.show(page)
    } label: {
      VStack(spacing: 3) {
        Image(systemName: icon).font(.system(size: 18)).foregroundStyle(Color.gold)
        Text(title).font(.system(size: 12, weight: .medium))
      }.frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
    }
  }
}
