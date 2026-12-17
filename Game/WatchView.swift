import ImageIO
import SpriteKit
import SwiftUI

private struct Battlefield: UIViewRepresentable {
  let field: Field
  let paused: Bool
  let fps: Int
  let aspect: CGFloat
  func makeUIView(context: Context) -> SKView {
    let view = SKView()
    // Every node sets an explicit depth, so SpriteKit may batch draws freely.
    view.ignoresSiblingOrder = true
    #if DEBUG
      // -draws overlays SpriteKit's draw, node and frame counters for batching checks.
      if ProcessInfo.processInfo.arguments.contains("-draws") {
        view.showsDrawCount = true
        view.showsNodeCount = true
        view.showsFPS = true
      }
    #endif
    field.fit(aspect: aspect)
    view.presentScene(field)
    return view
  }
  func updateUIView(_ uiView: SKView, context: Context) {
    // SwiftUI refreshes the HUD several times a second; touch the view only when something changed.
    if uiView.preferredFramesPerSecond != fps { uiView.preferredFramesPerSecond = fps }
    if uiView.isPaused != paused { uiView.isPaused = paused }
    field.fit(aspect: aspect)
  }
}

struct Art: View {
  private static let cache = NSCache<NSString, UIImage>()
  static func image(_ name: String) -> Image {
    if let found = cache.object(forKey: name as NSString) { return Image(uiImage: found) }
    if name == "wings" {
      let art = Field.emblemImage(name)
      cache.setObject(art, forKey: name as NSString)
      return Image(uiImage: art)
    }
    guard let path = Bundle.main.path(forResource: name, ofType: "png"),
      let art = UIImage(contentsOfFile: path)
    else {
      assertionFailure("Missing artwork " + name)
      return Image(systemName: "diamond")
    }
    cache.setObject(art, forKey: name as NSString)
    return Image(uiImage: art)
  }
  /// Small paintings of each map for the Atlas, rendered once.
  static func map(_ land: Land) -> Image {
    let key = "map-" + land.rawValue as NSString
    if let found = cache.object(forKey: key) { return Image(uiImage: found) }
    let image: UIImage
    if let url = Bundle.main.url(forResource: "land-" + land.rawValue, withExtension: "jpg"),
      let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let thumb = CGImageSourceCreateThumbnailAtIndex(source, 0, [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceThumbnailMaxPixelSize: 200,
        kCGImageSourceCreateThumbnailWithTransform: true,
      ] as CFDictionary)
    {
      // The Atlas shows 40 pt tiles; decode a small thumbnail instead of three full bakes.
      image = UIImage(cgImage: thumb)
    } else {
      guard let cg = Painter.paint(land, scale: 0.14) else { return Image(systemName: "map") }
      image = UIImage(cgImage: cg)
    }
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
  private var showingDiscovery: Bool {
    game.isAnnouncement && game.pick == nil && selected == nil
  }
  private var info: String {
    if !game.note.isEmpty && !game.isAnnouncement { return game.note }
    if let t = game.pick { return t.hint + " Tap to build." }
    if let (i, path) = game.armed, b.forts.indices.contains(i) {
      let f = b.forts[i]
      if let next = f.next(path) {
        return f.locks(path) ? next.perk + " Caps \(f.kind.pathNames[1 - path]) at rank 1." : next.perk
      }
      return f.has(path, 3) ? f.kind.upgrades[path][2].perk : "Only one path can go past rank 1"
    }
    if showingDiscovery { return game.note }
    if b.betweenPacks {
      let next = b.pending.first == .boss ? "Boss" : "Next pack"
      return "\(next) in \(max(1, Int(ceil(b.spawnIn))))s • Tap a tower to upgrade"
    }
    if b.forts.isEmpty { return "Choose a tower, then tap open ground" }
    if b.phase == .ready && b.wave == 0 && b.gold >= 45 {
      return "Tap a tower to upgrade it"
    }
    return b.preview
  }

  var body: some View {
    GeometryReader { geo in
      let compact = geo.size.height < 740
      let deck: CGFloat = compact ? 68 : 82
      let tabPage = game.page.map(\.isTab) ?? false
      VStack(spacing: 0) {
        ZStack {
          battle(compact, deck: deck)
          // Tab pages cover the battle and deck but leave the tab bar in place.
          // Only opening or closing the tab layer fades; tab to tab swaps at once, since a
          // crossfade between two opaque pages lets the battle show through at the midpoint.
          if let page = game.page, page.isTab {
            ZStack { Panels(game: game, page: page).id(page).transition(.identity) }
              .transition(game.reducedMotion ? .identity : .opacity)
          }
        }
        nav
          .padding(.horizontal, 8).padding(.top, 2).padding(.bottom, 1)
          .background(Color.ink)
          .overlay(alignment: .top) { Rule() }
          .allowsHitTesting(game.page == nil || tabPage)
          .accessibilityHidden(game.page != nil && !tabPage)
          .dynamicTypeSize(...DynamicTypeSize.large)
      }
      .font(.hud)
      .foregroundStyle(Color.paper)
      if let page = game.page, !page.isTab {
        Panels(game: game, page: page).id(page)
      }
    }
    .background(Color.ink.ignoresSafeArea())
    .buttonStyle(.plain)
    .animation(game.reducedMotion ? nil : .easeOut(duration: 0.14), value: game.page)
    .onReceive(NotificationCenter.default.publisher(for: UIAccessibility.reduceMotionStatusDidChangeNotification)) { _ in
      game.field.loadMap()
      game.refresh()
    }
  }

  func battle(_ compact: Bool, deck: CGFloat) -> some View {
      VStack(spacing: 0) {
        header(compact)
        field
        VStack(spacing: 6) {
          HStack(spacing: 6) {
            if b.phase == .ready && !b.forts.isEmpty && game.selected == nil && game.pick == nil && game.note.isEmpty {
              Art(b.incoming.art).frame(width: 22, height: 20)
            }
            if let fort = selected, game.armed == nil, game.note.isEmpty || game.isAnnouncement {
              attackStats(fort)
            } else {
              if showingDiscovery { Mark("level", 17) }
              Text(info).lineLimit(1).minimumScaleFactor(0.72).font(.hud)
                .foregroundStyle(showingDiscovery ? Color.gold : Color.paper)
                .id(info)
                .transition(game.reducedMotion ? .identity : .opacity)
            }
          }.frame(height: 20)
          .animation(game.reducedMotion ? nil : .easeOut(duration: 0.16), value: showingDiscovery)
          Group {
            if let i = game.selected, let fort = selected { management(i, fort) } else { shop(compact) }
          }.frame(height: deck)
          actions
        }
        .padding(.horizontal, 12)
        .padding(.top, 5).padding(.bottom, 8)
        .background(Color.ink)
      }
      .allowsHitTesting(game.page == nil)
      .accessibilityHidden(game.page != nil)
      .dynamicTypeSize(...DynamicTypeSize.large)
  }

  func header(_ compact: Bool) -> some View {
    HStack(spacing: 6) {
      Button {
        game.show(.atlas)
      } label: {
        VStack(alignment: .leading, spacing: 2) {
          HStack(spacing: 6) {
            Text(b.mission.place).font(.watchTitle).tracking(0.4)
            Mark("down", 12)
          }
          HStack(spacing: 6) {
            Text(b.mission.hard ? "HEROIC  •  \(b.next) / \(b.mission.waves)" : b.mission.sandbox ? "TRAINING  •  \(b.next)" : b.mission.vigil ? "VIGIL  •  \(b.next)" : "WAVE  \(b.next) / \(b.mission.waves)")
              .tracking(1.4)
            if let gold = game.income {
              Text("+\(gold) gold").foregroundStyle(Color.seaGlass)
            } else if let found = b.found, let best = found.map(\.rarity).max() {
              // Gear found this watch, in the colour of the best piece. It is kept even if the gate falls.
              Text("\(found.count) found").foregroundStyle(best.colour)
                .accessibilityLabel("\(found.count) gear found")
            }
          }.font(.tag).foregroundStyle(Color.brass)
        }.frame(maxWidth: .infinity, alignment: .leading).frame(minHeight: 44)
      }
      HStack(spacing: 4) {
        Mark("heart", 21)
        Text("\(b.lives)")
        Mark("coin", 21).padding(.leading, 4)
        Text("\(b.gold)").foregroundStyle(Color.gold)
      }.font(.counter)
        .accessibilityElement(children: .ignore).accessibilityLabel(
          "\(b.lives) health, \(b.gold) gold")
      Button {
        game.speed = game.speed == 1 ? 2 : 1
        game.feedback()
        game.refresh()
      } label: {
        Text("\(game.speed)×").font(.counter).frame(width: 44, height: 44).plaque(
          game.speed == 2)
      }.accessibilityLabel("Speed \(game.speed) times")
      Button {
        game.show(.options)
      } label: {
        Mark("pause", 21).frame(width: 44, height: 44).plaque()
      }.accessibilityLabel("Pause and settings")
    }.lineLimit(1).minimumScaleFactor(0.65)
      .padding(.horizontal, 12).padding(.vertical, compact ? 3 : 7)
  }

  var field: some View {
    GeometryReader { area in
      // One scale for both axes; the board is centred and any spare edge shows mirrored land.
      let aspect = area.size.width / max(1, area.size.height)
      let board = Layout.width / Layout.height
      let ratio = min(board * 1.4, max(board / 1.4, aspect))
      let wide = ratio >= board
      let scene = wide
        ? CGSize(width: Layout.height * ratio, height: Layout.height)
        : CGSize(width: Layout.width, height: Layout.width / ratio)
      let sx = area.size.width / scene.width
      let sy = area.size.height / scene.height
      let ox = (scene.width - Layout.width) / 2, oy = (scene.height - Layout.height) / 2
      let map = { (p: CGPoint) in Point(p.x / sx - ox, p.y / sy - oy) }
      Battlefield(field: game.field, paused: !game.active, fps: game.fps, aspect: aspect)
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
        .position(x: (f.at.x + ox) * sx, y: (f.at.y + oy - 30) * sy)
        .allowsHitTesting(game.pick == nil)
      }
    }
    .clipped()
    .overlay(alignment: .top) { Rule() }
    .overlay(alignment: .bottom) { Rule() }
    .layoutPriority(-1)
  }

  /// The roster, then the next towers still locked, so the shop always shows five.
  private var stock: [Tower] {
    let deck = p.deck
    return deck + Tower.allCases.filter { !p.has($0) }.prefix(max(0, Profile.rosterSize - deck.count))
  }

  func shop(_ compact: Bool) -> some View {
    HStack(spacing: 7) {
      ForEach(stock, id: \.self) { t in
        let open = p.has(t)
        Button {
          game.choose(t)
        } label: {
          VStack(spacing: 0) {
            Art(t.rawValue).frame(height: compact ? 32 : 44)
              .opacity(open ? 1 : 0.4).saturation(open ? 1 : 0)
            Text(t.name).font(.towerName).lineLimit(1).minimumScaleFactor(0.8)
              .foregroundStyle(open ? Color.paper : Color.mist)
            HStack(spacing: 3) {
              if open {
                Mark("coin", 13)
                Text("\(t.cost)").foregroundStyle(b.gold >= t.cost ? Color.gold : .emberRed)
              } else {
                Mark("lock", 13)
              }
            }.font(.hud).frame(height: 15)
          }.frame(maxWidth: .infinity, maxHeight: .infinity).plaque(game.pick == t)
        }.accessibilityIdentifier(t.rawValue).accessibilityLabel(
          open ? "\(t.name), \(t.cost) gold. \(t.hint)" : "\(t.name), locked")
      }
    }
  }

  private func attackStats(_ fort: Fort) -> some View {
    let guaranteed = fort.deadshotReady
    let hit = guaranteed ? 100 : fort.kind.hitChance
    // Gear Precision and the full Huntsman set add to every attack, as in Battle.advance.
    let hunt = p.pieces(.huntsman) >= 3 && (fort.kind == .archer || fort.kind == .ballista) ? 5 : 0
    let crit = guaranteed ? 100 : fort.critChance + p.stat(.precision) + hunt
    let power = guaranteed ? Int(AttackResult.deadshot.multiplier * 100) : AttackResult.criticalPercent
    return HStack(spacing: 10) {
      Text(fort.kind.name).font(.towerName).foregroundStyle(Color.paper)
      HStack(spacing: 3) { Mark("target", 14); Text("\(hit)% hit") }.foregroundStyle(Color.mist)
      HStack(spacing: 3) { Mark("crit", 15); Text("\(crit)% crit") }.foregroundStyle(Color.gold)
      Text("\(power)% dmg").foregroundStyle(Color.gold)
    }
    .font(.hud.monospacedDigit())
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
        Mark("close").frame(width: 44).frame(maxHeight: .infinity).plaque()
      }.accessibilityLabel("Close tower")
    }.font(.hud).lineLimit(1).minimumScaleFactor(0.7)
  }
  func pathButton(_ i: Int, _ f: Fort, _ path: Int) -> some View {
    let next = f.next(path)
    let armed = game.armed?.0 == i && game.armed?.1 == path
    let mastered = f.has(path, 3)
    let colour = path == 0 ? Color.gold : Color.seaGlass
    return Button {
      game.upgrade(i, path)
    } label: {
      VStack(spacing: 1) {
        Text(f.kind.pathNames[path]).font(.tag).foregroundStyle(colour)
        HStack(spacing: 3) {
          ForEach(0..<3, id: \.self) { r in
            Rectangle().fill(r < f.ranks[path] ? colour : Color.slate)
              .overlay(Rectangle().stroke(colour, lineWidth: 1)).frame(width: 6, height: 6)
              .rotationEffect(.degrees(45)).padding(1)
          }
        }
        Text(next?.name ?? f.kind.upgrades[path][max(0, f.ranks[path] - 1)].name)
          .foregroundStyle(next == nil && !mastered ? Color.mist : Color.paper)
        if let next {
          HStack(spacing: 2) {
            Mark("coin", 14)
            Text(armed ? "Buy \(next.cost)" : "\(next.cost)")
              .foregroundStyle(b.gold >= next.cost ? Color.gold : .emberRed)
          }.frame(height: 16)
        } else {
          Text(mastered ? "Mastered" : "Locked")
            .foregroundStyle(mastered ? colour : Color.mist).frame(height: 16)
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity).plaque(armed)
    }
    .accessibilityIdentifier("path-\(path)")
    .accessibilityLabel(
      next.map {
        "\(f.kind.pathNames[path]) rank \(f.ranks[path] + 1), \($0.name), \($0.cost) gold. \($0.perk)"
      } ?? "\(f.kind.pathNames[path]), rank \(f.ranks[path]), \(f.ranks[path] == 3 ? "mastered" : "locked")")
    .accessibilityHint(next != nil ? (armed ? "Buy upgrade" : "Preview upgrade") : mastered ? "Show ability" : "Explain path limit")
    .buttonStyle(PanelButton())
  }

  var actions: some View {
    HStack(spacing: 8) {
      Button {
        game.cast()
      } label: {
        HStack(spacing: 3) {
          Art(p.face.rawValue).frame(width: 42, height: 45)
          Text(b.silenced && b.phase == .fighting ? "Silenced" : b.cooldown > 0 && b.phase == .fighting ? "\(Int(ceil(b.cooldown)))s" : p.arm.spell)
            .font(.hud)
        }.padding(.horizontal, 5).frame(minWidth: 112, minHeight: 46).plaque(
          !b.silenced && b.cooldown <= 0 && b.phase == .fighting)
      }.disabled(b.silenced && b.phase == .fighting)
      if b.phase == .fighting {
        Button {
          game.show(.options)
        } label: {
          HStack {
            Art(b.pending.first?.art ?? b.units.first?.kind.art ?? b.incoming.art).frame(width: 31, height: 32)
            Text("\(b.pending.count+b.units.count) left").font(.action.monospacedDigit())
          }.frame(maxWidth: .infinity, minHeight: 46).plaque()
            .accessibilityLabel("\(b.pending.count + b.units.count) foes left. Pause")
            .overlay(alignment: .bottom) {
              // Count arrivals instead of kills. Splitting golems never move the bar backwards.
              let total = b.mission.totalArrivals(b.wave)
              ProgressView(value: Double(max(0, total - b.pending.count)), total: Double(total))
                .tint(Color.gold).padding(.horizontal, 10).padding(.bottom, 4)
                .accessibilityHidden(true)
            }
        }
      } else {
        Button {
          game.start()
        } label: {
          HStack(spacing: 6) {
            Mark("play", 16)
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
          Mark("auto", 20)
          Text(p.auto ? "Auto on" : "Auto").font(.hud)
        }.frame(width: 59, height: 46).plaque(p.auto)
      }.accessibilityLabel("Automatic waves \(p.auto ? "on" : "off")")
    }.lineLimit(1).minimumScaleFactor(0.7)
  }
  var nav: some View {
    HStack(spacing: 0) {
      tab(.atlas, "atlas", "Atlas")
      tab(.guild, "heroes", "Warden")
        .overlay(alignment: .topTrailing) {
          if gearToWear { Circle().fill(Color.legend).frame(width: 8).padding(.trailing, 20) }
        }
        .accessibilityValue(gearToWear ? "Gear to wear" : "")
      tab(.forge, "forge", "Forge")
      tab(.runes, "runes", "Runes")
        .overlay(alignment: .topTrailing) {
          // A free socket and an unsocketed rune that would fit it.
          if p.book.sockets.count < p.sockets
            && p.book.runes.contains(where: { p.rune($0.tower) == nil && p.has($0.tower) })
          {
            Circle().fill(Color.legend).frame(width: 8).padding(.trailing, 18)
          }
        }
      tab(.journal, "quests", "Quests")
        .overlay(alignment: .topTrailing) {
          if Quest.allCases.contains(where: { $0.met(p) && !p.claimed.contains($0) }) {
            Circle().fill(Color.gold).frame(width: 8).padding(.trailing, 22)
          }
        }
    }
  }
  /// A bag piece fits an empty, open slot.
  var gearToWear: Bool {
    let gear = p.armory
    return gear.bag.contains { item in
      p.unlocked(item.slot) && gear.worn.filter { $0.slot == item.slot }.count < (item.slot == .charm ? p.slots : 1)
    }
  }
  /// A tab bar item. The open tab is marked with a brass bar; tapping it again returns to battle.
  func tab(_ page: Page, _ icon: String, _ title: String) -> some View {
    let on = game.page == page
    return Button {
      game.show(on ? nil : page)
    } label: {
      VStack(spacing: 2) {
        Mark(icon, 24).opacity(on || game.page == nil ? 1 : 0.7)
        Text(title).font(.tag).tracking(0.6).foregroundStyle(on ? Color.gold : Color.mist)
      }
      .frame(maxWidth: .infinity, minHeight: 46)
      .overlay(alignment: .top) {
        Capsule().fill(Color.brass).frame(width: 28, height: 2).opacity(on ? 1 : 0).offset(y: -2)
      }
      .contentShape(Rectangle())
    }
    .accessibilityAddTraits(on ? .isSelected : [])
  }
}
