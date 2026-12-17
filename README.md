# Elderwatch

An offline, portrait iPhone tower defence RPG set on the bell roads. Built in Swift with SpriteKit, SwiftUI and AVFoundation. Targets iOS 17 and later. No runtime packages, service keys or account required.

## Run

Open [Elderwatch.xcodeproj](Elderwatch.xcodeproj) in Xcode. Select the Elderwatch scheme, select an iPhone simulator and press **⌘R**. For a physical device, configure an Apple development team and a unique bundle identifier. The checked-in project is sufficient to play. If you change the target structure, update [project.yml](project.yml) and regenerate with XcodeGen 2.49 or later.

## Art and type

[Crest and icons](Docs/Preview/Insignia.png) · [Tower ranks](Docs/Preview/TowerRanks.png) · [Supply break](Docs/Preview/Supplies.png) · [Mastery in combat](Docs/Preview/Mastery.png) · [Road rewards](Docs/Preview/Rewards.png) · [Quest log](Docs/Preview/Contracts.png) · [App icon](Game/Assets.xcassets/AppIcon.appiconset/Icon.png)

[Style.swift](Game/Style.swift) defines the type scale, colours, controls and icon sizing. The interface uses warm umber surfaces, parchment text and a single brass accent. Controls are flat cards with hairline edges, and selection adds a brass edge rather than a new hue. Cinzel sets titles and section heads only. Alegreya Sans handles names, prose, actions and statistics. [Painter.swift](Game/Painter.swift) lights every facet, prop and soft shadow from one upper-left key light, follows smooth noise for rolling ground and finishes each land with a warm-to-cool grade. Battle effects use the shared palette in [Field.swift](Game/Field.swift) instead of system colours. Tools/Icon.swift passes every mark colour through one grade (22% less saturation, slight warm cast). Atlas, Heroes, Forge, Runes and Quests open as full pages above a tab bar that stays usable, with segments for their sub-pages and their progress beside the title. Tapping the open tab returns to battle. Pause, reports and prompts are dialogs sized to their content. Pages share one kit: group labels, rows, pills and segments. Runes are laid out as a tower-by-rarity grid. Tapping one opens a detail card where it is socketed or swapped. The fonts and their licences ship in the app. SpriteKit renders damage with a single signed-distance-field atlas and a shared shader. The interface uses native Dynamic Type with the existing HUD and panel limits.

All generated assets are checked in. Towers, foes, heroes and the three battlefields are low-poly models rendered in Blender; see [art direction](Docs/ArtDirection.md). To rebuild them on any machine with Blender 5.2 and Python with Pillow and numpy, run `python Tools/art.py towers all`, `python Tools/art.py foes <name>`, `python Tools/art.py heroes <name>` and `python Tools/art.py lands`; `python Tools/art.py review` writes colour, greyscale and phone-scale checks to `.art/review`. `python Tools/fx.py` renders the projectiles and draws the effect textures. On macOS, run `swift Tools/Icon.swift` for the crest and icons, `swift Tools/Type.swift` for the combat atlas and `python3 Tools/Cues.py` for the sound effects. [Asset register](Docs/Research.md#asset-register-and-shortlist).

## First watch

Choose a tower in the shop, then tap open ground, or drag to aim the ghost and its reach circle. Ground you can't build on is shaded while placing: roads, obstacles, the gate approach and, except for Frost, water. High ground adds 15% reach. Try an Archer where Thornvale's two lanes merge and Ember beside the bridge. Start wave 1. Tap Bellstrike while enemies are clustered.

Tap a tower to see its reach, cycle its aim (First, Last, Strong, Close), upgrade it or sell it. Each tower has two paths of three ranks, and only one path can go past rank 1. Tap an upgrade once to read it and again to buy it. Tap a completed path to review its ability or the path limit. Rank 1 adds a side piece, rank 2 pairs it with a matching piece and rank 3 raises a crown behind the tower. Gold diamonds count the first path and cyan diamonds count the second. Rank 3 adds an ability, such as Arrowstorm, Meteor, Hoarfrost, Solar Flare or Stormcaller. Selling is free before wave one. Each watch has its own gold balance.

Hits show small white damage numbers. Critical strikes show larger yellow numbers and deal 150% damage. A four-point glint and a short chime mark impact. Nearby crits share the effects. Sound effects and damage numbers can be switched off independently. Reduce Motion and battery saver keep the fading text and skip the glint. Tap a tower to see its hit chance, critical chance on a hit and critical damage. Each upgrade adds one percentage point of crit chance. Deadshot guarantees a 6× critical every fourth volley. The pause menu lets you hide the numbers. See [combat odds](Docs/Progression.md#hits-and-critical-strikes).

Waves arrive in two packs. A four-second gap brings 40 extra gold in waves 1–2 and 25 later. Clearing a wave pays 75 or 55 gold towards the next wave. Bosses lead the second pack. Auto waits seven seconds between waves. Use 2× to speed up combat. Opening a menu pauses the field. The pause menu contains the field guide and settings. A boss reaching the gate ends the run.

- **Atlas** holds nine encounters across three roads. Win to unlock the next. Night watch adds enemy haste. Hollow oath cuts kill income. Clear the Deep Choir once for an endless vigil on any road. Each vigil has a local record and a boss every third wave.
- **Delves** open beneath each road after its Night watch. Each has seven waves, a mid-boss, a delve lord and one hostile rule: Gloom shortens tower reach, Cinders regenerates unchilled enemies and Dirge slows skills. Every clear awards the next of that delve's two epic relics, so six clears complete the set. The first delve clear opens a second relic slot if it is still locked.
- **Heroes** lets you freely change class, class talent, guild training, two deeper talent tiers and your five-tower roster between waves. Mara stuns, Orrin concentrates damage and Nima exploits chill. Renown raises your watch level, from 1 to 15. Every level unlocks something: talent tiers, Heroic roads, rune sockets, a second relic slot, starting gold and better rune odds. The panel shows the bar, the next unlock and the full track.
- **Towers**: Archer, Ember and Frost are open from the start, Storm and Dawn follow the first two roads, and each Night watch unlocks one more: Thorn (stacking blight that stops healing), Ballista (bolts that pierce every foe on a line) and Belfry (area tolls that knock foes back, slow and support). The shop holds a roster of five, chosen between waves in Heroes › Towers. See [towers and the roster](Docs/Progression.md#towers-and-the-roster).
- **Runes** holds 24 unique runes, three per tower: rare refines, epic changes how the tower fights and legendary adds an ability, such as Galeheart's gale lance or Winter's Crown's blizzard. Each socket applies one rune to every tower of that type. Archers share a single Galeheart lance every eight seconds. Runes drop from first clears, replays, Heroic roads, delves and vigils, with bad-luck protection. The Runes panel shows how many finds remain before each rarity guarantee. Each victory ends with a haul showing the renown left to the next unlock.
- **Reactions** happen when elements meet on one foe: Ember and Frost make Thermal Shock, Storm and Frost Superconduct, Storm and Ember Overload, Dawn and Archer Pinpoint. Wardens carry shields, Wisps fly over the lanes and Menders heal their pack. First sightings enter the codex in Quests. See [Docs/Progression.md](Docs/Progression.md).
- **Heroic roads** open at level 4 for any cleared road: tougher foes, special enemies and one land rule. The first Heroic win and every Heroic win from level 10 guarantee a find, epic or better while available.
- **Forge** offers two offline professions. Select Mining for ore or Inscription for renown and ore. Away time accumulates in ten-minute blocks for up to eight hours per absence. Combat stays where you left it. Equip one of six forged relics, or two at level 7 or after a delve clear, whichever comes first. Rare drops can also be crafted and duplicate drops are excluded. The six epic relics come only from delves.
- **Quests** tracks twelve one-time contracts, the codex and the story of the Brass Watch. The guild, characters and professions are single-player systems. There is no multiplayer server or cloud save.

## Build and verification

Run **⌘U** on the Elderwatch scheme with an iPhone simulator. [UITests](UITests/WatchTests.swift) covers placement by map coordinates, a refused placement, upgrades and aim, casting, pause, panels, termination and relaunch, a four-wave victory, travel, Storm unlocking and the late-game talent, relic and delve screens, Heroic restarts, rune forecasts, tower attack percentages and the saved damage-number setting. Tests use disposable saves. Debug builds also accept the launch arguments `-demo` for a disposable Deep Choir encounter, `-delve` for a disposable save inside the Ashen Reliquary, `-haul` for a just-won road with a level-up and a legendary find, `-veteran` for a level 10 save with runes on a Heroic road, `-parade` for an arranged view of the first five tower families and `-parade2` for the Thorn, Ballista and Belfry, and `-showcase` for a staged fight with ranked towers and special foes.

Run `Tools/check.sh` from Terminal for the model tests, the [Thorn, Ballista and Belfry rules](Tests/Recruits.swift) and 231 reference simulations covering seven builds across nine missions and three delves, fresh and geared with runes, plus every Heroic road. A greedy search places each tower where it covers the most lane. The table shows remaining hearts, or the wave lost. Every mission must have at least two winning builds (three geared), and no build may be flawless everywhere. A separate 12-run check pairs Ember with Dawn and Storm, and a newcomer table runs six Thorn, Ballista and Belfry builds over the roads after each unlock. [Run pacing](Tests/RunPacing.swift) checks gold deliveries, save recovery, every tower build and combat time at rank 3. [Pacing](Tests/Pacing.swift) estimates unlocks and first finds across 5,000 seeded campaigns. See the [before and after tables](Docs/Balance.md). Values are scripted outcomes, not human win rates. Run `Tools/maps.sh <folder> --grid` to render the maps with their buildable ground.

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
| [Game/DamageNumbers.swift](Game/DamageNumbers.swift) | Outlined damage text, grouped burns and hazards, crowd limits and motion |
| [Game/WatchView.swift](Game/WatchView.swift) and [Panels](Game/Panels.swift) | SwiftUI controls and overlays |
| [Game/Rewards.swift](Game/Rewards.swift) | Level track, animated haul and loot cards |
| [Game/Soundscape.swift](Game/Soundscape.swift) | Audio session and playback on an isolated actor |

The battle HUD caps text at Large. Scrolling panels support up to Accessibility 2. Reduce Motion and battery saver simplify effects and show loot immediately. Sound, music and haptics have independent switches.

The scene requests 60 fps in combat, 30 fps in battery saver or Low Power Mode and 20 fps in preparation. Shots, bursts and motes are sprites with pre-rendered glow textures, not glowing shape nodes, and the view ignores sibling order so draws can be batched. Menus and backgrounding pause rendering. The simulator cannot establish device frame rate or battery life. The local save in Application Support is versioned. Version 1 saves keep their profile and restart the current battle on the new maps. Preserve a matching decoder and add migrations before changing the release schema. The offline clock trusts the device. There is no competitive economy.

## Production notes

Read the [eight-game comparison, engine decision and asset register](Docs/Research.md) and [release worksheet with draft store copy](Docs/Release.md). The project is a playable pre-release build. Signing, device profiling, accessibility and playtesting, artwork and brand checks, published policy and support URLs, App Store metadata and submission remain open.


[Verification record and simulator previews](Docs/Verification.md)
