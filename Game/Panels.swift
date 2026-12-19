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
  @State private var pickedItem: Int?
  @State private var armedSalvage: Int?
  @State private var reforgeLine: Int?
  @State private var bagSort = 0
  @State private var bagFilter = 0
  @State private var contentHeight: CGFloat = 2000
  private var p: Profile { game.run.profile }
  private var b: Battle { game.run.battle }
  private var canChange: Bool { b.phase != .fighting }
  private let delveTint = Color(red: 0.42, green: 0.36, blue: 0.66)

  private var title: String {
    switch page {
    case .options: return "Paused"
    case .atlas: return "Atlas"
    case .guild: return "Warden"
    case .forge: return "Forge"
    case .runes: return "Runes"
    case .journal: return "Quests"
    case .report:
      return b.mission.vigil ? "Vigil ended" : b.phase != .won ? "The gate fell" : b.mission.long ? "Long Watch held" : "Road secured"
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
    case .guild: return "\(p.armory.bag.count) / \(Gear.capacity) in bag"
    case .runes: return "\(p.book.runes.count) / \(Rune.allCases.count)"
    case .journal: return "\(p.claimed.count) / \(Quest.allCases.count)"
    default: return nil
    }
  }

  private var tabs: [String] {
    switch page {
    case .atlas: return ["Roads", "Heroic", "Delves", "Vigil"]
    case .guild: return ["Gear", "Bag", "Towers", "Levels"]
    case .journal: return ["Contracts", "Codex", "Lore"]
    default: return []
    }
  }
  /// The Atlas opens on the kind of road being played.
  private var startTab: Int {
    guard page == .atlas else { return 0 }
    let m = b.mission
    return m.vigil || m.long ? 3 : m.delve ? 2 : m.hard ? 1 : 0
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
          .frame(width: 44, height: 44).plaque()
        }
        .accessibilityLabel(page == .help ? "Back" : "Close")
      }
    }
  }

  private var content: some View {
    VStack(alignment: .leading, spacing: 8) {
      switch page {
      case .atlas: atlas
      case .guild: warden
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
        // A Long Watch is only settled at the gate, so walking away from one earns nothing.
        if b.mission.long && !b.finished {
          Text("Waves held so far won’t count. A Long Watch pays and records your best only when it ends at the gate.")
            .font(.prose).foregroundStyle(Color.emberRed).fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("forfeit")
        }
        main("Leave this run") {
          game.travel(
            game.destination.id, vigil: game.destination.vigil, heroic: game.destination.hard,
            trial: game.destination.sandbox, march: game.destination.long, confirm: false)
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
          note: "12 waves and 2 bosses. Clear a road’s Night watch to enter. Each delve holds two epic charms.")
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

  /// One Long Watch per land, open once its Pilgrimage is cleared.
  var marches: some View {
    Group {
      let first = Mission(id: 0, march: true)
      let rule = Tuning.live.march
      GroupLabel(
        title: first.name, value: "\(Land.allCases.filter { p.held($0) }.count) / \(Land.allCases.count) held",
        note: "\(first.waves) waves on one road. A boss every \(rule.bossEvery) waves, and only the last ends the watch. Champions from wave \(rule.eliteWave), the Elder rite from wave \(rule.elderWave).")
      ForEach(Land.allCases, id: \.self) { land in
        let mission = Mission(id: land.index, march: true)
        let open = p.long(land)
        let held = p.held(land)
        let best = p.marches?[land] ?? 0
        let current = b.mission.long && b.mission.land == land && !b.finished
        let road = Mission(id: land.index)
        // An untried watch has no best to show yet.
        let subtitle = !open ? "Clear \(road.place) • \(road.name)" : best > 0 ? "\(mission.waves) waves • Best \(best)" : "\(mission.waves) waves"
        Button {
          if current { game.show(nil) } else { game.travel(land.index, march: true) }
        } label: {
          Row(title: land.name, subtitle: subtitle, tint: open ? .paper : .mist, selected: current) {
            thumbnail(mission, open: open)
          } trailing: {
            if current {
              Pill("Current", .gold)
            } else if !open {
              Mark("lock", 18).opacity(0.7)
            } else if held {
              Pill("Held", .legend)
            } else {
              Mark("right", 16)
            }
          }
        }
        .disabled(!open)
        .accessibilityIdentifier("long-\(land.index)")
        .accessibilityLabel(
          "\(mission.name), \(land.name). "
            + (open ? "\(mission.waves) waves" + (best > 0 ? ", best \(best)" : ", not yet held") + (held ? ". Held" : "") : "Locked. " + subtitle)
            + (current ? ". Current" : ""))
      }
    }
  }

  var vigils: some View {
    Group {
      marches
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

  // MARK: Warden

  var warden: some View {
    Group {
      switch segment.wrappedValue {
      case 0: gear
      case 1: bag
      case 2: roster
      default: levels
      }
    }
  }

  private var name: Binding<String> {
    Binding(
      get: { p.nickname ?? "" },
      set: {
        let text = String($0.prefix(16))
        game.run.profile.nickname = text.trimmingCharacters(in: .whitespaces).isEmpty ? nil : text
        game.refresh()
      })
  }

  /// The character sheet: worn slots framed around the portrait, then what the gear does to the towers.
  var gear: some View {
    Group {
      LevelTrack(profile: p).padding(12).plaque()
      doll
      if let item = picked, p.armory.worn.contains(item) { itemCard(item) }
      totals
    }
  }

  /// Armour down the left, the weapon and charms down the right, the Warden between them.
  var doll: some View {
    let charms = p.armory.worn.filter { $0.slot == .charm }
    let worn = { (slot: Slot) in p.armory.worn.first { $0.slot == slot } }
    return VStack(spacing: 8) {
      HStack(alignment: .center, spacing: 8) {
        VStack(spacing: 10) {
          ForEach([Slot.helm, .mantle, .gloves], id: \.self) { wornSlot(worn($0), slot: $0) }
        }
        VStack(spacing: 2) {
          Art("knight").frame(maxWidth: .infinity).frame(height: 150)
            .background(RadialGradient(
              colors: [Color.brass.opacity(0.28), .clear], center: .center, startRadius: 4, endRadius: 90))
          TextField(p.wardenName, text: name)
            .font(.watchName).multilineTextAlignment(.center)
            .textInputAutocapitalization(.words).autocorrectionDisabled()
            .submitLabel(.done).onSubmit { game.changed() }
            .accessibilityLabel("Warden name")
          Text("Level \(p.level) Warden • \(p.arm.spell)").font(.detail).foregroundStyle(Color.mist)
        }
        VStack(spacing: 10) {
          wornSlot(worn(.weapon), slot: .weapon)
          wornSlot(charms.first, slot: .charm)
          wornSlot(charms.dropFirst().first, slot: .charm, second: true)
        }
      }
      detail(canChange ? "Tap a slot to compare, reforge or remove it." : "Change gear between waves.")
        .frame(maxWidth: .infinity)
    }
    .padding(12).plaque()
  }

  /// One framed slot on the sheet with its name underneath.
  func wornSlot(_ item: Item?, slot: Slot, second: Bool = false) -> some View {
    let level = second ? 7 : slot.level
    let open = second ? p.slots == 2 : p.unlocked(slot)
    let label = slot == .charm ? (second ? "Charm II" : "Charm I") : slot.name
    let lock = "locked until level \(level)" + (second ? " or a delve" : "")
    let vacant = "\(label), " + (open ? "empty" : lock)
    return Button {
      pick(item)
    } label: {
      VStack(spacing: 3) {
        slotTile(item, slot: slot, open: open, selected: item != nil && item?.id == pickedItem)
        Text(open ? label : "Level \(level)").font(.tag).foregroundStyle(Color.mist).lineLimit(1).fixedSize()
      }
    }
    .disabled(item == nil)
    .accessibilityLabel(
      item.map { "\(label), \($0.rarity.name) \($0.name). " + summary($0).replacingOccurrences(of: " • ", with: ", ") }
        ?? vacant)
  }

  func pick(_ item: Item?) {
    guard let item else { return }
    pickedItem = pickedItem == item.id ? nil : item.id
    armedSalvage = nil
    reforgeLine = nil
    game.feedback()
  }

  /// A framed square: the rarity's colour on the border, item level in the corner,
  /// the slot's own shape faintly when empty and the crest in an empty bag space.
  func slotTile(_ item: Item?, slot: Slot?, open: Bool = true, selected: Bool = false, size: CGFloat = 54) -> some View {
    let frame = RoundedRectangle(cornerRadius: 8, style: .continuous)
    return ZStack {
      frame.fill(Color.ink)
      if let item {
        frame.fill(RadialGradient(
          colors: [item.rarity.colour.opacity(0.22), .clear], center: .center, startRadius: 2, endRadius: size * 0.6))
        ItemIcon(item: item, slot: item.slot, size: size * 0.74)
      } else if !open {
        Mark("lock", size * 0.36).opacity(0.5)
      } else if let slot {
        ItemIcon(item: nil, slot: slot, size: size * 0.6).saturation(0).opacity(0.22)
      } else {
        Mark("crest", size * 0.5).saturation(0).opacity(0.1)
      }
    }
    .frame(width: size, height: size)
    .overlay(frame.strokeBorder(item?.rarity.colour ?? Color.line, lineWidth: item == nil ? 1 : 2))
    .overlay(frame.inset(by: -3).stroke(Color.gold, lineWidth: selected ? 2 : 0))
    .overlay(alignment: .bottomTrailing) {
      if let item {
        Text("\(item.ilvl)").font(.tag.monospacedDigit()).foregroundStyle(Color.paper)
          .padding(.horizontal, 3).background(Color.ink.opacity(0.85), in: .rect(cornerRadius: 3)).padding(3)
      }
    }
    .overlay(alignment: .topLeading) {
      if item?.set != nil { Circle().fill(Color.gold).frame(width: 6).padding(5) }
    }
  }

  private static let sorts = ["Rarity", "Slot", "Item level", "Newest"]
  private static let filters = ["All", "Weapons", "Armour", "Charms"]

  /// Every bag space, filled or not, then the materials and the purse.
  var bag: some View {
    Group {
      let items = p.armory.bag.filter { item in
        switch bagFilter {
        case 1: item.slot == .weapon
        case 2: [.helm, .gloves, .mantle].contains(item.slot)
        case 3: item.slot == .charm
        default: true
        }
      }
      .sorted { a, b in
        switch bagSort {
        case 1: (-a.slot.index, a.rarity, a.ilvl) > (-b.slot.index, b.rarity, b.ilvl)
        case 2: (a.ilvl, a.rarity) > (b.ilvl, b.rarity)
        case 3: a.id > b.id
        default: (a.rarity, -a.slot.index, a.ilvl) > (b.rarity, -b.slot.index, b.ilvl)
        }
      }
      GroupLabel(
        title: "Bag", value: "\(p.armory.bag.count) / \(Gear.capacity)",
        note: !canChange
          ? "Change gear between waves."
          : p.armory.bag.count >= Gear.capacity
            ? "Your bag is full. New finds become ore until you salvage something."
            : "Tap a piece to compare it with what you wear.")
      HStack(spacing: 6) {
        ForEach(Self.filters.indices, id: \.self) { k in
          Button {
            bagFilter = k
            game.feedback()
          } label: {
            Pill(Self.filters[k], k == bagFilter ? .gold : .mist, filled: k == bagFilter).frame(minHeight: 44)
          }
          .accessibilityAddTraits(k == bagFilter ? .isSelected : [])
        }
        Spacer(minLength: 0)
        Menu {
          Picker("Sort", selection: $bagSort) {
            ForEach(Self.sorts.indices, id: \.self) { Text(Self.sorts[$0]).tag($0) }
          }
        } label: {
          Pill("Sort • " + Self.sorts[bagSort]).frame(minHeight: 44)
        }
        .accessibilityLabel("Sort by " + Self.sorts[bagSort])
      }
      if let item = picked, p.armory.bag.contains(item) { itemCard(item) }
      // Filtering hides the empty spaces so matches stay together.
      let spaces = bagFilter == 0 ? Gear.capacity : max(items.count, 1)
      LazyVGrid(columns: Array(repeating: GridItem(.fixed(50), spacing: 6), count: 6), spacing: 6) {
        ForEach(0..<spaces, id: \.self) { k in
          if k < items.count {
            let item = items[k]
            Button { pick(item) } label: {
              slotTile(item, slot: nil, selected: item.id == pickedItem, size: 50)
            }
            .accessibilityLabel("\(item.rarity.name) \(item.name). " + summary(item).replacingOccurrences(of: " • ", with: ", "))
          } else {
            slotTile(nil, slot: nil, size: 50).accessibilityHidden(true)
          }
        }
      }
      .padding(10).frame(maxWidth: .infinity).plaque()
      if items.isEmpty {
        empty(bagFilter == 0 ? "Foes and bosses drop gear on the road. Finds wait here." : "Nothing of that kind in your bag.", "forge")
      }
      GroupLabel(title: "Materials", note: "Foes leave their land’s material. Spend it to reforge a stat line.")
      HStack(spacing: 8) {
        ForEach(Material.allCases, id: \.self) { m in
          VStack(spacing: 4) {
            ZStack(alignment: .bottomTrailing) {
              RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.ink)
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.line))
              Art(m.art).padding(6).opacity(p.held(m) > 0 ? 1 : 0.35)
              Text("\(p.held(m))").font(.tag.monospacedDigit()).padding(4)
            }
            .frame(width: 50, height: 50)
            Text(m.name).font(.tag).lineLimit(1).minimumScaleFactor(0.8)
            Text(m.stats.map(\.name).joined(separator: " • ")).font(.tag).foregroundStyle(Color.mist)
              .multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
          }
          .frame(maxWidth: .infinity).padding(.vertical, 8).plaque()
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("\(m.name), \(p.held(m)). Reforges " + m.stats.map(\.name).joined(separator: ", "))
        }
      }
      HStack(spacing: 6) {
        Spacer()
        Art("coin").frame(width: 18, height: 18)
        Text("\(p.ore) ore").font(.hud.monospacedDigit()).foregroundStyle(Color.gold)
      }
      .accessibilityElement(children: .combine)
    }
  }

  private var picked: Item? {
    guard let pickedItem else { return nil }
    return (p.armory.worn + p.armory.bag).first { $0.id == pickedItem }
  }

  func summary(_ item: Item) -> String {
    ([item.perk?.name].compactMap { $0 } + item.lines + ["item level \(item.ilvl)"]).joined(separator: " • ")
  }

  /// The piece a bag item would replace: the same slot, or the last charm when every charm slot is full.
  func replaced(by item: Item) -> Item? {
    let same = p.armory.worn.filter { $0.slot == item.slot }
    return same.count >= (item.slot == .charm ? p.slots : 1) ? same.last : nil
  }

  /// Stat changes from wearing `item` instead of `old`. Affinity for another tower counts as a loss and a gain.
  func changes(_ item: Item, _ old: Item?) -> [(String, Bool)] {
    var out = [(String, Bool)]()
    for s in Stat.allCases {
      let gain = item.value(s), loss = old?.value(s) ?? 0
      if s == .affinity && gain > 0 && loss > 0 && item.school != old?.school {
        out.append((s.line(gain, item.school), true))
        out.append(("−" + s.line(loss, old?.school).dropFirst(), false))
        continue
      }
      let d = gain - loss
      guard d != 0 else { continue }
      let line = s.line(abs(d), item.school ?? old?.school)
      out.append((d > 0 ? line : "−" + line.dropFirst(), d > 0))
    }
    return out
  }

  /// The picked piece: its lines, effect and set, a comparison for bag items, and its actions.
  func itemCard(_ item: Item) -> some View {
    let worn = p.armory.worn.contains(item)
    let old = worn ? nil : replaced(by: item)
    return VStack(alignment: .leading, spacing: 6) {
      HStack(spacing: 10) {
        ItemIcon(item: item, slot: item.slot, size: 44)
        VStack(alignment: .leading, spacing: 1) {
          Text(item.name).font(.rowTitle).foregroundStyle(item.rarity.colour)
          Text("\(item.rarity.name) \(item.slot == .weapon ? (item.arm ?? .bell).name : item.slot.name) • item level \(item.ilvl)")
            .font(.detail).foregroundStyle(Color.mist)
        }
      }
      ForEach(item.stats.indices, id: \.self) { k in
        Button {
          reforgeLine = reforgeLine == k ? nil : k
          game.feedback()
        } label: {
          HStack(spacing: 6) {
            Text(item.lines[k]).font(.hud).foregroundStyle(Color.paper)
            Spacer(minLength: 4)
            if canChange { Mark("forge", 16).opacity(reforgeLine == k ? 1 : 0.45) }
          }
          .frame(minHeight: 32).contentShape(Rectangle())
        }
        .disabled(!canChange)
        .accessibilityLabel(item.lines[k])
        .accessibilityHint(canChange ? "Reforge this line" : "")
        if reforgeLine == k { reforge(item, line: k) }
      }
      if let perk = item.perk { detail(perk.name + " • " + perk.perk) }
      if let set = item.set {
        let n = p.pieces(set)
        Text("\(set.name) • \(n) of 3 worn").font(.hud).foregroundStyle(Color.gold)
        ForEach(0..<2, id: \.self) { k in
          detail("(\(k + 2)) " + set.bonus[k]).opacity(n >= k + 2 ? 1 : 0.6)
        }
      }
      if !worn {
        Rule()
        Text(!p.unlocked(item.slot) ? "Opens at level \(item.slot.level)" : old.map { "Replaces \($0.name)" } ?? "Fills an empty slot")
          .font(.tag).tracking(0.6)
          .foregroundStyle(Color.brass)
        let delta = changes(item, old)
        if delta.isEmpty { detail("No change to your stats.") }
        ForEach(delta, id: \.0) { change in
          Text(change.0).font(.detail).foregroundStyle(change.1 ? Color.seaGlass : Color.emberRed)
        }
        if let lost = old?.perk, lost != item.perk { detail("Loses " + lost.name + ".") }
        if let set = old?.set, set != item.set { detail("Leaves " + set.name + ".") }
      }
      HStack(spacing: 8) {
        if worn {
          if item.slot == .weapon {
            detail("Swap your weapon from the bag. You always carry one.")
          } else {
            secondary("Remove") {
              game.run.profile.unequip(item.id)
              armedSalvage = nil
              update()
            }
            .disabled(!canChange || p.armory.bag.count >= Gear.capacity)
          }
        } else {
          let open = p.unlocked(item.slot)
          main(open ? "Wear" : "Level \(item.slot.level)") {
            game.run.profile.equip(item.id)
            armedSalvage = nil
            game.feedback("confirmation_001")
            game.changed()
          }
          .disabled(!canChange || !open)
          secondary(armedSalvage == item.id ? "Confirm • \(item.rarity.salvage) ore" : "Salvage") {
            // A second tap confirms, so a stray tap never destroys an epic.
            guard armedSalvage == item.id else {
              armedSalvage = item.id
              game.feedback()
              return
            }
            game.run.profile.salvage(item.id)
            pickedItem = nil
            armedSalvage = nil
            game.feedback("confirmation_001")
            game.changed()
          }
          .disabled(!canChange)
        }
      }
      .padding(.top, 4)
    }
    .padding(12).frame(maxWidth: .infinity, alignment: .leading).plaque(true)
  }

  /// The stats one line could become, each priced in its material. Affinity offers the roster's towers.
  func reforge(_ item: Item, line: Int) -> some View {
    let cost = item.rarity.reforge
    let choices = Stat.allCases.flatMap { s -> [(Stat, Tower?)] in
      guard s == .affinity else { return item.stats.contains(s) ? [] : [(s, nil)] }
      guard item.stats[line] == .affinity || !item.stats.contains(.affinity) else { return [] }
      return p.deck.filter { $0 != item.school }.map { (s, Optional($0)) }
    }
    return VStack(alignment: .leading, spacing: 6) {
      detail("Choose a new line. Each costs \(cost) of its material.")
      LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 6)], spacing: 6) {
        ForEach(choices.indices, id: \.self) { k in
          let s = choices[k].0, t = choices[k].1
          let ready = p.held(s.material) >= cost
          Button {
            guard game.run.profile.reforge(item.id, line: line, to: s, school: t) else { return }
            reforgeLine = nil
            game.feedback("confirmation_001")
            game.changed()
          } label: {
            HStack(spacing: 6) {
              Art(s.material.art).frame(width: 22, height: 22).opacity(ready ? 1 : 0.4)
              VStack(alignment: .leading, spacing: 0) {
                Text(s.line(item.strength(s), t)).font(.detail).foregroundStyle(ready ? Color.paper : Color.mist)
                Text("\(cost) \(s.material.name) • \(p.held(s.material)) held").font(.tag).foregroundStyle(Color.mist)
              }
              Spacer(minLength: 0)
            }
            .padding(8).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).plaque()
          }
          .disabled(!ready)
          .accessibilityLabel(s.line(item.strength(s), t) + ", \(cost) \(s.material.name), \(p.held(s.material)) held")
        }
      }
    }
    .padding(.vertical, 4)
  }

  /// A heading band that splits the sheet into sections.
  func band(_ title: String) -> some View {
    Text(title.uppercased()).font(.label).tracking(1.2).foregroundStyle(Color.gold)
      .frame(maxWidth: .infinity, minHeight: 26)
      .background(Color.raised, in: .rect(cornerRadius: 6, style: .continuous))
      .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(Color.brass.opacity(0.5)))
      .padding(.top, 4)
      .accessibilityAddTraits(.isHeader)
  }
  /// A stat, what it does, and its total. Bonuses show in green.
  func statRow(_ name: String, _ note: String, _ value: String, up: Bool) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 8) {
      Text(name).font(.hud).foregroundStyle(Color.gold)
      Text(note).font(.detail).foregroundStyle(Color.mist).lineLimit(1).minimumScaleFactor(0.8)
      Spacer(minLength: 4)
      Text(value).font(.hud.monospacedDigit()).foregroundStyle(up ? Color.seaGlass : Color.mist)
    }
    .accessibilityElement(children: .combine)
  }
  func figure(_ value: String, _ unit: String, up: Bool) -> some View {
    HStack(alignment: .firstTextBaseline, spacing: 2) {
      Text(value).font(.detail.monospacedDigit()).foregroundStyle(up ? Color.seaGlass : Color.paper)
      Text(unit).font(.tag).foregroundStyle(Color.mist)
    }
  }

  /// Everything worn adds up: the skill, each stat and what it does, each roster tower's attack with gear, and sets.
  var totals: some View {
    VStack(alignment: .leading, spacing: 6) {
      band("Skill")
      HStack(alignment: .firstTextBaseline) {
        Text(p.arm.spell).font(.rowTitle).foregroundStyle(Color.gold)
        Spacer()
        Pill(p.arm.name, .gold)
      }
      detail(p.arm.effect)
      if let perk = p.armory.worn.first(where: { $0.slot == .weapon })?.perk {
        Text(perk.name).font(.hud).padding(.top, 2)
        detail(perk.perk)
      }
      band("Attributes")
      ForEach(Stat.allCases.filter { $0 != .affinity }, id: \.self) { s in
        let v = p.stat(s)
        // The line's text without its number: "tower damage", "gold between waves".
        statRow(s.name, String(s.line(0, nil).split(separator: " ", maxSplits: 1)[1]),
          v == 0 ? "–" : s == .fortune ? "+\(v)" : "+\(v)%", up: v > 0)
      }
      let favoured = Tower.allCases.filter { p.stat(.affinity, $0) > 0 }
      if favoured.isEmpty { statRow("Affinity", "one family’s damage", "–", up: false) }
      ForEach(favoured, id: \.self) { t in
        statRow("Affinity", t.name + " damage", "+\(p.stat(.affinity, t))%", up: true)
      }
      band("Towers")
      detail("Each basic attack with your gear, before paths and runes.")
      ForEach(p.deck, id: \.self) { t in
        let s = p.sheet(t)
        HStack(spacing: 10) {
          Art(t.rawValue).frame(width: 30, height: 34)
          VStack(alignment: .leading, spacing: 1) {
            Text(t.name).font(.hud)
            HStack(spacing: 10) {
              figure(String(format: "%.1f", s.damage), "dmg", up: s.damage > t.damage)
              figure(String(format: "%.2fs", s.delay), "", up: s.delay < t.delay)
              figure("\(Int(s.range.rounded()))", "range", up: s.range > t.range)
              figure("\(s.crit)%", "crit", up: s.crit > t.critChance)
            }
          }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(String(
          format: "%@: %.1f damage every %.2f seconds, range %d, %d%% critical chance",
          t.name, s.damage, s.delay, Int(s.range.rounded()), s.crit))
      }
      let sets = GearSet.allCases.filter { p.pieces($0) > 0 }
      if !sets.isEmpty { band("Sets") }
      ForEach(sets, id: \.self) { set in
        let n = p.pieces(set)
        Text("\(set.name) • \(n) of 3").font(.hud).foregroundStyle(Color.gold)
        ForEach(0..<2, id: \.self) { k in
          detail("(\(k + 2)) " + set.bonus[k]).opacity(n >= k + 2 ? 1 : 0.6)
        }
      }
    }
    .padding(12).frame(maxWidth: .infinity, alignment: .leading).plaque()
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
      commissions
      trades
    }
  }

  /// Ore buys a rare piece of the player's choosing, at their best item level.
  var commissions: some View {
    Group {
      let full = p.armory.bag.count >= Gear.capacity
      GroupLabel(
        title: "Commission",
        note: !canChange
          ? "Finish the wave to commission gear."
          : full ? "Your bag is full. Salvage something first."
          : "A rare piece of item level \(p.finest), made to order. It goes to your bag.")
      VStack(spacing: 6) {
        ForEach(Arm.allCases, id: \.self) { arm in
          commission(.weapon, title: "\(arm.name) • \(arm.spell)", subtitle: "Weapon • sets your skill", arm: arm)
        }
        ForEach([Slot.helm, .gloves, .mantle], id: \.self) { slot in
          commission(
            slot, title: slot.name,
            subtitle: p.unlocked(slot) ? "Two stat lines" : "Two stat lines • worn from level \(slot.level)")
        }
      }
      GroupLabel(title: "Charms", note: "Choose the effect. Delve charms are found, never made.")
      VStack(spacing: 6) {
        ForEach(Perk.allCases.filter { $0.arm == nil && !$0.epic }, id: \.self) { perk in
          commission(.charm, title: perk.name, subtitle: perk.perk, perk: perk)
        }
      }
    }
  }
  func commission(_ slot: Slot, title: String, subtitle: String, arm: Arm? = nil, perk: Perk? = nil) -> some View {
    let price = p.price(slot, perk: perk)
    let ready = canChange && p.ore >= price && p.armory.bag.count < Gear.capacity
    return Button {
      guard ready, let item = game.run.profile.commission(slot, arm: arm, perk: perk) else { return }
      pickedItem = item.id
      game.feedback("confirmation_001")
      game.tell("\(item.name) is in your bag")
      game.changed()
    } label: {
      Row(title: title, subtitle: subtitle, tint: ready ? .paper : .mist) {
        ItemIcon(item: Item(slot: slot, rarity: .rare, ilvl: 10, stats: [], arm: arm, perk: perk), slot: slot, size: 32)
      } trailing: {
        Pill("\(price) ore", ready ? .gold : .mist, filled: ready)
      }
    }
    .disabled(!ready)
    .accessibilityLabel("Commission \(title), \(price) ore. \(subtitle)")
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
          ForEach(Rarity.allCases.filter { $0 >= .rare }, id: \.self) { rarity in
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
    case .hoard: return (GearSet.allCases.map { p.pieces($0) }.max() ?? 0, 3)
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
      let elites = Trait.allCases.filter { p.book.seen.contains("elite." + $0.rawValue) }
      GroupLabel(
        title: "Champions met", value: "\(elites.count) / \(Trait.allCases.count)",
        note: "Champions march from wave \(Tuning.live.march.eliteWave) of a Long Watch, each in a ring of its own colour.")
      ForEach(Trait.allCases, id: \.self) { trait in
        let found = elites.contains(trait)
        // The hint leads with the name, so the rest of it is the row's detail.
        let rest = trait.hint.components(separatedBy: " • ").dropFirst().joined(separator: " • ")
        Row(title: found ? trait.name : "Undiscovered",
          subtitle: found ? rest.prefix(1).uppercased() + rest.dropFirst() : nil,
          tint: found ? .paper : .mist, compact: !found)
        {
          if found { EliteRing(trait: trait, size: 26) } else { Mark("unknown", 26).opacity(0.6) }
        } trailing: {
          EmptyView()
        }
        .accessibilityElement(children: .combine)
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
            if p.held(land) { detail(Mission(id: land.index, march: true).ending) }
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

  /// The watch's feats: its longest chain, its Ascensions and its finest tower.
  private var glory: String? {
    var feats = [String]()
    if let chain = b.bestChain, chain >= 10 { feats.append("Best chain ×\(chain)") }
    if let n = b.ascensions, n > 0 { feats.append(n == 1 ? "Ascended once" : "Ascended \(n)×") }
    if let best = b.forts.max(by: { $0.kills < $1.kills }), best.stars > 0 {
      feats.append("\(best.isElder ? "Elder " : "")\(best.kind.name) \(best.title) " + String(repeating: "★", count: best.stars))
    }
    return feats.isEmpty ? nil : feats.joined(separator: "  •  ")
  }

  var report: some View {
    let won = b.phase == .won
    let next: Mission? = won && b.mission.id < 8 && !b.mission.hard && !b.mission.vigil && !b.mission.long ? Mission(id: b.mission.id + 1) : nil
    let replay = {
      game.travel(b.mission.id, vigil: b.mission.vigil, heroic: b.mission.hard, trial: b.mission.sandbox, march: b.mission.long)
    }
    return Group {
      HStack(spacing: 12) {
        Art(won ? "loot" : "boss").frame(width: 56, height: 58)
        VStack(alignment: .leading, spacing: 2) {
          Text(b.mission.place + (b.mission.hard ? " • Heroic" : b.mission.long ? " • Long Watch" : "") + (won && b.lives == 12 ? " • Flawless" : ""))
            .font(.rowTitle).foregroundStyle(Color.gold)
          // A fallen Long Watch still counts the waves it held, beside the best for this land.
          if b.mission.long && !won, let held = game.run.reward.components(separatedBy: "\n").first, !held.isEmpty {
            Text(held).font(.detail).foregroundStyle(Color.paper)
          }
          Text("\(b.kills) defeated  •  \(b.lives) hearts left").font(.detail).foregroundStyle(Color.mist)
          if let glory = glory {
            Text(glory).font(.detail).foregroundStyle(Color.legend)
          }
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
        secondary("Restart this road") {
          game.travel(b.mission.id, vigil: b.mission.vigil, heroic: b.mission.hard, trial: b.mission.sandbox, march: b.mission.long)
        }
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
            "Cinzel and Alegreya Sans • SIL Open Font License\nInterface Sounds by Kenney • CC0\nOriginal low-poly art modelled in Blender. Music and combat sounds made for the game. No ads or purchases.")
        }
        .padding(.top, 6)
      } label: {
        Text("Privacy and credits").font(.hud).foregroundStyle(Color.paper).frame(minHeight: 44)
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
    let march = Tuning.live.march
    // What each boss before the last takes at the gate of a Long Watch, read from the rules.
    let watch = Mission(id: b.mission.land.index, march: true)
    let early = stride(from: march.bossEvery, to: watch.waves, by: march.bossEvery).map { "\(watch.toll(.boss, wave: $0))" }
    let tolls = early.count > 1 ? early.dropLast().joined(separator: ", ") + " and " + early[early.count - 1] : early.joined()
    let breach = "only the last boss ends the watch\(early.isEmpty ? "" : ": the \(early.count == 1 ? "one" : "ones") before it take\(early.count == 1 ? "s" : "") \(tolls) hearts")"
    // The boss the watch in hand meets next, for the foe list.
    let nextBoss = min(b.mission.waves, (b.next + march.bossEvery - 1) / march.bossEvery * march.bossEvery)
    return Group {
      Text("Choose a tower, then tap open ground. Start a wave and tap your Warden to cast. Lose all 12 hearts or let a boss through and the gate falls.\(b.mission.long ? " On a Long Watch \(breach)." : "")")
        .font(.prose).fixedSize(horizontal: false, vertical: true)
      detail("Each wave comes in two packs. Spend the gold that arrives between them. Tap a tower, then tap an upgrade once to preview it and again to buy.")
      GroupLabel(title: "Topics")
      VStack(spacing: 0) {
        guide("Waves and gold") {
          detail("The first 2 waves pay 40 gold at halfway and 75 before the next wave. Later waves pay 25 and 55. Kills earn extra gold.")
          detail("Auto starts the next wave after 7s. You still build and cast. Menus pause the battle.")
          detail("The speed button steps through \((1...Game.topSpeed).map { "\($0)×" }.joined(separator: ", ")). Tap it again at \(Game.topSpeed)× to return to 1×.")
          detail("Sell for full price before wave 1 or 75% later. Each road starts with fresh gold.")
        }
        Rule()
        guide("Bellsong and Ascension") {
          detail("Kills, critical hits, reactions and kill chains fill the Bellsong, the bell at the bottom right of the field. When it is full, tap it to Ascend.")
          detail("Ascension drops the Great Bell on the thickest pack and stuns the field. For 8s every tower fires twice as fast, skills recharge twice as fast and every hit is critical. A closing peal strikes every foe when it ends.")
          detail("Kills in quick succession build a chain. Rampage at 10, Massacre at 25, Annihilation at 50: each milestone feeds the Bellsong.")
          detail("The first time the gate falls to 4 hearts, the bells answer: the Bellsong fills at once.")
        }
        Rule()
        guide("Veterans") {
          detail("Towers earn stars from their own kills: Veteran at \(Fort.promotions[0]), Elite at \(Fort.promotions[1]) and Legend at \(Fort.promotions[2]). Each star adds 2% critical chance. A Legend's kills fill the Bellsong twice as fast.")
          detail("Tap a tower to see its kills and the next star. Selling a tower loses its stars.")
        }
        Rule()
        guide("Boss wrath") {
          detail("At two thirds and one third of its health a boss rages: it raises a bulwark, surges forward and calls an honour guard that marches behind it, from the second road on. Heroic bosses call a larger guard and send it charging ahead.")
          detail("Blows, critical hits, stuns, pushback and reactions fill the white stagger bar under its health. When it fills, the boss is Broken: it stands still for 3s and takes 50% more damage.")
        }
        Rule()
        guide("Towers and upgrades") {
          detail("Only Frost can stand on water. Tap a tower to see its range and change its aim.")
          detail("Aim steps through \(Aim.allCases.map(\.name).joined(separator: ", ")). Weak picks the foe with the least health left, to finish the wounded before a Mender reaches them.")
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
          detail("Warden skills, reactions and separate ability hits always land and can’t crit. Hide numbers in Pause.")
        }
        Rule()
        guide("Foes and counters") {
          detail("Each wave asks one question, named before it starts: a single file, a wolf rush, tight packs, an armoured column, Shades, Wisps, Menders or a Siege Ram.")
          detail("Shades hide from most towers. Dawn, Hawkeye and towers near Revelation can spot them. Area attacks can still hit them.")
          detail("A Siege Ram cracks at half health and breaks into four wolves where it falls. Break it early.")
          ForEach(Foe.allCases, id: \.self) { foe in
            HStack(spacing: 10) {
              Art(foe.art).frame(width: 36, height: 40)
              // Tolls come from the battle in hand: a Long Watch charges less for a ram and for
              // every boss but its last.
              if b.mission.long, foe == .boss, nextBoss < b.mission.waves {
                detail(b.mission.hint(foe, wave: nextBoss))
              } else {
                detail(foe.hint + " • −\(foe == .boss ? b.mission.toll(foe, wave: nextBoss) : b.toll(foe)) HP")
              }
            }
          }
        }
        Rule()
        guide("The Long Watch") {
          detail("Clear a land’s Pilgrimage to open its Long Watch in the Atlas: \(march.waves) waves on one road, a boss every \(march.bossEvery) waves and new foes every ten.")
          detail("On a Long Watch \(breach). A Siege Ram takes \(watch.toll(.ram, wave: watch.waves)).")
          detail("Foes march a little faster each wave. After the first boss they also harden: Resolve is the share of every slow, stun and push they shrug off, up to \(Int((march.gritCap * 100).rounded()))%. The foot of the field shows both. The Bellsong fills more slowly as the watch goes on.")
          detail("Bellstrike restores \(march.mend) \(march.mend == 1 ? "heart" : "hearts") on a Long Watch, and only with its first cast of each wave. On a road it restores 2 with every cast.")
          detail("A watch that ends at the gate, held or fallen, pays for every wave held, and the Atlas keeps your best for each land. Leave or restart one and the waves held so far don’t count. Holding all \(march.waves) for the first time finds an epic rune or better.")
        }
        Rule()
        guide("Champions") {
          detail("From wave \(march.eliteWave) of a Long Watch some foes march as champions: \(Int(((march.eliteHealth - 1) * 100).rounded()))% tougher, worth \(march.eliteBounty) more gold and standing in a ring of their own colour under a gem. The wave preview names them before it starts, and the closing waves field two kinds at once.")
          ForEach(Trait.allCases, id: \.self) { trait in
            HStack(spacing: 10) {
              EliteRing(trait: trait, size: 22).frame(width: 36)
              detail(trait.hint)
            }
            .accessibilityElement(children: .combine)
          }
        }
        Rule()
        guide("The Elder rite") {
          let costs = Tuning.live.towers.rows.map(\.elder)
          detail("From wave \(march.elderWave) of a Long Watch, a tower with a finished path can take the Elder rite for \(costs.min() ?? 0) to \(costs.max() ?? 0) gold. Tap the tower, then Elder: once to read it, again to pay.")
          detail("An Elder gains \(march.elderBoons.replacingOccurrences(of: " • ", with: ", ")), and stands crowned in pale light. Its burns, burning ground and blight grow stronger with it. Only one tower of each type can be Elder, so choose which to crown.")
          detail("The training yard offers the rite from its first wave.")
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
