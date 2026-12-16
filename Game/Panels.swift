import SwiftUI

struct Panels: View {
  @ObservedObject var game: Game
  let page: Page
  @State private var claimedLevel: Int?
  private var p: Profile { game.run.profile }
  private var b: Battle { game.run.battle }
  private var canChange: Bool { b.phase != .fighting }
  private var title: String {
    switch page {
    case .options: return "Watch paused"
    case .atlas: return "The bell roads"
    case .guild: return "The Brass Watch"
    case .forge: return "Guild forge"
    case .runes: return "Runes"
    case .journal: return "Quest log"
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

  var body: some View {
    ZStack {
      Color.black.opacity(0.65).ignoresSafeArea().onTapGesture { close() }.accessibilityHidden(true)
      VStack(spacing: 10) {
        HStack {
          Mark(badge, 36)
          Text(title).inscription(.watchTitle).lineLimit(2).minimumScaleFactor(0.78)
          Spacer()
          if page != .report {
            Button {
              close()
            } label: {
              Mark("close").frame(width: 44, height: 44).plaque()
            }
            .accessibilityLabel("Close")
          }
        }
        LinearGradient(colors: [.brass, .gold, .brass.opacity(0.12)], startPoint: .leading, endPoint: .trailing)
          .frame(height: 1)
        ScrollView {
          VStack(alignment: .leading, spacing: 13) {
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
              Art("loot").frame(height: 120).frame(maxWidth: .infinity)
              Text(game.campText).font(.action)
              detail(
                "Your guild worked while you were away. The next watch starts when you’re ready.")
              main("Collect & return") { game.show(nil) }
            case .abandon:
              detail(
                "Your towers and gold for this run will be lost. Guild progress stays with you.")
              main("Leave and deploy") {
                game.travel(
                  game.destination.id, vigil: game.destination.vigil, heroic: game.destination.hard,
                  confirm: false)
              }
              secondary("Keep defending") { game.show(nil) }
            }
          }.frame(maxWidth: .infinity, alignment: .leading).padding(2)
        }.id(page).scrollBounceBehavior(.basedOnSize)
      }.padding(17).plaque(radius: 20).padding(.horizontal, 16).padding(.vertical, 24)
    }
    .foregroundStyle(Color.paper)
    .font(.prose)
    .buttonStyle(PanelButton())
    .dynamicTypeSize(...DynamicTypeSize.accessibility2)
  }

  func close() { game.show(page == .help ? .options : nil) }
  func main(_ text: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) { Text(text).primaryStyle() }
  }
  func secondary(_ text: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) { Text(text).font(.action).frame(maxWidth: .infinity, minHeight: 45).plaque() }
  }
  func detail(_ text: String) -> some View {
    Text(text).font(.prose).lineSpacing(1).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
  }
  func section(_ text: String) -> some View {
    Text(text).inscription()
  }
  func update() {
    game.feedback()
    game.changed()
  }

  var atlas: some View {
    Group {
      detail(
        "\(p.clears.filter { $0 < 9 }.count) of 9 secured  •  \(p.perfect.count) flawless\nWin each road to open the next."
      )
      if p.clears.contains(2) {
        section("Endless vigil")
        detail(
          "Survive as many waves as you can. Every third wave brings a boss. Best waves held on each road"
        )
        ForEach(Land.allCases, id: \.self) { land in
          secondary(land.name + " • " + String(p.records[land] ?? 0)) {
            game.travel(land.index, vigil: true)
          }
        }
      } else {
        detail("Clear the Deep Choir to unlock endless vigils.")
      }
      ForEach(0..<12, id: \.self) { i in
        let mission = Mission(id: i)
        let land = mission.land
        let open = p.open(i)
        if i == 9 {
          section("Delves")
          detail(
            "Seven waves, two bosses and a hostile rule. Every clear yields an epic relic until the delve’s two are found. Opens after that road’s Night watch."
          )
        } else if i % 3 == 0 {
          section(mission.name)
          detail(mission.rule)
        }
        Button {
          if mission == b.mission && !b.finished { game.show(nil) } else { game.travel(i) }
        } label: {
          HStack {
            Art.map(land).resizable().scaledToFill().frame(width: 62, height: 62)
              .colorMultiply(mission.delve ? Color(red: 0.42, green: 0.36, blue: 0.66) : .white)
              .clipShape(.rect(cornerRadius: 8))
            VStack(alignment: .leading, spacing: 3) {
              Text(mission.place).font(.watchName)
              detail(
                "\(mission.waves) waves • \(mission == b.mission && !b.finished ? "Current" : mission.lord)"
              )
              if mission.delve {
                Text(land.hazard).font(.detail).foregroundStyle(Color.epic)
              }
            }
            Spacer()
            Mark(
              !open
                ? "lock"
                : p.perfect.contains(i)
                  ? "level" : p.clears.contains(i) ? "checked" : "right"
            )
            .foregroundStyle(Color.gold)
          }.padding(8).plaque(mission == b.mission)
        }.disabled(!open).opacity(open ? 1 : 0.86)
        if mission == b.mission && !b.mission.hard { detail(mission.delve ? land.depths : land.story) }
        if i < 9 && p.clears.contains(i) {
          let hero = Mission(id: i, heroic: true)
          let won = p.book.heroics.contains(i)
          let current = hero == b.mission && !b.finished
          Button {
            if current { game.show(nil) } else { game.travel(i, heroic: true) }
          } label: {
            HStack(spacing: 8) {
              Mark(won ? "victory" : "shield", 26)
                .foregroundStyle(Color.legend)
              VStack(alignment: .leading, spacing: 2) {
                Text(current ? "Heroic • Current" : "Heroic " + mission.place).font(.watchName)
                  .foregroundStyle(p.heroic(i) ? Color.legend : Color.mist)
                Text(p.heroic(i) ? land.heroic : "Opens at level 4").font(.detail)
                  .foregroundStyle(Color.mist)
              }
              Spacer()
              if p.heroic(i) && !won {
                Text("Epic rune").font(.hud).foregroundStyle(Color.epic)
              }
            }.padding(.horizontal, 10).padding(.vertical, 7).plaque(current)
          }.disabled(!p.heroic(i)).opacity(p.heroic(i) ? 1 : 0.7)
            .accessibilityLabel("Heroic \(mission.place), \(mission.name). " + (p.heroic(i) ? land.heroic : "Opens at level 4") + (won ? ". Cleared" : ""))
            .accessibilityIdentifier("heroic-\(i)")
        }
      }
    }
  }
  var heroes: some View {
    Group {
      LevelTrack(profile: p)
      detail(
        canChange
          ? "Change your hero and talents freely between waves."
          : "Finish the wave to change your hero or talents.")
      HStack {
        ForEach(Hero.allCases, id: \.self) { hero in
          Button {
            guard p.has(hero), canChange else { return }
            game.run.profile.hero = hero
            update()
          } label: {
            VStack {
              Art(hero.rawValue).frame(height: 78)
              Text(p.has(hero) ? hero.name : "Locked").font(.watchName)
            }.frame(maxWidth: .infinity).padding(.vertical, 9).plaque(p.hero == hero)
          }.disabled(!p.has(hero) || !canChange).opacity(p.has(hero) ? 1 : 0.66)
        }
      }
      if !p.has(.mage) { detail("Rescue Orrin in Thornvale and Nima at Cinder Abbey.") }
      section(p.hero.name + " • " + p.hero.spell)
      Text(p.hero.role).font(.action)
      detail(p.hero.effect)
      section("I   •   Class talent")
      ForEach(0..<2, id: \.self) { i in
        choice(p.hero.talents[i], p.hero.perks[i], p.choice == i) {
          guard canChange else { return }
          game.run.profile.talents[p.hero] = i
          update()
        }.disabled(!canChange)
      }
      section("II   •   Guild training")
      if p.rank < 2 { detail("Opens at level 2 • 25 renown") }
      ForEach(0..<2, id: \.self) { i in
        choice(
          i == 0 ? "Watchfire" : "Steward",
          i == 0 ? "Skills recharge 2s sooner." : "Earn 8 more gold after each wave.",
          p.rank >= 2 && p.training == i
        ) {
          guard canChange, p.rank >= 2 else { return }
          game.run.profile.training = i
          update()
        }.disabled(p.rank < 2 || !canChange).opacity(p.rank >= 2 ? 1 : 0.78)
      }
      ForEach(1..<3, id: \.self) { tier in
        let rank = tier == 1 ? 3 : 5
        let open = p.rank >= rank
        section(tier == 1 ? "III   •   Discipline" : "IV   •   Mastery")
        if !open { detail("Opens at level \(rank) • \((rank - 1) * 25) renown") }
        ForEach(0..<2, id: \.self) { i in
          let path = p.hero.paths[tier - 1][i]
          choice(path.name, path.perk, open && p.path(tier, is: i)) {
            guard canChange, open else { return }
            game.run.profile.choose(tier, i)
            update()
          }.disabled(!open || !canChange).opacity(open ? 1 : 0.78)
        }
      }
      section("The road ahead")
      ForEach(2...Level.cap, id: \.self) { level in
        HStack(alignment: .top) {
          Text("\(level)").font(.counter).frame(width: 26)
            .foregroundStyle(p.level >= level ? Color.gold : Color.mist)
          Text(Level.unlocks(level).joined(separator: " • "))
            .foregroundStyle(p.level >= level ? Color.paper : Color.mist)
          Spacer()
          Mark(p.level >= level ? "checked" : "lock", 19)
            .foregroundStyle(p.level >= level ? Color.gold : Color.mist)
        }.font(.detail)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("Level \(level), \(Level.thresholds[level - 1]) renown. " + Level.unlocks(level).joined(separator: ", ") + (p.level >= level ? ". Unlocked" : ". Locked"))
      }
    }
  }
  func choice(_ name: String, _ subtitle: String, _ chosen: Bool, _ action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      HStack {
        Mark(chosen ? "checked" : "socket").foregroundStyle(Color.gold)
        VStack(alignment: .leading, spacing: 4) {
          Text(name).font(.watchName)
          detail(subtitle)
        }
        Spacer()
      }.padding(11).plaque(chosen)
    }.accessibilityAddTraits(chosen ? .isSelected : [])
  }

  var forge: some View {
    Group {
      section("\(p.ore) ore  •  \(p.crafts) forged")
      detail(
        "Your guild works up to 8 hours away. Choose one profession. Winning battles and completing quests also earn ore."
      )
      ForEach(Trade.allCases, id: \.self) { trade in
        choice(trade.rawValue, trade.benefit, p.trade == trade) {
          game.run.profile.trade = trade
          update()
        }
      }
      section("Relics • \(p.owned.count) / \(Relic.allCases.count)")
      detail(
        !canChange
          ? "Finish the wave to forge or swap relics."
          : p.slots == 2
            ? "Wear two relics. Equipping moves your newest relic to the first slot. Epic relics come only from delves."
            : "Equip one relic. Forging equips it immediately. Victories can drop unowned relics, guaranteed by the third win. Clear a delve to wear two.")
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
          HStack(spacing: 10) {
            Mark("relic-" + r.rawValue, 34)
            VStack(alignment: .leading, spacing: 4) {
              Text(r.name).font(.watchName).foregroundStyle(r.epic ? Color.epic : Color.paper)
              detail(r.perk)
            }
            Spacer()
            Text(
              worn
                ? (p.item == r ? "Worn" : "Worn II")
                : owned ? "Equip" : r.epic ? "Delve" : "\(r.cost) ore"
            ).font(.hud)
              .foregroundStyle(ready ? Color.gold : Color.mist)
          }.padding(10).plaque(worn)
        }.disabled(!ready)
      }
    }
  }

  var quests: some View {
    Group {
      section("Contracts • \(p.claimed.count) / \(Quest.allCases.count)")
      detail("\(p.kills) enemies defeated on completed runs. Each contract pays 10 ore and 10 renown.")
      if let level = claimedLevel, level == p.level {
        HStack {
          Mark("level", 29)
          VStack(alignment: .leading) {
            Text("Level \(level)!").font(.watchName).foregroundStyle(Color.gold)
            Text(Level.unlocks(level).joined(separator: " • ")).font(.hud)
          }
        }.accessibilityElement(children: .combine)
      }
      ForEach(Quest.allCases, id: \.self) { q in
        let done = p.claimed.contains(q)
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
          HStack {
            VStack(alignment: .leading, spacing: 3) {
              Text(q.rawValue).font(.watchName)
              detail(q.goal)
            }
            Spacer()
            Text(done ? "Claimed" : q.met(p) ? "Claim" : "Open")
              .font(.hud).foregroundStyle(done ? Color.seaGlass : q.met(p) ? Color.gold : Color.mist)
              .layoutPriority(1)
          }.padding(12).plaque(!done && q.met(p))
        }.disabled(done || !q.met(p))
      }
      section("Codex • \(p.book.seen.count) discoveries")
      detail("First sightings of foes and reactions are recorded here, each worth 5 renown.")
      ForEach(Reaction.allCases, id: \.self) { r in
        let found = p.book.seen.contains("reaction." + r.rawValue)
        HStack(alignment: .top) {
          Mark(found ? "crit" : "unknown")
            .foregroundStyle(found ? Color.gold : Color.mist).frame(width: 24)
          VStack(alignment: .leading, spacing: 2) {
            Text(found ? r.name : "Unknown reaction").font(.watchName)
            detail(found ? r.recipe : "Two elements have yet to meet on the same foe.")
          }
        }.accessibilityElement(children: .combine)
      }
      let foes = Foe.allCases.filter { p.book.seen.contains("foe." + $0.rawValue) }
      detail("Foes met • " + (foes.isEmpty ? "none yet" : foes.map(\.name).joined(separator: ", "))
        + " (\(foes.count) of \(Foe.allCases.count))")
      section("The bell roads")
      ForEach(Land.allCases, id: \.self) { land in
        if p.open(land.index) {
          Text(land.name).font(.watchName)
          detail(land.story)
          if p.clears.contains(land.index) { detail(Mission(id: land.index).ending) }
          if p.clears.contains(land.index + 9) {
            Text(land.delve).font(.watchName).foregroundStyle(Color.epic)
            detail(land.depths + " " + Mission(id: land.index + 9).ending)
          }
        }
      }
    }
  }

  var report: some View {
    let won = b.phase == .won
    return Group {
      HStack(spacing: 10) {
        Art(won ? "loot" : "boss").frame(width: 68, height: 70)
        VStack(alignment: .leading, spacing: 4) {
          section(b.mission.place + (b.mission.hard ? " • Heroic" : "") + (won && b.lives == 12 ? " • Flawless" : ""))
          Text("\(b.kills) defeated  •  \(b.lives) gate health").font(.hud)
        }
      }
      detail(
        won
          ? b.mission.ending
          : "Build where lanes meet or cross, so one tower covers both. Pair elements for reactions, and bring sight for veiled shades. Save a skill for the boss."
      )
      if let haul = game.run.haul {
        HaulView(game: game, haul: haul).id(game.run.reward)
      } else {
        Text(game.run.reward).font(.action).foregroundStyle(Color.gold)
      }
      if won && b.mission.id < 8 && !b.mission.hard {
        let next = Mission(id: b.mission.id + 1)
        main("Next • \(next.land.name)") { game.travel(next.id) }
      } else if won && b.mission.id == 8 && !b.mission.hard {
        section("All nine roads secured")
        detail("Three delves have opened beneath the roads. Find them in the Atlas.")
      }
      secondary(won ? "Replay" : "Try again") {
        game.travel(b.mission.id, vigil: b.mission.vigil, heroic: b.mission.hard)
      }
      HStack {
        secondary("Atlas") { game.show(.atlas) }
        secondary("Runes") { game.show(.runes) }.accessibilityIdentifier("open-runes")
      }
    }
  }

  var runes: some View {
    Group {
      Label { Text(p.book.nextFind) } icon: { Mark("crit", 20) }
        .font(.hud).foregroundStyle(Color.gold)
        .padding(10).frame(maxWidth: .infinity, alignment: .leading).plaque()
      section("Sockets • \(p.book.sockets.count) of \(p.sockets)")
      detail(
        p.sockets == 0
          ? "Reach level 2 to open your first rune socket. Runes drop from victories, more often when flawless."
          : "Socket one rune per tower type. It changes every tower of that type. Swap freely between waves."
            + (p.sockets < 5 ? " Next socket at level \(Level.sockets[p.sockets])." : ""))
      ForEach(Tower.allCases, id: \.self) { t in
        HStack(spacing: 10) {
          Art(t.rawValue).frame(width: 40, height: 46)
          VStack(alignment: .leading, spacing: 2) {
            Text(t.name).font(.watchName)
            if let r = p.rune(t) {
              Text(r.name).font(.hud).foregroundStyle(r.rarity.colour)
            } else {
              Text(p.has(t) ? "Empty" : "Locked tower").font(.detail).foregroundStyle(Color.mist)
            }
          }
          Spacer()
          if let r = p.rune(t) { Mark("rune-" + r.rawValue, 33) }
        }.padding(8).plaque(p.rune(t) != nil)
          .accessibilityElement(children: .combine)
      }
      section("Collection • \(p.book.runes.count) / \(Rune.allCases.count)")
      detail(
        "Rare runes refine a tower. Epics change how it fights. Legendaries add an ability. Every rune is unique: once all are found, finds become rune dust worth ore."
          + (p.book.dust > 0 ? " Dust gathered: \(p.book.dust) ore." : ""))
      if !canChange { detail("Finish the wave to swap runes.") }
      else if p.sockets > 0 && p.book.sockets.count == p.sockets {
        detail("Tap a socketed rune below to free its slot.")
      }
      ForEach(Rune.allCases, id: \.self) { r in
        let owned = p.book.runes.contains(r)
        let set = p.socketed(r)
        let room = p.rune(r.tower) != nil || p.book.sockets.count < p.sockets
        let action = set ? "Socketed" : p.rune(r.tower) != nil ? "Swap" : room ? "Socket" : "Full"
        Button {
          game.run.profile.socket(r)
          game.feedback(set ? "click_001" : "confirmation_001", haptic: !set)
          game.changed()
        } label: {
          HStack(spacing: 10) {
            Mark(owned ? "rune-" + r.rawValue : "unknown", 35)
            VStack(alignment: .leading, spacing: 3) {
              Text(owned ? r.name : "Undiscovered \(r.rarity.name.lowercased()) • \(r.tower.name)").font(owned ? .watchName : .hud)
                .foregroundStyle(owned ? r.rarity.colour : Color.mist)
              if owned { detail(r.perk) }
            }
            Spacer()
            if owned {
              // Size for the longest state, so socketing never reflows the description.
              Text("Socketed").hidden()
                .overlay(alignment: .trailing) { Text(action) }
                .font(.hud).foregroundStyle(set ? Color.gold : Color.mist)
                .layoutPriority(1)
            }
          }.padding(10).plaque(set)
            .overlay(
              RoundedRectangle(cornerRadius: 11).stroke(
                owned && r.rarity == .legendary ? Color.legend.opacity(0.8) : .clear, lineWidth: 2))
        }.disabled(!owned || !canChange || !room)
          .accessibilityLabel(owned ? "\(r.name), \(r.rarity.name) \(r.tower.name) rune. \(action). \(r.perk)" : "Undiscovered \(r.rarity.name) \(r.tower.name) rune")
          .accessibilityHint(set ? "Remove this rune" : !room ? "Remove a socketed rune to make room" : "")
          .accessibilityIdentifier("rune-" + r.rawValue)
      }
    }
  }

  var settings: some View {
    Group {
      section(b.mission.place + " • " + b.mission.name)
      detail(b.mission.rule)
      main("Resume") { game.show(nil) }
      secondary("How to play") { game.show(.help) }
      secondary("Restart this road") { game.travel(b.mission.id, vigil: b.mission.vigil, heroic: b.mission.hard) }
      setting("Music", \.music)
      setting("Sound effects", \.sound)
      setting("Haptics", \.haptics)
      setting("Damage numbers", \.damageNumbers)
      setting("Automatic waves", \.auto)
      setting("Battery saver", \.economy)
      detail(
        "Battery saver limits battle rendering to 30 fps and reduces effects. Progress saves on this device."
      )
      section("Privacy")
      detail(
        "Elderwatch stores progress and settings locally. The game sends no data to the developer or third parties. Deleting the app removes its local save. Device backups are controlled by your iOS settings."
      )
      HStack(spacing: 10) {
        Mark("crest", 50)
        Text("Elderwatch").inscription(.watchTitle)
      }
      detail(
        "Cinzel and Alegreya Sans • SIL Open Font License\nInterface Sounds by Kenney • CC0\nOriginal fantasy illustrations created with AI assistance. No ads or purchases."
      )
    }
  }
  func setting(_ name: String, _ key: WritableKeyPath<Profile, Bool>) -> some View {
    Toggle(
      name,
      isOn: Binding(
        get: { p[keyPath: key] },
        set: { value in
          game.run.profile[keyPath: key] = value
          if key == \.music { game.soundtrack() }
          if key == \.damageNumbers && !value { game.field.numbers.clear() }
          if key == \.economy { game.field.loadMap() }
          update()
        })
    ).tint(.teal).frame(minHeight: 42)
  }
  var help: some View {
    Group {
      section("Hold the gate")
      detail(
        "Choose a tower, then tap or drag on open ground. Towers need space, can’t stand on roads or obstacles, and gain 15% reach on high ground. Only Frost can stand on water. Tap a tower to see its reach, change its aim, upgrade or sell. Selling returns all gold before wave 1 and 75% later."
      )
      detail(
        "Tap the hero during combat to cast. Auto starts the next wave after 4 seconds. It won’t build or cast for you. Menus pause combat. Away time pays guild materials in the Forge."
      )
      detail(
        "At zero hearts the gate falls. A boss reaching the gate ends the run. Win to unlock the next road. Battle gold resets on each road."
      )
      ForEach(Tower.allCases, id: \.self) { t in
        HStack {
          Art(t.rawValue).frame(width: 46, height: 54)
          VStack(alignment: .leading, spacing: 3) {
            Text(t.name).font(.watchName)
            Text("\(t.hitChance)% hit • \(t.critChance)% crit").font(.hud).foregroundStyle(Color.gold)
            detail(t.hint + "\n" + t.pathNames[0] + " → " + t.upgrades[0][2].name + "  •  "
              + t.pathNames[1] + " → " + t.upgrades[1][2].name)
          }
        }
      }
      section("Hits and critical strikes")
      detail("White numbers show health and shield damage. Larger yellow numbers mark critical strikes for \(AttackResult.criticalPercent)% damage. Burns and hazards add up into small totals.")
      detail("Each direct target rolls separately. A miss deals no damage and applies no status. Each upgrade adds 1 percentage point to crit chance on hits. Deadshot guarantees a 6× critical every fourth volley.")
      detail("Hero skills, reactions and separate ability hits always land and never roll a critical. Turn damage numbers off in Pause.")
      section("Upgrades")
      detail(
        "Every tower has two paths of three ranks. Only one path can go past rank 1, so choose a role. Tap an upgrade once to read it and again to buy. Rank 3 unlocks a signature ability."
      )
      section("Levels, runes and reactions")
      detail(
        "Renown raises your level, and every level unlocks something. Runes drop from victories and change every tower of their type once socketed. Elements react on the same foe: Ember + Frost, Storm + Frost, Storm + Ember and Dawn + Archer. Cleared roads open Heroic versions at level 4."
      )
      section("Foes and counters")
      detail(
        "Veiled shades can only be targeted by Dawn, Hawkeye archers and towers near a Revelation beacon. Frost pulses, Ember blasts, lightning hops and hero skills still hit them. Golems shrug off arrows and break into two golemlings."
      )
      ForEach(Foe.allCases, id: \.self) { f in
        HStack {
          Art(f.art).frame(width: 46, height: 54)
          detail(f.hint + " • −\(f.leak) HP")
        }
      }
    }
  }
}
