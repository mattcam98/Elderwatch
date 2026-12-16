# Elderwatch

An offline, portrait iPhone tower defence RPG set on the bell roads. Built in Swift with SpriteKit, SwiftUI and AVFoundation. Targets iOS 17 and later. No runtime packages, service keys or account required.

## Run

Open [Elderwatch.xcodeproj](Elderwatch.xcodeproj) in Xcode. Select the Elderwatch scheme, select an iPhone simulator and press **⌘R**. For a physical device, configure an Apple development team and a unique bundle identifier. The checked-in project is sufficient to play. If you change the target structure, update [project.yml](project.yml) and regenerate with XcodeGen 2.49 or later.

## First watch

Choose a tower in the shop, then tap open ground, or drag to aim the ghost and its reach circle. Ground you can't build on is shaded while placing: roads, obstacles, the gate approach and, except for Frost, water. High ground adds 15% reach. Try an Archer where Thornvale's two lanes merge and Ember beside the bridge. Start wave 1. Tap Bellstrike while enemies are clustered.

Tap a tower to see its reach, cycle its aim (First, Last, Strong, Close), upgrade it or sell it. Each tower has two paths of three ranks, and only one path can go past rank 1. Tap an upgrade once to read it and again to buy it. Rank 3 adds an ability, such as Arrowstorm, Meteor, Hoarfrost, Solar Flare or Stormcaller. Selling is free before wave one. Each watch has its own gold balance.

Auto starts subsequent waves after four seconds. Use 2× to speed up combat. Opening a menu pauses the field. The pause menu contains the field guide and settings. A boss reaching the gate ends the run.

- **Atlas** holds nine encounters across three roads. Win to unlock the next. Night watch adds enemy haste. Hollow oath cuts kill income. Clear the Deep Choir once for an endless vigil on any road. Each vigil has a local record and a boss every third wave.
- **Delves** open beneath each road after its Night watch. Each has seven waves, a mid-boss, a delve lord and one hostile rule: Gloom shortens tower reach, Cinders regenerates unchilled enemies and Dirge slows skills. Every clear awards the next of that delve's two epic relics, so six clears complete the set. The first delve clear opens a second relic slot.
- **Heroes** lets you freely change class, class talent, guild training and two deeper talent tiers between waves. Mara stuns, Orrin concentrates damage and Nima exploits chill. Renown raises your watch level, from 1 to 15. Every level unlocks something: talent tiers, Heroic roads, rune sockets, a second relic slot, starting gold and better rune odds. The panel shows the bar, the next unlock and the full track.
- **Runes** holds 15 unique runes, three per tower: rare refines, epic changes how the tower fights and legendary adds an ability, such as Galeheart's gale lance or Winter's Crown's blizzard. Each socket applies one rune to every tower of that type. Runes drop from first clears, replays, Heroic roads, delves and vigils, with bad-luck protection. Each victory ends with an animated haul.
- **Reactions** happen when elements meet on one foe: Ember and Frost make Thermal Shock, Storm and Frost Superconduct, Storm and Ember Overload, Dawn and Archer Pinpoint. Wardens carry shields, Wisps fly over the lanes and Menders heal their pack. First sightings enter the codex in Quests. See [Docs/Progression.md](Docs/Progression.md).
- **Heroic roads** open at level 4 for any cleared road: tougher foes, every foe type and one land rule. The first Heroic win drops an epic or better rune.
- **Forge** offers two offline professions. Select Mining for ore or Inscription for renown and ore. Away time accumulates in ten-minute blocks for up to eight hours per absence. Combat stays where you left it. Equip one of six forged relics, or two once a delve is cleared. Rare drops can also be crafted and duplicate drops are excluded. The six epic relics come only from delves.
- **Quests** tracks twelve one-time contracts, the codex and the story of the Brass Watch. The guild, characters and professions are single-player systems. There is no multiplayer server or cloud save.

## Build and verification

Run **⌘U** on the Elderwatch scheme with an iPhone simulator. [UITests](UITests/WatchTests.swift) covers placement by map coordinates, a refused placement, upgrades and aim, casting, pause, panels, termination and relaunch, a four-wave victory, travel, Storm unlocking and the late-game talent, relic and delve screens. Tests use disposable saves. Debug builds also accept the launch arguments `-demo` for a disposable Deep Choir encounter, `-delve` for a disposable save inside the Ashen Reliquary, `-haul` for a just-won road with a level-up and a legendary find, and `-veteran` for a level 10 save with runes on a Heroic road.

Run `Tools/check.sh` from Terminal for the model tests and 231 full balance simulations: seven builds across nine missions and three delves, fresh and geared with runes, plus every Heroic road. A greedy search places each tower where it covers the most lane. The table shows remaining hearts, or the wave lost. Every mission must have at least two winning builds, and no build may be flawless everywhere. Values are scripted outcomes, not human win rates. Run `Tools/maps.sh <folder> --grid` to render the maps with their buildable ground.

| Area | Responsibility |
|---|---|
| [Core/Map.swift](Core/Map.swift) | Lanes, water, chasms, high ground, obstacles and placement rules for each map |
| [Core/Arsenal.swift](Core/Arsenal.swift) | Towers, upgrade paths, aims and placed towers |
| [Core/World.swift](Core/World.swift) | Foes, lore, encounters and catalogues |
| [Core/Battle.swift](Core/Battle.swift) | Fixed 30 Hz combat, statuses, abilities, targeting, casting, boss modifiers and rewards within a wave |
| [Core/Profile.swift](Core/Profile.swift) | Unlocks, equipment, trades, levels, quests, records, rune drops and settlement |
| [Core/Loot.swift](Core/Loot.swift) | Rarities, runes, the level track, reactions and the haul |
| [Game/Game.swift](Game/Game.swift) | Session lifecycle, local JSON and backup, input, menus and feedback |
| [Game/Painter.swift](Game/Painter.swift) | Procedural low-poly map painting with CoreGraphics |
| [Game/Field.swift](Game/Field.swift) | SpriteKit terrain, towers, placement ghost, actors, interpolated movement and attack effects |
| [Game/WatchView.swift](Game/WatchView.swift) and [Panels](Game/Panels.swift) | SwiftUI controls and overlays |
| [Game/Rewards.swift](Game/Rewards.swift) | Level track, animated haul and loot cards |
| [Game/Soundscape.swift](Game/Soundscape.swift) | Audio session and playback on an isolated actor |

The scene requests 60 fps in combat, 30 fps in battery saver or Low Power Mode and 20 fps in preparation. Shots, bursts and motes are sprites with pre-rendered glow textures, not glowing shape nodes, and the view ignores sibling order so draws can be batched. Menus and backgrounding pause rendering. The simulator cannot establish device frame rate or battery life. The local save in Application Support is versioned. Version 1 saves keep their profile and restart the current battle on the new maps. Preserve a matching decoder and add migrations before changing the release schema. The offline clock trusts the device. There is no competitive economy.

## Production notes

Read the [eight-game comparison, engine decision and asset register](Docs/Research.md) and [release worksheet with draft store copy](Docs/Release.md). The project is a playable pre-release build. Signing, device profiling, accessibility and playtesting, artwork and brand checks, published policy and support URLs, App Store metadata and submission remain open.


[Verification record and simulator previews](Docs/Verification.md)
