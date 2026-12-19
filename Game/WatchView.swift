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

/// A slow breathing scale while a control waits to be pressed.
private struct Pulse: ViewModifier {
  let on: Bool
  func body(content: Content) -> some View {
    if on {
      content.phaseAnimator([1.0, 1.08]) { view, scale in view.scaleEffect(scale) } animation: { _ in .easeInOut(duration: 0.6) }
    } else {
      content
    }
  }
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
      if path == Game.rite {
        let boons = Tuning.live.march.elderBoons
        switch b.rite(i) {
        case .needsPath: return "Elder rite • finish a path first"
        case .early(let wave): return "Elder rite • opens at wave \(wave)"
        case .rival: return "Another \(f.kind.name) is your Elder • one per tower type"
        case .taken: return "Elder • " + boons
        default: return boons + " • one Elder per tower type"
        }
      }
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
    // A Long Watch names its elite on a second line, which has its own row below.
    return b.preview.components(separatedBy: "\n")[0]
  }
  /// What the foes of the wave at hand have gained: the one being fought, or the next between waves.
  private var pressure: (haste: Int, grit: Int) {
    guard b.mission.long else { return (0, 0) }
    return (Int(((b.mission.haste(at: b.next) - 1) * 100).rounded()), Int((b.mission.grit(at: b.next) * 100).rounded()))
  }

  var body: some View {
    GeometryReader { geo in
      let compact = geo.size.height < 740
      let deck: CGFloat = compact ? 68 : 82
      let tabPage = game.page.map(\.isTab) ?? false
      VStack(spacing: 0) {
        ZStack {
          battle(compact, deck: deck, narrow: geo.size.width < 420)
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

  func battle(_ compact: Bool, deck: CGFloat, narrow: Bool) -> some View {
      VStack(spacing: 0) {
        header(compact)
        field
        VStack(spacing: 6) {
          VStack(spacing: 1) {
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
            // A Long Watch keeps a second row throughout, so the field never changes size mid-watch.
            if b.mission.long { omen.frame(height: 17) }
          }
          Group {
            if let i = game.selected, let fort = selected { management(i, fort, narrow: narrow) } else { shop(compact) }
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

  /// The mode and wave under the land's name, with the gold just paid or the gear found beside it:
  /// in full, with only the figures, with the mode's name shortened too, or (`brief` nil) on its own.
  func waveLine(brief: Bool?, short: Bool = false) -> some View {
    let full = b.mission.hard ? "HEROIC  •  \(b.next) / \(b.mission.waves)" : b.mission.sandbox ? "TRAINING  •  \(b.next)" : b.mission.vigil ? "VIGIL  •  \(b.next)" : b.mission.long ? "LONG WATCH  •  \(b.next) / \(b.mission.waves)" : "WAVE  \(b.next) / \(b.mission.waves)"
    return HStack(spacing: 6) {
      // Shortened, it is still read out in full.
      Text(short && b.mission.long ? String(full.dropFirst(5)) : full)
        .tracking(1.4)
        .accessibilityLabel(full)
      if let brief {
        if let gold = game.income {
          Text(brief ? "+\(gold)" : "+\(gold) gold").foregroundStyle(Color.seaGlass)
            .accessibilityLabel("+\(gold) gold")
        } else if let found = b.found, let best = found.map(\.rarity).max() {
          // Gear found this watch, in the colour of the best piece. It is kept even if the gate falls.
          HStack(spacing: 2) {
            if brief { Mark("forge", 12) }
            Text(brief ? "\(found.count)" : "\(found.count) found").foregroundStyle(best.colour)
          }
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("\(found.count) gear found")
        }
      }
    }
    .lineLimit(1).fixedSize()
  }

  /// The second preview row of a Long Watch: the champion marching in the wave, marked with the colour
  /// of its ring on the field, or what the watch still holds in store.
  @ViewBuilder var omen: some View {
    let m = Tuning.live.march
    let ahead = (b.next < m.elderWave ? "Elder rite from wave \(m.elderWave)" : "Elder rite open")
      + " • champions from wave \(m.eliteWave)"
    HStack(spacing: 5) {
      let elites = b.mission.elites(b.next)
      ForEach(elites, id: \.self) { EliteRing(trait: $0, size: 11) }
      // One elite has room for its hint. The last ten waves field two, named side by side.
      Text(elites.isEmpty ? ahead : elites.count == 1 ? elites[0].hint : elites.map(\.name).joined(separator: " and "))
    }
    .font(.detail).foregroundStyle(Color.mist).lineLimit(1).minimumScaleFactor(0.7)
    .accessibilityElement(children: .ignore)
    .accessibilityIdentifier("omen")
    .accessibilityLabel(b.preview.components(separatedBy: "\n").dropFirst().first ?? ahead)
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
          // The wave count never clips. Where income or finds would crowd it, they shrink to a bare
          // figure, then the mode's name shortens, and at the last they give way.
          ViewThatFits(in: .horizontal) {
            waveLine(brief: false)
            waveLine(brief: true)
            waveLine(brief: true, short: true)
            waveLine(brief: nil)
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
        game.speed = game.speed % Game.topSpeed + 1
        game.feedback()
        game.refresh()
      } label: {
        Text("\(game.speed)×").font(.counter).frame(width: 44, height: 44).plaque(
          game.speed > 1)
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
      // The same scene size Field uses: the board fills the view, widened by at most a tenth,
      // and is centred with the land painting showing past its sides on wider views.
      let aspect = area.size.width / max(1, area.size.height)
      let scene = Field.scene(aspect: aspect)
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
        .accessibilityLabel("\(f.kind.name), ranks \(f.ranks[0]) and \(f.ranks[1])" + (f.isElder ? ", Elder" : ""))
        .position(x: (f.at.x + ox) * sx, y: (f.at.y + oy - 30) * sy)
        .allowsHitTesting(game.pick == nil)
      }
    }
    .overlay(alignment: .top) { bossBar.allowsHitTesting(false) }
    .overlay(alignment: .bottom) { hardening.allowsHitTesting(false) }
    .overlay(alignment: .topTrailing) { chainCounter.allowsHitTesting(false) }
    .overlay(alignment: .bottomTrailing) { bellsong }
    .clipped()
    .overlay(alignment: .top) { Rule() }
    .overlay(alignment: .bottom) { Rule() }
    .layoutPriority(-1)
  }

  /// The boss on the field: health, its bulwark, wrath and the stagger that breaks it.
  @ViewBuilder var bossBar: some View {
    if let boss = b.units.first(where: { $0.kind == .boss }) {
      let name = b.wave == b.mission.waves ? b.mission.lord : b.mission.land.boss
      let health = max(0, boss.hp / boss.maxHP)
      VStack(spacing: 3) {
        HStack(spacing: 6) {
          Text(name).font(.watchHeading).foregroundStyle(Color.paper)
          if boss.reeling > 0 {
            Text("BROKEN").font(.tag).tracking(1.2).foregroundStyle(Color.ink)
              .padding(.horizontal, 5).padding(.vertical, 1).background(Color.gold, in: Capsule())
          } else if boss.surge > 0 || boss.wrath > 0 {
            Text(boss.wrath >= 2 ? "DESPERATE" : "ENRAGED").font(.tag).tracking(1.2)
              .foregroundStyle(Color.emberRed)
          }
        }
        ZStack(alignment: .leading) {
          Capsule().fill(Color.ink.opacity(0.85))
          GeometryReader { g in
            Capsule().fill(LinearGradient(colors: [Color.emberRed, Color(red: 0.62, green: 0.16, blue: 0.14)],
              startPoint: .top, endPoint: .bottom))
              .frame(width: g.size.width * health)
            // Wrath thresholds at two thirds and one third.
            ForEach([1.0 / 3, 2.0 / 3], id: \.self) { mark in
              Rectangle().fill(Color.ink).frame(width: 2).offset(x: g.size.width * mark - 1)
            }
            if boss.shield > 0 {
              Capsule().fill(Color.gold.opacity(0.55))
                .frame(width: min(g.size.width, g.size.width * boss.shield / boss.maxHP), height: 4)
                .offset(y: -1)
            }
          }.padding(2)
        }
        .frame(height: 14)
        .overlay(Capsule().stroke(Color.brass, lineWidth: 1))
        // Stagger fills towards a break.
        GeometryReader { g in
          ZStack(alignment: .leading) {
            Capsule().fill(Color.ink.opacity(0.7))
            Capsule().fill(boss.reeling > 0 ? Color.gold : Color.paper.opacity(0.85))
              .frame(width: g.size.width * (boss.reeling > 0 ? 1 : min(1, boss.stagger / 100)))
          }
        }.frame(height: 4).padding(.horizontal, 30)
      }
      .padding(.horizontal, 40).padding(.top, 8)
      .shadow(color: .black.opacity(0.6), radius: 3)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("\(name), \(Int(health * 100))% health\(boss.reeling > 0 ? ", broken" : "")")
      .transition(.opacity)
    }
  }

  /// Late in a Long Watch foes march faster and shrug off part of every slow, stun and push.
  /// One line says by how much, so weakening control has a visible cause.
  @ViewBuilder var hardening: some View {
    let (haste, grit) = pressure
    if haste > 0 || grit > 0 {
      // The chip stands at the foot of the field, clear of every portal, the boss plate, the chain
      // count and the bell: in the left corner, or between the gates where a gate stands there.
      let corner = b.mission.land.layout.gatehouses.allSatisfy { $0.x > Layout.width * 0.4 }
      VStack(alignment: .leading, spacing: 0) {
        if haste > 0 { Text("HASTE +\(haste)%") }
        if grit > 0 { Text("RESOLVE \(grit)%") }
      }
      .font(.tag).tracking(1).foregroundStyle(Color.paper).fixedSize()
      .padding(.horizontal, 8).padding(.vertical, 4)
      .background(Color.ink.opacity(0.8), in: RoundedRectangle(cornerRadius: 8))
      .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.line))
      .padding(.horizontal, 10).padding(.bottom, 8)
      .frame(maxWidth: .infinity, alignment: corner ? .leading : .center)
      .accessibilityElement(children: .ignore)
      .accessibilityIdentifier("pressure")
      .accessibilityLabel(
        (haste > 0 ? "Foes march \(haste)% faster. " : "")
          + (grit > 0 ? "They resist \(grit)% of slows, stuns and pushback." : ""))
    }
  }

  /// The running kill chain, from five kills.
  @ViewBuilder var chainCounter: some View {
    let chain = b.chain
    if chain >= 5 {
      VStack(alignment: .trailing, spacing: -2) {
        Text("×\(chain)").font(.custom("CinzelRoman-Bold", size: chain >= 50 ? 34 : chain >= 25 ? 30 : 26))
          .foregroundStyle(chain >= 100 ? Color.emberRed : chain >= 25 ? Color.legend : Color.gold)
        Text(chain >= 10 ? Carnage.name(chain).uppercased() : "CHAIN").font(.tag).tracking(1.4)
          .foregroundStyle(Color.paper)
      }
      .shadow(color: .black.opacity(0.8), radius: 3)
      .padding(.trailing, 12).padding(.top, b.units.contains { $0.kind == .boss } ? 62 : 10)
      .accessibilityElement(children: .ignore)
      .accessibilityLabel("Kill chain \(chain)")
    }
  }

  /// The Bellsong gauge. Full, it calls Ascension; burning, it counts down the Eclipse.
  @ViewBuilder var bellsong: some View {
    if b.wave > 0 || b.phase == .fighting {
      let ready = b.songReady && b.phase == .fighting && !b.ascendant
      let fill = b.ascendant ? (b.eclipse ?? 0) / Battle.eclipseTime : b.bellsong / Battle.songMax
      Button {
        game.ascend()
      } label: {
        ZStack {
          Circle().fill(Color.ink.opacity(0.88))
          Circle().stroke(Color.line, lineWidth: 4)
          Circle().trim(from: 0, to: fill)
            .stroke(b.ascendant ? Color.epic : Color.gold, style: StrokeStyle(lineWidth: 4, lineCap: .round))
            .rotationEffect(.degrees(-90))
          Art("gear-bell").frame(width: 34, height: 34)
            .saturation(b.songReady || b.ascendant ? 1 : 0.3)
          Text("ASCEND").font(.tag).tracking(1).foregroundStyle(Color.ink)
            .padding(.horizontal, 4).background(Color.gold, in: Capsule())
            .offset(y: 26)
            .opacity(ready ? 1 : 0)
        }
        .frame(width: 58, height: 58)
        .shadow(color: ready ? Color.gold.opacity(0.9) : .clear, radius: ready ? 10 : 0)
        .modifier(Pulse(on: ready && !game.reducedMotion))
        .padding(10)
        .contentShape(Circle())
      }
      .accessibilityIdentifier("ascend")
      .accessibilityLabel(b.ascendant ? "Eclipse, \(Int(ceil(b.eclipse ?? 0))) seconds" : ready ? "Ascend" : "Bellsong \(Int(b.bellsong)) percent")
      .allowsHitTesting(game.pick == nil)
      .opacity(game.pick == nil ? 1 : 0.4)
    }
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
    let crit = guaranteed ? 100 : min(100, fort.critChance + p.stat(.precision) + hunt + fort.veteranCrit)
    let power = guaranteed ? Int(AttackResult.deadshot.multiplier * 100) : AttackResult.criticalPercent
    return HStack(spacing: 10) {
      Text(fort.kind.name + (fort.stars > 0 ? " " + String(repeating: "★", count: fort.stars) : ""))
        .font(.towerName).foregroundStyle(fort.stars == 3 ? Color.legend : Color.paper)
      if fort.kills > 0 {
        // Kills towards the next star, or the Legend's tally.
        Text(fort.stars == 3 ? "\(fort.kills) kills" : "\(fort.kills)/\(Fort.promotions[fort.stars]) kills")
          .foregroundStyle(fort.stars == 3 ? Color.legend : Color.mist)
      }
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

  func management(_ i: Int, _ f: Fort, narrow: Bool) -> some View {
    let rite = b.rite(i)
    // The rite stands beside Aim and Sell. On narrower phones the small buttons give up a little
    // width, so the two paths stay readable.
    let tight = rite != .closed && f.kind.aims && narrow
    // Never under 44 points, the smallest comfortable target.
    let side: CGFloat = tight ? 46 : 58
    return HStack(spacing: 6) {
      ForEach(0..<2, id: \.self) { path in pathButton(i, f, path) }
      if rite != .closed { riteButton(i, f, rite, width: side) }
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
          .frame(width: side).frame(maxHeight: .infinity).plaque()
        }.accessibilityLabel("Aim \(f.aim.name)")
      }
      Button {
        game.sell(i)
      } label: {
        VStack(spacing: 2) {
          Text("Sell")
          Text("+\(b.refund(f, p))").foregroundStyle(Color.gold)
        }
        .frame(width: side).frame(maxHeight: .infinity).plaque()
      }
      Button {
        game.select(nil)
      } label: {
        Mark("close").frame(width: 44).frame(maxHeight: .infinity).plaque()
      }.accessibilityLabel("Close tower")
    }.font(.hud).lineLimit(1).minimumScaleFactor(0.7)
  }
  /// The Elder rite, bought like an upgrade: one tap reads it, a second pays. Before it can be
  /// bought it says what it waits for; once taken it shows what the Elder gained.
  func riteButton(_ i: Int, _ f: Fort, _ rite: Battle.Rite, width: CGFloat) -> some View {
    let armed = game.armed?.0 == i && game.armed?.1 == Game.rite
    let boons = Tuning.live.march.elderBoons.replacingOccurrences(of: " • ", with: ", ")
    var price: Int?
    var label = "Elder rite", hint = "Explain the rite"
    switch rite {
    case .taken:
      label = "Elder rite, taken. " + boons
      hint = "Show what the Elder gained"
    case .needsPath: label += ", needs a finished path"
    case .early(let wave): label += ", opens at wave \(wave)"
    case .rival: label += ", another \(f.kind.name) is already Elder"
    case .poor(let cost):
      price = cost
      label += ", \(cost) gold, \(cost - b.gold) more needed. " + boons
      hint = "Preview the rite"
    case .ready(let cost):
      price = cost
      label += ", \(cost) gold. " + boons
      hint = armed ? "Buy the rite" : "Preview the rite"
    case .closed: break
    }
    let ready = price.map { b.gold >= $0 } ?? false
    return Button {
      game.ordain(i)
    } label: {
      VStack(spacing: 2) {
        // Armed, the button reads as the purchase it will make; the line above it says what for.
        Text(armed && ready ? "Buy" : "Elder")
          .foregroundStyle(rite == .taken ? Color.gold : ready ? Color.paper : Color.mist)
        Group {
          if let price {
            HStack(spacing: 2) {
              Mark("coin", 13)
              Text("\(price)")
            }
          } else if rite == .taken {
            Mark("checked", 16)
          } else if case .early(let wave) = rite {
            Text("Wave \(wave)")
          } else if rite == .needsPath {
            Text("Rank 3")
          } else {
            Mark("lock", 15).opacity(0.7)
          }
        }
        .foregroundStyle(price == nil ? Color.mist : ready ? Color.gold : .emberRed)
        .frame(height: 18)
      }
      .lineLimit(1).minimumScaleFactor(0.8)
      .frame(width: width).frame(maxHeight: .infinity).plaque(armed)
    }
    .accessibilityIdentifier("elder-rite")
    .accessibilityLabel(label)
    .accessibilityHint(hint)
    .buttonStyle(PanelButton())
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
          Art("knight").frame(width: 42, height: 45)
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

extension Tuning.March {
  /// What the Elder rite grants, read from the numbers in force.
  var elderBoons: String {
    func percent(_ factor: Double) -> Int { Int(((factor - 1) * 100).rounded()) }
    return "+\(percent(elderMight))% damage • +\(percent(elderReach))% reach • \(percent(elderHaste))% faster"
  }
}
