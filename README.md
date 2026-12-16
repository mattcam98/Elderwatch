# Elderwatch

An offline, portrait iPhone tower defence RPG set on the bell roads. Built in Swift with SpriteKit, SwiftUI and AVFoundation. Targets iOS 17 and later. No runtime packages, service keys or account required.

## Run

Open [Elderwatch.xcodeproj](Elderwatch.xcodeproj) in Xcode. Select the Elderwatch scheme, select an iPhone simulator and press **⌘R**. For a physical device, configure an Apple development team and a unique bundle identifier. The checked-in project is sufficient to play. If you change the target structure, update [project.yml](project.yml) and regenerate with XcodeGen 2.49 or later.

## First watch

Tap a stone **+** and choose a tower, or choose the tower first. Start with an Archer near the long upper bend and Ember in the middle. Start wave 1. Tap Bellstrike while enemies are clustered. Tap an existing tower to see its radius, change its target priority, specialise for fire rate or reach, or sell. A specialised tower can learn its signature for 80 gold: Pierce, Wildfire, Shatter, Arc or Radiance. Selling is free before wave one. Each watch has its own gold balance.

Auto starts subsequent waves after four seconds. Use 2× to speed up combat. Opening a menu pauses the field. The pause menu contains the field guide and settings. A boss reaching the gate ends the run.

- **Atlas** holds nine encounters across three roads. Win to unlock the next. Night watch adds enemy haste. Hollow oath cuts kill income. Clear the Deep Choir once for an endless vigil on any road. Each vigil has a local record and a boss every third wave.
- **Delves** open beneath each road after its Night watch. Each has seven waves, a mid-boss, a delve lord and one hostile rule: Gloom shortens tower reach, Cinders regenerates unchilled enemies and Dirge slows skills. Every clear awards the next of that delve's two epic relics, so six clears complete the set. The first delve clear opens a second relic slot.
- **Heroes** lets you freely change class, class talent, guild training and two deeper talent tiers between waves. Mara stuns, Orrin concentrates damage and Nima exploits chill. Discipline opens at rank 3 and Mastery at rank 5, each with two spell-changing choices per hero. Rank caps at five. The last three ranks grant up to 15 starting gold in total.
- **Forge** offers two offline professions. Select Mining for ore or Inscription for renown and ore. Away time accumulates in ten-minute blocks for up to eight hours per absence. Combat stays where you left it. Equip one of six forged relics, or two once a delve is cleared. Rare drops can also be crafted and duplicate drops are excluded. The six epic relics come only from delves.
- **Quests** tracks six one-time contracts and the story of the Brass Watch. The guild, characters and professions are single-player systems. There is no multiplayer server or cloud save.

## Build and verification

Run **⌘U** on the Elderwatch scheme with an iPhone simulator. [UITests](UITests/WatchTests.swift) covers tower placement in both orders, casting, pause, panels, termination and relaunch, a four-wave victory, travel, Storm unlocking and the late-game talent, relic, signature and delve screens. Tests use disposable saves. Debug builds also accept the launch arguments `-demo` for a disposable Deep Choir encounter and `-delve` for a disposable rank 5 save inside the Ashen Reliquary.

Run `Tools/check.sh` from Terminal for the model tests and 60 full balance simulations across nine missions and three delves. The table shows remaining health after each wave. Columns are Archers, Ember, an unassisted mixed build and two mixed builds with skills. Every row must have a verified winning build. Values are scripted outcomes, not human win rates.

| Area | Responsibility |
|---|---|
| [Core/World.swift](Core/World.swift) | Hand-traced roads, lore, encounters and catalogues |
| [Core/Battle.swift](Core/Battle.swift) | Fixed 30 Hz combat, targeting, collision distances, casting, boss modifiers and rewards within a wave |
| [Core/Profile.swift](Core/Profile.swift) | Unlocks, equipment, trades, ranks, quests, records and settlement |
| [Game/Game.swift](Game/Game.swift) | Session lifecycle, local JSON and backup, input, menus and feedback |
| [Game/Field.swift](Game/Field.swift) | SpriteKit terrain, actors, interpolated movement and attack effects |
| [Game/WatchView.swift](Game/WatchView.swift) and [Panels](Game/Panels.swift) | SwiftUI controls and overlays |
| [Game/Soundscape.swift](Game/Soundscape.swift) | Audio session and playback on an isolated actor |

The scene requests 60 fps in combat, 30 fps in battery saver or Low Power Mode and 20 fps in preparation. Shots, bursts and motes are sprites with pre-rendered glow textures, not glowing shape nodes, and the view ignores sibling order so draws can be batched. Menus and backgrounding pause rendering. The simulator cannot establish device frame rate or battery life. The local save in Application Support is versioned. Preserve a matching decoder and add migrations before changing the release schema. The offline clock trusts the device. There is no competitive economy.

## Production notes

Read the [eight-game comparison, engine decision and asset register](Docs/Research.md) and [release worksheet with draft store copy](Docs/Release.md). The project is a playable pre-release build. Signing, device profiling, accessibility and playtesting, artwork and brand checks, published policy and support URLs, App Store metadata and submission remain open.


[Verification record and simulator previews](Docs/Verification.md)
