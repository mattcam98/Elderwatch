import SwiftUI

struct Panels: View {
  @ObservedObject var game: Game
  let page: Page
  private var p: Profile { game.run.profile }
  private var b: Battle { game.run.battle }
  private var canChange: Bool { b.phase != .fighting }
  private var title: String {
    switch page {
    case .options: return "Watch paused"
    case .atlas: return "The bell roads"
    case .guild: return "The Brass Watch"
    case .forge: return "Guild forge"
    case .journal: return "Quest log"
    case .report:
      return b.mission.vigil ? "Vigil ended" : b.phase == .won ? "Road secured" : "The gate fell"
    case .camp: return "While away"
    case .help: return "Field guide"
    case .abandon: return "Leave this watch?"
    }
  }

  var body: some View {
    ZStack {
      Color.black.opacity(0.65).ignoresSafeArea().onTapGesture { close() }
      VStack(spacing: 10) {
        HStack {
          Text(title).font(.system(size: 25, weight: .bold, design: .serif)).foregroundStyle(
            Color.gold)
          Spacer()
          if page != .report {
            Button {
              close()
            } label: {
              Image(systemName: "xmark").frame(width: 44, height: 44).plaque()
            }
            .accessibilityLabel("Close")
          }
        }
        Divider()
        ScrollView {
          VStack(alignment: .leading, spacing: 13) {
            switch page {
            case .atlas: atlas
            case .guild: heroes
            case .forge: forge
            case .journal: quests
            case .options: settings
            case .report: report
            case .help: help
            case .camp:
              Art("loot").frame(height: 120).frame(maxWidth: .infinity)
              Text(game.campText).font(.headline)
              detail(
                "Your guild worked while you were away. The next watch starts when you’re ready.")
              main("Collect & return") { game.show(nil) }
            case .abandon:
              detail(
                "Your towers and gold for this run will be lost. Guild progress stays with you.")
              main("Leave and deploy") {
                game.travel(game.destination.id, vigil: game.destination.vigil, confirm: false)
              }
              secondary("Keep defending") { game.show(nil) }
            }
          }.frame(maxWidth: .infinity, alignment: .leading).padding(2)
        }.scrollBounceBehavior(.basedOnSize)
      }.padding(17).plaque(radius: 20).padding(.horizontal, 16).padding(.vertical, 24)
    }
    .foregroundStyle(Color.paper)
    .font(.subheadline)
  }

  func close() { game.show(page == .help ? .options : nil) }
  func main(_ text: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) { Text(text).primaryStyle() }
  }
  func secondary(_ text: String, _ action: @escaping () -> Void) -> some View {
    Button(action: action) { Text(text).bold().frame(maxWidth: .infinity, minHeight: 45).plaque() }
  }
  func detail(_ text: String) -> some View {
    Text(text).foregroundStyle(Color.mist).fixedSize(horizontal: false, vertical: true)
  }
  func section(_ text: String) -> some View {
    Text(text).font(.system(size: 19, weight: .bold, design: .serif)).foregroundStyle(Color.gold)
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
              Text(mission.place).font(.headline)
              detail(
                "\(mission.waves) waves • \(mission == b.mission && !b.finished ? "Current" : mission.lord)"
              )
              if mission.delve {
                Text(land.hazard).font(.caption).foregroundStyle(Color.epic)
              }
            }
            Spacer()
            Image(
              systemName: !open
                ? "lock.fill"
                : p.perfect.contains(i)
                  ? "star.fill" : p.clears.contains(i) ? "checkmark.seal.fill" : "chevron.right"
            )
            .foregroundStyle(Color.gold)
          }.padding(8).plaque(mission == b.mission)
        }.allowsHitTesting(open).opacity(open ? 1 : 0.78)
        if mission == b.mission { detail(mission.delve ? land.depths : land.story) }
      }
    }
  }
  var heroes: some View {
    Group {
      section("Rank \(p.rank)  •  \(p.renown) renown")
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
              Text(p.has(hero) ? hero.name : "Locked").bold()
            }.frame(maxWidth: .infinity).padding(.vertical, 9).plaque(p.hero == hero)
          }.allowsHitTesting(p.has(hero) && canChange).opacity(p.has(hero) ? 1 : 0.66)
        }
      }
      if !p.has(.mage) { detail("Rescue Orrin in Thornvale and Nima at Cinder Abbey.") }
      section(p.hero.name + " • " + p.hero.spell)
      Text(p.hero.role).bold()
      detail(p.hero.effect)
      section("I   •   Class talent")
      ForEach(0..<2, id: \.self) { i in
        choice(p.hero.talents[i], p.hero.perks[i], p.choice == i) {
          guard canChange else { return }
          game.run.profile.talents[p.hero] = i
          update()
        }.allowsHitTesting(canChange)
      }
      section("II   •   Guild training")
      if p.rank < 2 { detail("Opens at rank 2 • 25 renown") }
      ForEach(0..<2, id: \.self) { i in
        choice(
          i == 0 ? "Watchfire" : "Steward",
          i == 0 ? "Skills recharge 2s sooner." : "Earn 8 more gold after each wave.",
          p.rank >= 2 && p.training == i
        ) {
          guard canChange, p.rank >= 2 else { return }
          game.run.profile.training = i
          update()
        }.allowsHitTesting(p.rank >= 2 && canChange).opacity(p.rank >= 2 ? 1 : 0.78)
      }
      ForEach(1..<3, id: \.self) { tier in
        let rank = tier == 1 ? 3 : 5
        let open = p.rank >= rank
        section(tier == 1 ? "III   •   Discipline" : "IV   •   Mastery")
        if !open { detail("Opens at rank \(rank) • \((rank - 1) * 25) renown") }
        ForEach(0..<2, id: \.self) { i in
          let path = p.hero.paths[tier - 1][i]
          choice(path.name, path.perk, open && p.path(tier, is: i)) {
            guard canChange, open else { return }
            game.run.profile.choose(tier, i)
            update()
          }.allowsHitTesting(open && canChange).opacity(open ? 1 : 0.78)
        }
      }
      detail("Ranks 3–5 add 5 starting gold each. Rank 5 is the cap.")
    }
  }
  func choice(_ name: String, _ subtitle: String, _ chosen: Bool, _ action: @escaping () -> Void)
    -> some View
  {
    Button(action: action) {
      HStack {
        Image(systemName: chosen ? "checkmark.circle.fill" : "circle").foregroundStyle(Color.gold)
        VStack(alignment: .leading, spacing: 4) {
          Text(name).bold()
          detail(subtitle)
        }
        Spacer()
      }.padding(11).plaque(chosen)
    }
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
            Image(systemName: r.symbol).font(.title2).frame(width: 29)
              .foregroundStyle(r.epic ? Color.epic : Color.gold)
            VStack(alignment: .leading, spacing: 4) {
              Text(r.name).bold().foregroundStyle(r.epic ? Color.epic : Color.paper)
              detail(r.perk)
            }
            Spacer()
            Text(
              worn
                ? (p.item == r ? "Worn" : "Worn II")
                : owned ? "Equip" : r.epic ? "Delve" : "\(r.cost) ore"
            ).font(.caption.bold())
              .foregroundStyle(ready ? Color.gold : Color.mist)
          }.padding(10).plaque(worn)
        }.allowsHitTesting(ready)
      }
    }
  }

  var quests: some View {
    Group {
      section("Contracts • \(p.claimed.count) / \(Quest.allCases.count)")
      detail("\(p.kills) enemies defeated on completed runs. Claim 10 ore per contract.")
      ForEach(Quest.allCases, id: \.self) { q in
        let done = p.claimed.contains(q)
        Button {
          game.run.profile.claim(q)
          game.feedback("confirmation_001")
          game.changed()
        } label: {
          HStack {
            VStack(alignment: .leading, spacing: 3) {
              Text(q.rawValue).bold()
              detail(q.goal)
            }
            Spacer()
            Text(done ? "Claimed" : q.met(p) ? "Claim" : "Open").foregroundStyle(Color.gold)
          }.padding(12).plaque(!done && q.met(p))
        }.allowsHitTesting(!done && q.met(p))
      }
      section("The bell roads")
      ForEach(Land.allCases, id: \.self) { land in
        if p.open(land.index) {
          Text(land.name).bold()
          detail(land.story)
          if p.clears.contains(land.index) { detail(Mission(id: land.index).ending) }
          if p.clears.contains(land.index + 9) {
            Text(land.delve).bold().foregroundStyle(Color.epic)
            detail(land.depths + " " + Mission(id: land.index + 9).ending)
          }
        }
      }
    }
  }

  var report: some View {
    let won = b.phase == .won
    return Group {
      Art(won ? "loot" : "boss").frame(height: 132).frame(maxWidth: .infinity)
      section(b.mission.place + (b.lives == 12 ? " • Flawless" : ""))
      detail(
        won
          ? b.mission.ending
          : "Build where lanes meet or cross, so one tower covers both. Mix damage types, and bring sight for veiled shades. Save a skill for the boss."
      )
      Text("\(b.kills) defeated  •  \(b.lives) gate health").bold()
      Text(game.run.reward).font(.headline).foregroundStyle(Color.gold)
      if won && b.mission.id < 8 {
        let next = Mission(id: b.mission.id + 1)
        main("Next • \(next.land.name)") { game.travel(next.id) }
      } else if won && b.mission.id == 8 {
        section("All nine roads secured")
        detail("Three delves have opened beneath the roads. Find them in the Atlas.")
      }
      secondary(won ? "Replay" : "Try again") { game.travel(b.mission.id, vigil: b.mission.vigil) }
      secondary("Open Atlas") { game.show(.atlas) }
      secondary("Visit forge") { game.show(.forge) }
    }
  }

  var settings: some View {
    Group {
      section(b.mission.place + " • " + b.mission.name)
      detail(b.mission.rule)
      main("Resume") { game.show(nil) }
      secondary("How to play") { game.show(.help) }
      secondary("Restart this road") { game.travel(b.mission.id, vigil: b.mission.vigil) }
      setting("Music", \.music)
      setting("Sound effects", \.sound)
      setting("Haptics", \.haptics)
      setting("Automatic waves", \.auto)
      setting("Battery saver", \.economy)
      detail(
        "Battery saver limits battle rendering to 30 fps and reduces effects. Progress saves on this device."
      )
      section("Privacy")
      detail(
        "Elderwatch stores progress and settings locally. The game sends no data to the developer or third parties. Deleting the app removes its local save. Device backups are controlled by your iOS settings."
      )
      section("Elderwatch")
      detail(
        "Interface Sounds by Kenney • CC0\nOriginal fantasy illustrations created with AI assistance. No ads or purchases."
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
          detail(
            t.name + " • " + t.hint + "\n" + t.pathNames[0] + " → " + t.upgrades[0][2].name + "  •  "
              + t.pathNames[1] + " → " + t.upgrades[1][2].name)
        }
      }
      section("Upgrades")
      detail(
        "Every tower has two paths of three ranks. Only one path can go past rank 1, so choose a role. Tap an upgrade once to read it and again to buy. Rank 3 unlocks a signature ability."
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
