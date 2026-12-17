import SwiftUI

extension Page {
  /// Pages reached from the tab bar. They fill the space above it and keep the bar usable, so
  /// players can move between them without closing anything.
  var isTab: Bool { [.atlas, .guild, .forge, .runes, .journal].contains(self) }
}

private struct ContentHeight: PreferenceKey {
  static var defaultValue: CGFloat = 0
  static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

struct Panels: View {
  @ObservedObject var game: Game
  let page: Page
  @State private var claimedLevel: Int?
  @State private var tab: Int?
  @State private var pickedRune: Rune?
  @State private var contentHeight: CGFloat = 2000
  private var p: Profile { game.run.profile }
  private var b: Battle { game.run.battle }
  private var canChange: Bool { b.phase != .fighting }
  private let delveTint = Color(red: 0.42, green: 0.36, blue: 0.66)

  private var title: String {
    switch page {
    case .options: return "Paused"
    case .atlas: return "Atlas"
    case .guild: return "Heroes"
    case .forge: return "Forge"
    case .runes: return "Runes"
    case .journal: return "Quests"
    case .report:
      return b.mission.vigil ? "Vigil ended" : b.phase == .won ? "Road secured" : "The gate fell"
    case .camp: return "While away"
    case .help: return "Field guide"
    case .abandon: return "Leave this watch?"
    }
  }

  private var badge: String {
    switch page {
    case .guild: return "heroes"
    case .journal, .help: return "quests"
    case .atlas: return "atlas"
    case .forge: return "forge"
    case .runes: return "runes"
    case .report: return b.phase == .won ? "victory" : "shield"
    default: return "crest"
    }
  }

  /// Each tab shows its own progress beside the title.
  private var progress: String? {
    switch page {
    case .atlas: return "\(p.clears.filter { $0 < 9 }.count) / 9 roads"
    case .forge: return "\(p.ore) ore"
    case .runes: return "\(p.book.runes.count) / \(Rune.allCases.count)"
    case .journal: return "\(p.claimed.count) / \(Quest.allCases.count)"
    default: return nil
    }
  }

  private var tabs: [String] {
    switch page {
    case .atlas: return ["Roads", "Heroic", "Delves", "Vigil"]
    case .guild: return ["Hero", "Towers", "Talents", "Levels"]
    case .journal: return ["Contracts", "Codex", "Lore"]
    default: return []
    }
  }
  /// The Atlas opens on the kind of road being played.
  private var startTab: Int {
    guard page == .atlas else { return 0 }
    let m = b.mission
    return m.vigil ? 3 : m.delve ? 2 : m.hard ? 1 : 0
  }
  private var segment: Binding<Int> {
    Binding(get: { tab ?? startTab }, set: { tab = $0; game.feedback() })
  }
  private var claimable: Bool { Quest.allCases.contains { $0.met(p) && !p.claimed.contains($0) } }

  var body: some View {
    Group {
      if page.isTab { sheet } else { dialog }
    }
    .foregroundStyle(Color.paper)
    .font(.prose)
    .buttonStyle(PanelButton())
    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
  }

  // MARK: Shell

  private var header: some View {
    HStack(spacing: 10) {
      Mark(badge, 28)
      Text(title).inscription(.watchTitle).lineLimit(1).minimumScaleFactor(0.7)
      Spacer(minLength: 8)
      if let progress {
        Text(progress).font(.hud.monospacedDigit()).foregroundStyle(Color.mist).lineLimit(1)
      }
      if page != .report {
        // The field guide is opened from Pause, so it steps back there rather than closing.
        Button {
          close()
        } label: {
          Group {
            if page == .help { Mark("right", 16).scaleEffect(x: -1) } else { Mark("close", 18) }
          }
          .frame(width: 40, height: 40).plaque()
        }
        .accessibilityLabel(page == .help ? "Back" : "Close")
      }
    }
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 8) {
      switch page {
      case .atlas: atlas
      case .guild: heroes
      case .forge: forge
      case .runes: runes
      case .journal: quests
      case .options: settings
      case .report: report
      case .help: help
      case .camp:
        Art("loot").frame(height: 96).frame(maxWidth: .infinity)
        Text(game.campText).font(.action)
        main("Return to the road") { game.show(nil) }
      case .abandon:
        detail("Leaving resets your towers and gold. You keep your guild progress.")
        main("Leave this run") {
          game.travel(
            game.destination.id, vigil: game.destination.vigil, heroic: game.destination.hard,
            trial: game.destination.sandbox, confirm: false)
        }
        secondary("Keep defending") { game.show(nil) }
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(1)
  }

  /// A full page above the tab bar.
  private var sheet: some View {
    VStack(alignment: .leading, spacing: 12) {
      header
      if !tabs.isEmpty {
        Segments(items: tabs, selection: segment, badges: page == .journal && claimable ? [0] : [])
      }
      ScrollView {
        content.padding(.bottom, 16)
      }
      .scrollBounceBehavior(.basedOnSize)
      .scrollIndicators(.hidden)
      .id(segment.wrappedValue)
    }
    .padding(.horizontal, 16).padding(.top, 10)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .background(Color.slate.ignoresSafeArea(edges: .top))
  }

  /// A card sized to its content, centred over the dimmed battle.
  private var dialog: some View {
    ZStack {
      Color.black.opacity(0.6).ignoresSafeArea().onTapGesture { close() }.accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 12) {
        header
        Rule()
        ScrollView {
          content.background(
            GeometryReader { g in Color.clear.preference(key: ContentHeight.self, value: g.size.height) })
        }
        .frame(maxHeight: contentHeight)
        .scrollBounceBehavior(.basedOnSize)
        .onPreferenceChange(ContentHeight.self) { contentHeight = $0 }
      }
      .padding(18)
      .panelSurface()
      .frame(maxWidth: 440)
      .padding(.horizontal, 16).padding(.vertical, 28)
    }
  }

  func close() { game.show(page == .help ? .options : nil) }
  func main(_ text: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) { Text(text).primaryStyle() }
  }
  func secondary(_ text: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(text).font(.action).lineLimit(1).minimumScaleFactor(0.75)
        .frame(maxWidth: .infinity, minHeight: 44).plaque()
    }
  }
  func detail(_ text: String) -> some View {
    Text(text).font(.detail).lineSpacing(1).foregroundStyle(Color.mist)
      .fixedSize(horizontal: false, vertical: true)
  }
  func update() {
    game.feedback()
    game.changed()
  }

  /// A two-up choice card. Pairs share a height so a tier reads as one decision.
  func option(_ name: String, _ perk: String, chosen: Bool, open: Bool = true,
    _ action: @escaping () -> Void) -> some View
  {
    Button(action: action) {
      VStack(alignment: .leading, spacing: 4) {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
          Text(name).font(.rowTitle).foregroundStyle(open ? Color.paper : Color.mist)
          Spacer(minLength: 2)
          if chosen { Mark("checked", 16) }
        }
        Text(perk).font(.detail).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
        Spacer(minLength: 0)
      }
      .padding(10)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
      .plaque(chosen)
      .opacity(open ? 1 : 0.55)
    }
    .accessibilityAddTraits(chosen ? .isSelected : [])
  }
  func pair<A: View, B: View>(_ a: A, _ b: B) -> some View {
    HStack(alignment: .top, spacing: 8) { a; b }.fixedSize(horizontal: false, vertical: true)
  }
  func empty(_ text: String, _ icon: String = "lock") -> some View {
    HStack(spacing: 12) {
      Mark(icon, 24)
      detail(text)
    }
    .padding(14).frame(maxWidth: .infinity, alignment: .leading).plaque()
  }
  func thumbnail(_ m: Mission, open: Bool = true) -> some View {
    Art.map(m.land).resizable().scaledToFill().frame(width: 40, height: 40)
      .colorMultiply(m.delve ? delveTint : .white)
      .clipShape(.rect(cornerRadius: 7, style: .continuous))
      .opacity(open ? 1 : 0.4)
  }

  // MARK: Atlas

  var atlas: some View {
    Group {
      switch segment.wrappedValue {
      case 0:
        ForEach(0..<3, id: \.self) { tier in
          let first = Mission(id: tier * 3)
          GroupLabel(title: first.name, note: first.rule)
          ForEach(0..<3, id: \.self) { k in road(tier * 3 + k) }
        }
      case 1: heroicRoads
      case 2:
        GroupLabel(
          title: "Delves", value: "\(p.clears.filter { $0 >= 9 }.count) / 3",
          note: "12 waves and 2 bosses. Clear a road’s Night watch to enter. Each delve holds two epic relics.")
        ForEach(9..<12, id: \.self) { road($0) }
      default: vigils
      }
    }
  }

  func road(_ i: Int) -> some View {
    let mission = Mission(id: i)
    let open = p.open(i)
    let current = mission == b.mission && !b.finished
    let before = Mission(id: mission.delve ? i - 6 : max(i - 1, 0))
    let subtitle =
      !open
      ? "Clear \(before.place) • \(before.name)"
      : mission.delve ? mission.land.hazard : "\(mission.waves) waves • \(mission.lord)"
    // The first open road not yet cleared is where the campaign continues.
    let next = !current && open && !p.clears.contains(i)
      && !(0..<i).contains { p.open($0) && !p.clears.contains($0) && ($0 < 9) == (i < 9) }
    return Button {
      if current { game.show(nil) } else { game.travel(i) }
    } label: {
      Row(title: mission.place, subtitle: subtitle, tint: open ? .paper : .mist, selected: current) {
        thumbnail(mission, open: open)
      } trailing: {
        if current {
          Pill("Current", .gold)
        } else if !open {
          Mark("lock", 18).opacity(0.7)
        } else if next {
          Pill("Next", .gold, filled: true)
        } else if p.perfect.contains(i) {
          Pill("Flawless", .legend)
        } else if p.clears.contains(i) {
          Mark("checked", 20).accessibilityLabel("Cleared")
        } else {
          Mark("right", 16)
        }
      }
    }
    .disabled(!open)
  }

  var heroicRoads: some View {
    Group {
      detail("Tougher foes and one land rule. Your first win on each road finds an epic rune or better. \(p.book.heroics.count) won so far.")
        .padding(.top, 4)
      let cleared = (0..<9).filter { p.clears.contains($0) }
      if p.level < 4 {
        empty("Heroic roads open at level 4.")
      } else if cleared.isEmpty {
        empty("Clear a road to face it on Heroic.")
      }
      // One group per land, so its rule is stated once.
      ForEach(Land.allCases, id: \.self) { land in
        let roads = cleared.filter { Mission(id: $0).land == land }
        if !roads.isEmpty {
          GroupLabel(title: land.name, note: land.heroic)
          ForEach(roads, id: \.self) { heroic($0) }
        }
      }
    }
  }

  func heroic(_ i: Int) -> some View {
        let mission = Mission(id: i)
        let won = p.book.heroics.contains(i)
        let current = Mission(id: i, heroic: true) == b.mission && !b.finished
        return Button {
          if current { game.show(nil) } else { game.travel(i, heroic: true) }
        } label: {
          Row(
            title: mission.name, subtitle: "\(mission.waves) waves • \(mission.lord)",
            tint: p.heroic(i) ? .legend : .mist, selected: current
          ) {
            Mark(won ? "victory" : "shield", 30)
          } trailing: {
            if current { Pill("Current", .gold) }
            else if won { Mark("checked", 20) }
            else if p.heroic(i) { Pill("Epic rune", .epic) }
          }
        }
        .disabled(!p.heroic(i))
        .accessibilityLabel("Heroic \(mission.place), \(mission.name). " + (p.heroic(i) ? mission.land.heroic : "Opens at level 4") + (won ? ". Cleared" : ""))
        .accessibilityIdentifier("heroic-\(i)")
  }

  var vigils: some View {
    Group {
      GroupLabel(title: "Endless vigil", note: "A boss every 3 waves. Hold the gate as long as you can.")
      if !p.clears.contains(2) {
        empty("Clear the Deep Choir to open endless vigils.")
      } else {
        ForEach(Land.allCases, id: \.self) { land in
          let mission = Mission(id: land.index, vigil: true)
          let current = b.mission.vigil && !b.mission.sandbox && b.mission.land == land && !b.finished
          Button {
            if current { game.show(nil) } else { game.travel(land.index, vigil: true) }
          } label: {
            Row(title: land.name, subtitle: "Best wave \(p.records[land] ?? 0)", selected: current) {
              thumbnail(mission)
            } trailing: {
              if current { Pill("Current", .gold) } else { Mark("right", 16) }
            }
          }
        }
      }
      GroupLabel(title: "Training yard", note: "50,000 gold, no hearts lost, no rewards. Try finished paths against every foe.")
      if !p.clears.contains(0) {
        empty("Clear Thornvale to open the training yard.")
      } else {
        ForEach(Land.allCases.filter { p.open($0.index) }, id: \.self) { land in
          let current = b.mission.sandbox && b.mission.land == land
          Button {
            if current { game.show(nil) } else { game.travel(land.index, trial: true) }
          } label: {
            Row(title: land.name, subtitle: "Every foe • endless", selected: current) {
              thumbnail(Mission(id: land.index, vigil: true))
            } trailing: {
              if current { Pill("Current", .gold) } else { Mark("right", 16) }
            }
          }
          .accessibilityIdentifier("training-\(land.index)")
        }
      }
    }
  }

  // MARK: Heroes

  var heroes: some View {
    Group {
      switch segment.wrappedValue {
      case 0: hero
      case 1: roster
      case 2: talents
      default: levels
      }
    }
  }

  var hero: some View {
    Group {
      LevelTrack(profile: p).padding(12).plaque()
      GroupLabel(title: "Hero", note: canChange ? nil : "Change heroes between waves.")
      HStack(spacing: 8) {
        ForEach(Hero.allCases, id: \.self) { hero in
          let owned = p.has(hero)
          Button {
            guard owned, canChange else { return }
            game.run.profile.hero = hero
            update()
          } label: {
            VStack(spacing: 4) {
              Art(hero.rawValue).frame(height: 62)
                .saturation(owned ? 1 : 0).opacity(owned ? 1 : 0.4)
              Text(owned ? hero.name : "Locked").font(.hud)
                .foregroundStyle(p.hero == hero ? Color.paper : Color.mist)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 10).plaque(p.hero == hero)
          }
          .disabled(!owned || !canChange)
          .accessibilityAddTraits(p.hero == hero ? .isSelected : [])
        }
      }
      if !p.has(.mage) { detail("Rescue Orrin in Thornvale and Nima at Cinder Abbey.") }
      VStack(alignment: .leading, spacing: 4) {
        HStack(alignment: .firstTextBaseline) {
          Text(p.hero.spell).font(.rowTitle).foregroundStyle(Color.gold)
          Spacer()
          Pill("Skill", .gold)
        }
        Text(p.hero.role).font(.hud)
        detail(p.hero.effect)
      }
      .padding(12).frame(maxWidth: .infinity, alignment: .leading).plaque()
    }
  }

  /// Every tower, with the five the shop offers marked. Locked towers name the road that frees them.
  var roster: some View {
    Group {
      let deck = p.deck
      GroupLabel(
        title: "Roster", value: "\(deck.count) of \(Profile.rosterSize)",
        note: canChange ? "The battle shop holds these towers. Tap to add or remove." : "Change your roster between waves.")
      VStack(spacing: 6) {
        ForEach(Tower.allCases, id: \.self) { t in rosterRow(t, deck: deck) }
      }
    }
  }
  private func rosterRow(_ t: Tower, deck: [Tower]) -> some View {
    let open = p.has(t)
    let chosen = deck.contains(t)
    let full = deck.count >= Profile.rosterSize
    let road = t.unlock.map { Mission(id: $0) }
    let subtitle = open ? "\(t.role) • \(t.hint)" : road.map { "Clear \($0.place) • \($0.name)" } ?? ""
    return Button {
      guard canChange, open, chosen || !full else { return }
      game.run.profile.enlist(t)
      update()
    } label: {
      Row(title: t.name, subtitle: subtitle, tint: open ? .paper : .mist, selected: chosen) {
        Art(t.rawValue).frame(width: 40, height: 46).saturation(open ? 1 : 0).opacity(open ? 1 : 0.45)
      } trailing: {
        if !open {
          Mark("lock", 18).opacity(0.7)
        } else if chosen {
          Mark("checked", 20)
        } else {
          Pill(full ? "Full" : "Add", full ? .mist : .paper)
        }
      }
    }
    .disabled(!open || !canChange || (!chosen && full))
    .accessibilityIdentifier("roster-" + t.rawValue)
    .accessibilityLabel(
      "\(t.name), \(t.role). " + (!open ? "Locked. " + subtitle : chosen ? "In roster" : full ? "Roster full" : "Not in roster"))
    .accessibilityAddTraits(chosen ? .isSelected : [])
  }

  var talents: some View {
    Group {
      if !canChange { detail("Hero and talent changes unlock between waves.") }
      GroupLabel(title: "I • Class talent", value: p.hero.name)
      pair(
        option(p.hero.talents[0], p.hero.perks[0], chosen: p.choice == 0) { talent(0) },
        option(p.hero.talents[1], p.hero.perks[1], chosen: p.choice == 1) { talent(1) })
      .disabled(!canChange)
      let trained = p.rank >= 2
      GroupLabel(title: "II • Guild training", value: trained ? nil : "Level 2")
      pair(
        option("Watchfire", "Skills recharge 2s sooner.", chosen: trained && p.training == 0, open: trained) { train(0) },
        option("Steward", "+8 gold between waves.", chosen: trained && p.training == 1, open: trained) { train(1) })
      .disabled(!trained || !canChange)
      ForEach(1..<3, id: \.self) { tier in
        let rank = tier == 1 ? 3 : 5
        let open = p.rank >= rank
        GroupLabel(title: tier == 1 ? "III • Discipline" : "IV • Mastery", value: open ? nil : "Level \(rank)")
        let paths = p.hero.paths[tier - 1]
        pair(
          option(paths[0].name, paths[0].perk, chosen: open && p.path(tier, is: 0), open: open) { choose(tier, 0, open) },
          option(paths[1].name, paths[1].perk, chosen: open && p.path(tier, is: 1), open: open) { choose(tier, 1, open) })
        .disabled(!open || !canChange)
      }
    }
  }
  private func talent(_ i: Int) {
    guard canChange else { return }
    game.run.profile.talents[p.hero] = i
    update()
  }
  private func train(_ i: Int) {
    guard canChange, p.rank >= 2 else { return }
    game.run.profile.training = i
    update()
  }
  private func choose(_ tier: Int, _ i: Int, _ open: Bool) {
    guard canChange, open else { return }
    game.run.profile.choose(tier, i)
    update()
  }

  /// Upcoming levels first, so the next unlock is on screen without scrolling.
  var levels: some View {
    Group {
      let ahead = p.level < Level.cap ? Array(p.level + 1...Level.cap) : []
      GroupLabel(title: "The road ahead", value: "\(p.renown) renown", note: "Every level unlocks something.")
      if ahead.isEmpty {
        empty("Every level reached. You are an Elder of the Watch.", "level")
      } else {
        ladder(ahead)
      }
      if p.level >= 2 {
        GroupLabel(title: "Unlocked", value: "Level \(p.level)")
        ladder(Array((2...p.level).reversed()))
      }
    }
  }
  func ladder(_ levels: [Int]) -> some View {
    VStack(spacing: 0) {
      ForEach(levels, id: \.self) { level in
        let reached = p.level >= level
        let next = p.level + 1 == level
        HStack(alignment: .center, spacing: 12) {
          Text("\(level)").font(.hud.monospacedDigit())
            .foregroundStyle(reached ? Color.ink : next ? Color.gold : Color.mist)
            .frame(width: 30, height: 30)
            .background(Circle().fill(reached ? Color.brass : .clear))
            .overlay(Circle().strokeBorder(reached ? .clear : next ? Color.brass : Color.line))
          VStack(alignment: .leading, spacing: 1) {
            Text(Level.unlocks(level).joined(separator: " • ")).font(.detail)
              .foregroundStyle(reached || next ? Color.paper : Color.mist)
              .fixedSize(horizontal: false, vertical: true)
            if !reached {
              Text(next ? "\(Level.thresholds[level - 1] - p.renown) renown to go" : "\(Level.thresholds[level - 1]) renown")
                .font(.tag).foregroundStyle(next ? Color.gold : Color.mist)
            }
          }
          Spacer(minLength: 0)
        }
        .padding(.horizontal, 12).padding(.vertical, reached ? 7 : 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(next ? Color.brass.opacity(0.08) : .clear)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Level \(level), \(Level.thresholds[level - 1]) renown. " + Level.unlocks(level).joined(separator: ", ") + (reached ? ". Unlocked" : ". Locked"))
        if level != levels.last { Rule().padding(.leading, 54) }
      }
    }
    .clipShape(.rect(cornerRadius: 10, style: .continuous))
    .plaque()
  }

  // MARK: Forge

  var forge: some View {
    Group {
      relics
      trades
    }
  }

  var relics: some View {
    Group {
      GroupLabel(title: "Equipped", value: p.slots == 2 ? "2 slots" : "1 slot")
      pair(slot("Slot I", p.item), p.slots == 2 ? AnyView(slot("Slot II", p.second)) : AnyView(lockedSlot))
      GroupLabel(
        title: "Relics", value: "\(p.owned.count) / \(Relic.allCases.count)",
        note: !canChange
          ? "Finish the wave to forge or swap relics."
          : p.slots == 2
            ? "A new pick moves your first relic to slot II. Epic relics come from delves."
            : "Forge with ore, then tap to wear. Epic relics come from delves.")
      ForEach(Relic.allCases, id: \.self) { r in
        let owned = p.owned.contains(r)
        let worn = p.wears(r)
        let ready = canChange && !worn && (owned || (!r.epic && p.ore >= r.cost))
        Button {
          guard ready else { return }
          game.run.profile.equip(r)
          game.feedback("confirmation_001")
          game.changed()
        } label: {
          Row(title: r.name, subtitle: r.perk, tint: r.epic ? .epic : .paper, selected: worn) {
            Mark("relic-" + r.rawValue, 32).opacity(owned || ready ? 1 : 0.55)
          } trailing: {
            if worn {
              Pill(p.item == r ? "Worn" : "Worn II", .gold)
            } else if owned {
              Pill("Equip", canChange ? .paper : .mist)
            } else if r.epic {
              Pill("Delve", .epic)
            } else {
              Pill("\(r.cost) ore", ready ? .gold : .mist, filled: ready)
            }
          }
        }
        .disabled(!ready)
      }
    }
  }
  func slot(_ name: String, _ relic: Relic?) -> some View {
    HStack(spacing: 10) {
      if let relic { Mark("relic-" + relic.rawValue, 30) } else { Mark("socket", 26) }
      VStack(alignment: .leading, spacing: 1) {
        Text(name.uppercased()).font(.tag).tracking(0.8).foregroundStyle(Color.brass)
        Text(relic?.name ?? "Empty").font(.hud).lineLimit(2).minimumScaleFactor(0.85)
      }
      Spacer(minLength: 0)
    }
    .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).plaque()
    .accessibilityElement(children: .combine)
  }
  var lockedSlot: some View {
    HStack(spacing: 10) {
      Mark("lock", 22).opacity(0.7)
      VStack(alignment: .leading, spacing: 1) {
        Text("SLOT II").font(.tag).tracking(0.8).foregroundStyle(Color.mist)
        Text("Level 7 or a delve").font(.detail).foregroundStyle(Color.mist)
      }
      Spacer(minLength: 0)
    }
    .padding(10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).plaque()
    .accessibilityElement(children: .combine)
  }

  var trades: some View {
    Group {
      GroupLabel(
        title: "Guild trade", value: "\(p.crafts) forged",
        note: "Your guild works for up to 8 hours while you’re away.")
      pair(
        option(Trade.allCases[0].rawValue, Trade.allCases[0].benefit, chosen: p.trade == Trade.allCases[0]) { trade(0) },
        option(Trade.allCases[1].rawValue, Trade.allCases[1].benefit, chosen: p.trade == Trade.allCases[1]) { trade(1) })
    }
  }
  private func trade(_ i: Int) {
    game.run.profile.trade = Trade.allCases[i]
    update()
  }

  // MARK: Runes

  /// The rune shown in the detail card: the one tapped, else a socketed one, else the first found.
  private var focus: Rune {
    pickedRune ?? Rune.allCases.first { p.socketed($0) } ?? Rune.allCases.first { p.book.runes.contains($0) } ?? .ricochet
  }

  /// One row per tower and one column per rarity, so the collection and its sockets read at a glance.
  /// Tapping a rune shows it below, where it is socketed or swapped.
  var runes: some View {
    Group {
      GroupLabel(
        title: "Sockets", value: "\(p.book.sockets.count) of \(p.sockets) used",
        note: p.sockets == 0
          ? "Your first socket opens at level 2. A rune powers every tower of its type."
          : "A rune powers every tower of its type." + (p.sockets < 5 ? " Next socket at level \(Level.sockets[p.sockets])." : ""))
      VStack(spacing: 6) {
        HStack(spacing: 6) {
          Color.clear.frame(width: 92, height: 1)
          ForEach(Rarity.allCases, id: \.self) { rarity in
            Text(rarity.name.uppercased()).font(.tag).tracking(0.8).foregroundStyle(rarity.colour)
              .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity)
          }
        }
        .accessibilityHidden(true)
        ForEach(Tower.allCases, id: \.self) { t in
          HStack(spacing: 6) {
            HStack(spacing: 6) {
              Art(t.rawValue).frame(width: 30, height: 36)
                .saturation(p.has(t) ? 1 : 0).opacity(p.has(t) ? 1 : 0.45)
              Text(t.name).font(.hud).foregroundStyle(p.rune(t) != nil ? Color.paper : Color.mist)
                .lineLimit(1).minimumScaleFactor(0.7)
              Spacer(minLength: 0)
            }
            .frame(width: 92)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(t.name + ", " + (p.rune(t).map { "socketed " + $0.name } ?? "empty socket"))
            ForEach(Rune.allCases.filter { $0.tower == t }, id: \.self) { tile($0) }
          }
        }
      }
      .padding(10).plaque()
      runeCard(focus)
      GroupLabel(title: "Next finds", value: "\(p.book.runes.count) / \(Rune.allCases.count) found")
      HStack(alignment: .top, spacing: 10) {
        Mark("crit", 18)
        VStack(alignment: .leading, spacing: 2) {
          Text(p.book.nextFind).font(.detail).foregroundStyle(Color.gold)
          detail("First clears and Heroic wins find runes. Once you own them all, finds give ore."
            + (p.book.dust > 0 ? " \(p.book.dust) ore so far." : ""))
        }
        .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  private func action(_ r: Rune) -> String {
    p.socketed(r) ? "Socketed" : p.rune(r.tower) != nil ? "Swap" : p.book.sockets.count < p.sockets ? "Socket" : "Full"
  }

  /// A rune in the overview. Found runes show their mark; the socketed one is filled brass.
  func tile(_ r: Rune) -> some View {
    let owned = p.book.runes.contains(r)
    let set = p.socketed(r)
    let picked = focus == r
    let shape = RoundedRectangle(cornerRadius: 9, style: .continuous)
    return Button {
      pickedRune = r
      game.feedback()
    } label: {
      Mark(owned ? "rune-" + r.rawValue : "unknown", owned ? 32 : 24)
        .opacity(owned ? 1 : 0.4)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(shape.fill(set ? Color.brass.opacity(0.22) : owned ? r.rarity.colour.opacity(0.08) : Color.ink.opacity(0.5)))
        .overlay(shape.strokeBorder(picked ? Color.gold : set ? Color.brass.opacity(0.7) : Color.line, lineWidth: picked ? 2 : 1))
        .overlay(alignment: .topTrailing) {
          if set { Mark("checked", 15).padding(3) }
        }
        .contentShape(shape)
    }
    .accessibilityLabel(owned ? "\(r.name), \(r.rarity.name) \(r.tower.name) rune. \(action(r)). \(r.perk)" : "Undiscovered \(r.rarity.name) \(r.tower.name) rune")
    .accessibilityHint("Shows this rune below")
    .accessibilityAddTraits(picked ? .isSelected : [])
    .accessibilityIdentifier("rune-" + r.rawValue)
  }

  /// The chosen rune and the one thing that can be done with it.
  func runeCard(_ r: Rune) -> some View {
    let owned = p.book.runes.contains(r)
    let set = p.socketed(r)
    let current = p.rune(r.tower)
    let room = current != nil || p.book.sockets.count < p.sockets
    return VStack(alignment: .leading, spacing: 10) {
      HStack(spacing: 12) {
        Mark(owned ? "rune-" + r.rawValue : "unknown", owned ? 40 : 30).opacity(owned ? 1 : 0.5)
          .frame(width: 44)
        VStack(alignment: .leading, spacing: 1) {
          Text(owned ? r.name : "Undiscovered").font(.rowTitle).foregroundStyle(owned ? r.rarity.colour : Color.mist)
          Text("\(r.rarity.name) • \(r.tower.name)").font(.detail).foregroundStyle(Color.mist)
        }
        Spacer(minLength: 4)
        if set { Pill("Socketed", .gold, filled: true) }
      }
      if owned {
        Text(r.perk).font(.detail).fixedSize(horizontal: false, vertical: true)
        if !canChange {
          detail("Finish the wave to change runes.")
        } else if set {
          secondary("Remove from socket") { socket(r) }.accessibilityIdentifier("rune-action")
        } else if let current {
          main("Swap in") { socket(r) }.accessibilityIdentifier("rune-action")
          detail("Replaces \(current.name) on every \(r.tower.name) tower.")
        } else if room {
          main("Socket") { socket(r) }.accessibilityIdentifier("rune-action")
        } else {
          detail(p.sockets == 0
            ? "Your first socket opens at level 2."
            : "All \(p.sockets) sockets are in use. Remove a rune to make room.")
        }
      } else {
        detail("Not found yet. First clears and Heroic wins find runes.")
      }
    }
    .padding(12).frame(maxWidth: .infinity, alignment: .leading).plaque()
    .animation(game.reducedMotion ? nil : .easeOut(duration: 0.15), value: r)
  }
  private func socket(_ r: Rune) {
    let set = p.socketed(r)
    game.run.profile.socket(r)
    game.feedback(set ? "click_001" : "confirmation_001", haptic: !set)
    game.changed()
  }

  // MARK: Quests

  var quests: some View {
    Group {
      switch segment.wrappedValue {
      case 0: contracts
      case 1: codex
      default: lore
      }
    }
  }

  var contracts: some View {
    Group {
      if let level = claimedLevel, level == p.level {
        HStack(spacing: 10) {
          Mark("level", 28)
          VStack(alignment: .leading, spacing: 1) {
            Text("Level \(level)!").font(.rowTitle).foregroundStyle(Color.legend)
            Text(Level.unlocks(level).joined(separator: " • ")).font(.detail)
          }
          Spacer(minLength: 0)
        }
        .padding(12).background(Color.legend.opacity(0.1), in: .rect(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.legend.opacity(0.55)))
        .accessibilityElement(children: .combine)
      }
      GroupLabel(title: "Contracts", note: "Each pays 10 ore and 10 renown.")
      // Ready to claim first, then open, then done.
      let order = Quest.allCases.sorted { rank($0) < rank($1) }
      ForEach(order, id: \.self) { q in
        let done = p.claimed.contains(q)
        let ready = !done && q.met(p)
        Button {
          let before = p.level
          game.run.profile.claim(q)
          if p.level > before {
            claimedLevel = p.level
            game.feedback("levelup", haptic: true)
          } else {
            game.feedback("confirmation_001")
          }
          game.changed()
        } label: {
          Row(title: q.rawValue, subtitle: q.goal, tint: done ? .mist : .paper, selected: ready) {
            Mark(done ? "checked" : ready ? "level" : "socket", done ? 22 : 26).opacity(done ? 0.8 : 1)
          } trailing: {
            if ready {
              Pill("Claim", .gold, filled: true)
            } else if done {
              Pill("Claimed", .seaGlass)
            } else if let count = tally(q) {
              Text("\(min(count.0, count.1)) / \(count.1)").font(.detail.monospacedDigit()).foregroundStyle(Color.mist)
            }
          }
        }
        .disabled(!ready)
      }
    }
  }
  /// Progress toward counted contracts. Others are a single event.
  private func tally(_ q: Quest) -> (Int, Int)? {
    switch q {
    case .toll: return (p.kills, 30)
    case .hoard: return (p.owned.count, 9)
    case .flawless: return (p.perfect.count, 5)
    case .elements: return (Reaction.allCases.filter { p.book.seen.contains("reaction." + $0.rawValue) }.count, 4)
    case .vigil: return (p.records.values.max() ?? 0, 15)
    default: return nil
    }
  }
  private func rank(_ q: Quest) -> Int { p.claimed.contains(q) ? 2 : q.met(p) ? 0 : 1 }

  var codex: some View {
    Group {
      let reactions = Reaction.allCases.filter { p.book.seen.contains("reaction." + $0.rawValue) }.count
      GroupLabel(title: "Reactions", value: "\(reactions) / \(Reaction.allCases.count)", note: "Hit one foe with two elements. Each discovery earns 5 renown.")
      ForEach(Reaction.allCases, id: \.self) { r in
        let found = p.book.seen.contains("reaction." + r.rawValue)
        // Undiscovered reactions name their elements, which the field guide already lists, as a goal.
        Row(title: found ? r.name : "Undiscovered • " + r.recipe.components(separatedBy: " • ")[0],
          subtitle: found ? r.recipe.components(separatedBy: " • ").dropFirst().joined() : nil,
          tint: found ? .paper : .mist, compact: !found)
        {
          Mark(found ? "crit" : "unknown", 26).opacity(found ? 1 : 0.6)
        } trailing: {
          EmptyView()
        }
        .accessibilityElement(children: .combine)
      }
      let foes = Foe.allCases.filter { p.book.seen.contains("foe." + $0.rawValue) }
      GroupLabel(title: "Foes met", value: "\(foes.count) / \(Foe.allCases.count)")
      LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
        ForEach(Foe.allCases, id: \.self) { foe in
          let seen = foes.contains(foe)
          VStack(spacing: 3) {
            Art(foe.art).frame(height: 44)
              .colorMultiply(seen ? .white : .black).opacity(seen ? 1 : 0.45)
            Text(seen ? foe.name : "Unknown").font(.tag).foregroundStyle(seen ? Color.paper : Color.mist)
              .lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 2)
          }
          .frame(maxWidth: .infinity).padding(.vertical, 8).plaque()
          .accessibilityElement(children: .ignore)
          .accessibilityLabel(seen ? "\(foe.name). \(foe.hint)" : "Unknown foe")
        }
      }
    }
  }

  var lore: some View {
    Group {
      ForEach(Land.allCases, id: \.self) { land in
        if p.open(land.index) {
          GroupLabel(title: land.name)
          VStack(alignment: .leading, spacing: 8) {
            Text(land.story).font(.prose).fixedSize(horizontal: false, vertical: true)
            if p.clears.contains(land.index) { detail(Mission(id: land.index).ending) }
            if p.clears.contains(land.index + 9) {
              Text(land.delve).font(.rowTitle).foregroundStyle(Color.epic)
              detail(land.depths + " " + Mission(id: land.index + 9).ending)
            }
          }
          .padding(12).frame(maxWidth: .infinity, alignment: .leading).plaque()
        }
      }
    }
  }

  // MARK: Report

  var report: some View {
    let won = b.phase == .won
    let next: Mission? = won && b.mission.id < 8 && !b.mission.hard && !b.mission.vigil ? Mission(id: b.mission.id + 1) : nil
    let replay = { game.travel(b.mission.id, vigil: b.mission.vigil, heroic: b.mission.hard, trial: b.mission.sandbox) }
    return Group {
      HStack(spacing: 12) {
        Art(won ? "loot" : "boss").frame(width: 56, height: 58)
        VStack(alignment: .leading, spacing: 2) {
          Text(b.mission.place + (b.mission.hard ? " • Heroic" : "") + (won && b.lives == 12 ? " • Flawless" : ""))
            .font(.rowTitle).foregroundStyle(Color.gold)
          Text("\(b.kills) defeated  •  \(b.lives) hearts left").font(.detail).foregroundStyle(Color.mist)
        }
      }
      if won {
        Text(b.mission.ending).font(.prose).fixedSize(horizontal: false, vertical: true)
      } else {
        HStack(alignment: .top, spacing: 8) {
          Mark("crit", 16)
          detail(b.diagnosis)
        }
      }
      if let haul = game.run.haul {
        HaulView(game: game, haul: haul).id(game.run.reward)
      } else {
        Text(game.run.reward).font(.action).foregroundStyle(Color.gold)
      }
      if won && b.mission.id == 8 && !b.mission.hard {
        GroupLabel(title: "All nine roads secured", note: "Find the three delves in the Atlas.")
      }
      VStack(spacing: 8) {
        if let next {
          main("Next • \(next.land.name)") { game.travel(next.id) }
        } else {
          main(won ? "Replay" : "Try again", replay)
        }
        HStack(spacing: 8) {
          if next != nil { secondary("Replay", replay) }
          secondary("Atlas") { game.show(.atlas) }
          secondary("Runes") { game.show(.runes) }.accessibilityIdentifier("open-runes")
        }
      }
      .padding(.top, 4)
    }
  }

  // MARK: Pause and settings

  var settings: some View {
    Group {
      VStack(alignment: .leading, spacing: 2) {
        Text(b.mission.place + " • " + b.mission.name).font(.rowTitle)
        detail(b.mission.rule)
      }
      main("Resume") { game.show(nil) }
      HStack(spacing: 8) {
        secondary("How to play") { game.show(.help) }
        secondary("Restart this road") { game.travel(b.mission.id, vigil: b.mission.vigil, heroic: b.mission.hard, trial: b.mission.sandbox) }
      }
      GroupLabel(title: "Settings")
      VStack(spacing: 0) {
        setting("Music", \.music)
        Rule()
        setting("Sound effects", \.sound)
        Rule()
        setting("Haptics", \.haptics)
        Rule()
        setting("Damage numbers", \.damageNumbers)
        Rule()
        setting("Automatic waves", \.auto)
        Rule()
        setting("Battery saver", \.economy, note: "Fewer effects, 30 fps battles")
      }
      .padding(.horizontal, 12).plaque()
      DisclosureGroup {
        VStack(alignment: .leading, spacing: 8) {
          detail(
            "Progress and settings stay on this device. Elderwatch sends no data to us or third parties. Deleting the app removes its save. iOS manages backups.")
          detail(
            "Cinzel and Alegreya Sans • SIL Open Font License\nInterface Sounds by Kenney • CC0\nOriginal fantasy illustrations created with AI assistance. No ads or purchases.")
        }
        .padding(.top, 6)
      } label: {
        Text("Privacy and credits").font(.hud).foregroundStyle(Color.paper).frame(minHeight: 40)
      }
      .tint(Color.brass)
    }
  }
  func setting(_ name: String, _ key: WritableKeyPath<Profile, Bool>, note: String? = nil) -> some View {
    Toggle(
      isOn: Binding(
        get: { p[keyPath: key] },
        set: { value in
          game.run.profile[keyPath: key] = value
          if key == \.music { game.soundtrack() }
          if key == \.damageNumbers && !value { game.field.numbers.clear() }
          if key == \.economy { game.field.loadMap() }
          update()
        })
    ) {
      VStack(alignment: .leading, spacing: 1) {
        Text(name).font(.hud)
        if let note { Text(note).font(.detail).foregroundStyle(Color.mist) }
      }
    }
    .tint(Color.brass).frame(minHeight: 46)
    .accessibilityLabel(name)
    .accessibilityHint(note ?? "")
  }

  // MARK: Field guide

  private func guide<Content: View>(_ title: String, @ViewBuilder content: @escaping () -> Content) -> some View {
    DisclosureGroup {
      VStack(alignment: .leading, spacing: 10) { content() }
        .frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 10)
    } label: {
      Text(title).font(.rowTitle).foregroundStyle(Color.paper).frame(minHeight: 46)
    }
    .tint(Color.brass)
  }

  var help: some View {
    Group {
      Text("Choose a tower, then tap open ground. Start a wave and tap your hero to cast. Lose all 12 hearts or let a boss through and the gate falls.")
        .font(.prose).fixedSize(horizontal: false, vertical: true)
      detail("Each wave comes in two packs. Spend the gold that arrives between them. Tap a tower, then tap an upgrade once to preview it and again to buy.")
      GroupLabel(title: "Topics")
      VStack(spacing: 0) {
        guide("Waves and gold") {
          detail("The first 2 waves pay 40 gold at halfway and 75 before the next wave. Later waves pay 25 and 55. Kills earn extra gold.")
          detail("Auto starts the next wave after 7s. You still build and cast. Menus pause the battle.")
          detail("Sell for full price before wave 1 or 75% later. Each road starts with fresh gold.")
        }
        Rule()
        guide("Towers and upgrades") {
          detail("High ground adds 15% range. Only Frost can stand on water. Tap a tower to see its range and change its aim.")
          detail("You can take rank 1 on both paths. Rank 2 commits you to one path. Rank 3 unlocks its final ability.")
          ForEach(Tower.allCases, id: \.self) { t in
            HStack(alignment: .top, spacing: 10) {
              Art(t.rawValue).frame(width: 40, height: 46)
              VStack(alignment: .leading, spacing: 2) {
                Text(t.name).font(.rowTitle)
                detail(t.role + ". " + t.hint)
                if let road = t.unlock.map({ Mission(id: $0) }), !p.has(t) {
                  detail("Unlocks when you clear \(road.place) • \(road.name).")
                }
                ForEach(0..<2, id: \.self) { path in
                  Text(t.pathNames[path] + " → " + t.upgrades[path][2].name)
                    .font(.detail).foregroundStyle(path == 0 ? Color.gold : Color.seaGlass)
                }
              }
            }
          }
        }
        Rule()
        guide("Hits and critical strikes") {
          detail("White numbers show damage. Yellow numbers mark critical hits for \(AttackResult.criticalPercent)% damage. Burns and hazards show totals.")
          detail("Each target rolls for a hit, then a critical. Misses apply no effects. Each upgrade adds 1 percentage point to crit chance.")
          detail("Hero skills, reactions and separate ability hits always land and can’t crit. Hide numbers in Pause.")
        }
        Rule()
        guide("Foes and counters") {
          detail("Each wave asks one question, named before it starts: a single file, a wolf rush, tight packs, an armoured column, Shades, Wisps, Menders or a Siege Ram.")
          detail("Shades hide from most towers. Dawn, Hawkeye and towers near Revelation can spot them. Area attacks can still hit them.")
          detail("A Siege Ram cracks at half health and breaks into four wolves where it falls. Break it early.")
          ForEach(Foe.allCases, id: \.self) { foe in
            HStack(spacing: 10) {
              Art(foe.art).frame(width: 36, height: 40)
              detail(foe.hint + " • −\(foe.leak) HP")
            }
          }
        }
        Rule()
        guide("Runes and reactions") {
          detail("Socket a rune to affect every tower of its type. Change runes between waves.")
          detail("Hit one foe with two elements to set off a reaction: burning Ember + Frost, Storm + Frost, Storm + Ember or Dawn + Archer. Quests lists the ones you’ve found.")
        }
      }
      .padding(.horizontal, 12).plaque()
    }
  }
}
