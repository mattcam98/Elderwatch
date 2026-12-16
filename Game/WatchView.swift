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
    guard let path = Bundle.main.path(forResource: name, ofType: "png"),
      let art = UIImage(contentsOfFile: path)
    else { return Image(systemName: "diamond") }
    cache.setObject(art, forKey: name as NSString)
    return Image(uiImage: art)
  }
  let name: String
  init(_ name: String) { self.name = name }
  var body: some View { Self.image(name).resizable().scaledToFit().accessibilityHidden(true) }
}

struct WatchView: View {
  @ObservedObject var game: Game
  private var b: Battle { game.run.battle }
  private var p: Profile { game.run.profile }
  private var selected: Fort? { game.site.flatMap { b.forts[$0] } }
  private var info: String {
    if !game.note.isEmpty { return game.note }
    if let t = game.pick { return t.hint + "  •  Tap +" }
    if let f = selected {
      if f.branch != 0 && f.mastered != true { return f.kind.signature.perk }
      return f.kind.name + "  •  " + f.kind.hint
    }
    if game.site != nil { return "Choose a tower to build here" }
    if b.forts.isEmpty { return "Tap a + site, then choose a tower" }
    if b.phase == .ready && b.wave == 0 && b.gold >= 45 {
      return "Build another tower or start the wave"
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
            if b.phase == .ready && !b.forts.isEmpty && game.site == nil && game.pick == nil {
              Art(b.incoming.rawValue).frame(width: 22, height: 20)
            }
            Text(info).lineLimit(1).minimumScaleFactor(0.72)
              .font(.system(size: 14, weight: .semibold, design: .rounded))
              .foregroundStyle(Color.paper)
          }.frame(height: 20)
          Group {
            if let i = game.site, let fort = selected { management(i, fort) } else { shop(compact) }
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
      if let page = game.page {
        Panels(game: game, page: page)
      }
    }
    .background(Color.ink.ignoresSafeArea())
    .buttonStyle(.plain)
    .dynamicTypeSize(...DynamicTypeSize.large)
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
          Text(b.mission.vigil ? "VIGIL  •  \(b.next)" : "WAVE  \(b.next) / \(b.mission.waves)")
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
      Battlefield(field: game.field, paused: !game.active, fps: game.fps)
        .allowsHitTesting(false)
      ForEach(b.road.sites.indices, id: \.self) { i in
        let pos = b.road.sites[i]
        let fort = b.forts[i]
        Button {
          game.select(i)
        } label: {
          Color.clear.frame(
            width: max(46, area.size.width * 0.15), height: max(46, area.size.height * 0.12)
          )
          .contentShape(Rectangle())
        }
        .accessibilityIdentifier("site-\(i)")
        .accessibilityLabel("Site \(i+1), \(fort?.kind.name ?? "empty")")
        .position(
          x: pos.x / 1086 * area.size.width,
          y: (pos.y - (fort == nil ? 8 : 38)) / 1448 * area.size.height)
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

  func management(_ i: Int, _ f: Fort) -> some View {
    HStack(spacing: 6) {
      if f.branch == 0 {
        forBranch("Reach", "↗ 38%", i, 1)
        forBranch("Haste", "+47%", i, 2)
      } else if f.mastered != true {
        let sig = f.kind.signature
        Button {
          if b.gold < Tower.signatureCost {
            game.tell("Need \(Tower.signatureCost) gold for \(sig.name)")
            return
          }
          game.run.battle.master(i)
          game.feedback("confirmation_001", haptic: true)
          game.changed()
        } label: {
          VStack(spacing: 2) {
            Text(sig.name).foregroundStyle(Color.epic)
            Text(sig.short).foregroundStyle(Color.mist)
            HStack(spacing: 2) {
              Art("coin").frame(width: 16)
              Text("\(Tower.signatureCost)").foregroundStyle(Color.gold)
            }.frame(height: 18)
          }.frame(maxWidth: .infinity, maxHeight: .infinity).plaque()
        }.accessibilityLabel(
          "\(sig.name), \(Tower.signatureCost) gold. \(sig.perk)")
      } else {
        VStack {
          Art(f.kind.rawValue).frame(height: 39)
          Text((f.branch == 1 ? "Reach" : "Haste") + " • " + f.kind.signature.name)
        }.frame(maxWidth: .infinity)
      }
      if f.kind != .sun {
        Button {
          game.run.battle.forts[i]?.strong.toggle()
          game.changed()
        } label: {
          VStack {
            Text("Aim")
            Text(f.strong ? "Strong" : "First").foregroundStyle(Color.gold)
          }
          .frame(maxWidth: .infinity, maxHeight: .infinity).plaque()
        }
      }
      Button {
        game.run.battle.sell(i, p)
        game.select(nil)
        game.changed()
      } label: {
        VStack {
          Text("Sell")
          Text("+\(b.refund(f, p))").foregroundStyle(Color.gold)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity).plaque()
      }
      Button {
        game.select(nil)
      } label: {
        Image(systemName: "xmark").frame(width: 44, height: 56).plaque()
      }.accessibilityLabel("Close tower")
    }.font(.system(size: 13, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
  }
  func forBranch(_ title: String, _ perk: String, _ i: Int, _ branch: Int) -> some View {
    Button {
      if b.gold < 50 {
        game.tell("Need 50 gold to specialise")
        return
      }
      game.run.battle.specialize(i, branch)
      game.feedback("confirmation_001")
      game.changed()
    } label: {
      VStack(spacing: 2) {
        Text(title)
        Text(perk).foregroundStyle(Color.mist)
        HStack(spacing: 2) {
          Art("coin").frame(width: 16)
          Text("50").foregroundStyle(Color.gold)
        }
        .frame(height: 18)
      }.frame(maxWidth: .infinity, maxHeight: .infinity).plaque()
    }
  }

  var actions: some View {
    HStack(spacing: 8) {
      Button {
        game.cast()
      } label: {
        HStack(spacing: 3) {
          Art(p.hero.rawValue).frame(width: 42, height: 45)
          Text(b.cooldown > 0 && b.phase == .fighting ? "\(Int(ceil(b.cooldown)))s" : p.hero.spell)
            .font(.system(size: 14, weight: .bold, design: .serif))
        }.padding(.horizontal, 5).frame(minWidth: 112, minHeight: 46).plaque(
          b.cooldown <= 0 && b.phase == .fighting)
      }
      if b.phase == .fighting {
        Button {
          game.show(.options)
        } label: {
          HStack {
            Art(b.incoming.rawValue).frame(width: 31, height: 32)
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
