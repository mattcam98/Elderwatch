# Verification record • 16 December 2026

Built with Xcode 27.2 on Apple silicon. The selected simulator was iPhone 17 with iOS 27.0. Verification used local debug and unsigned device builds. No Apple account, production signing key or external distribution was used.

## The Long Watch, champions and the Elder rite • 19 December 2026

What was run, on the Mac (M1 Pro, Swift 6.4) and the iPhone 17e simulator, and what it showed.

| Check | Result |
|---|---|
| `Tools/check.sh` before any change | Exit 0. Kept as the baseline |
| `Tools/check.sh` after the last change | Exit 0. Every line the baseline printed is printed again unchanged; the only new lines are the March suite's. Bench 0.09 to 0.10 ms mean a step, as before |
| `Tools/same.sh 5fecfb6 40000` after the last change | 108 scripted battles (roads, delves, Heroic roads, vigils and training yards with four rune sets) end in the same state to the bit on the rules before this pass and on the working copy. A reviewer's wider set of 486 battles, with gear, all 24 runes and saves mid-battle, also matched before the last round of fixes |
| [Tests/March.swift](../Tests/March.swift) | Passes in debug and optimised builds. A whole forty-wave watch played twice ends identically to the byte; 25 further debug runs of the suite passed |
| `Tools/lab.sh --long --runs 8 --seed-base 200` | 384 watches on seeds no number was chosen on, no stalled wave, score 0.31 against 1.73 for the first-guess numbers. [Tables](Balance.md#the-long-watch--19-december-2026) |
| `Tools/lab.sh --runs 3 --kits fresh,geared` and `--paths` | 576 and 936 watches on the roads, no stalled wave, the same win rates before and after the lab's reporting changes. Reports only |
| The lab's own arguments | A misspelt bot, an unknown flag, an unfinished `--tuning`, and a Heroic Long Watch each exit 2 with a message instead of scoring zero |
| `xcodebuild ... build`, Debug, simulator | Succeeded, no warnings from the game's sources |
| `xcodebuild test -only-testing:ElderwatchUITests/WatchTests` | 11 tests, 0 failures, 631 s, in one run after the last change to the rules. Five are new: a Long Watch at wave 20 with the Elder rite read, bought and refused; the Atlas rows; champions at wave 35 and the codex; the Haste and Resolve chip on all three lands; a watch that survives termination and relaunch |

Screens looked at, from the UI tests' attachments: the Atlas rows, the HUD at waves 20, 30 and 35 on each land, the two-champion preview row, each state of the rite button (too early, needs a path, ready, armed, too poor, taken, held by another), the leave sheet with its forfeit warning, the champions in the codex, the field guide's Long Watch topic and a restored watch after relaunch.

Two independent reviews read the rules diff and the app diff without the author's notes, and a third read the fixes and the lab and replayed the balance tables on other seeds. Their findings and the fixes are listed in [Progress](Progress.md#what-the-reviews-found-and-what-changed).

### Targets missed

Measured, and not met. [Balance](Balance.md#the-long-watch--19-december-2026) has the detail.

- A Warden who has just opened a watch holds it 16 times in 96 in the lab, against a target of 3 in 10, and never on Thornvale.
- For a Warden from the end of the campaign, waves 38 and 39 take 57 to 68% of the hearts lost, against a target of no wave over 30%.
- First upgrade on wave 1 and first path commit on wave 2 to 3, against the brief's 2 to 3 and 6 to 10. The opening is shared with the roads and was not changed.

### Not verified

- **A device.** Nothing in this pass ran on a phone. 3× speed, the champion rings and the Elder crown have not been profiled; `-stress` still measures 2× without them. The sprites are drawn from the existing pre-rendered textures, with no new shape or glow nodes.
- **Human play.** The Long Watch numbers come from bots. No person has played forty waves of it.
- **The held and fallen report screens** of a Long Watch, and the Held mark on an Atlas row, were read as code but not reached in a UI test: a full watch is 20 minutes of combat.
- **The field guide's line on the bell** was added after the screenshots were taken and has not been looked at on screen.
- **Reduce Motion and battery saver** paths for the new visuals were read, not run.
- **A phone narrower than 390 points.** None is installed. The tower row with the rite button is tight at 390.
- **Optuna.** It is not installed here, so `Tools/tune.py` ran its built-in search throughout and its Optuna branch has never run.
- **Two rules read but not played by a test**: a thorn patch laid by an Elder carrying the Elder's rot, and Freeze on heavies under Resolve.
- **One unexplained failure.** A single debug build of the March suite failed its replay check five times running; a rebuild from the same sources passed, as did 25 more runs. The check now names the first field that differs.
- A momentary overlap that predates this pass shows in two screenshots: the red "Boss approaches" callout crosses the boss's name plate for a second as the boss enters.

## Frost ice on chilled foes • 17 December 2026

Made on a Windows 11 PC with Swift 6.4 for Windows (Foundation only) and Blender 5.2. No Mac, simulator or device was available.

Chilled foes now wear ice that grows with the Frost tower's rank: a light rime with glints (base and rank 1, and every non-Frost chill), knee-high crystal clusters (rank 2 on either path), and an ice collar with tall flank shards (rank 3). `Unit.frostRank` records the highest Frost rank behind the current chill and resets when a new chill starts after the last one ran out. It is optional, so older battles decode. The art is one Blender strip, `Game/Art/chill.png` (`Tools/Blender/foes/chill.py`, `python Tools/fx.py chill`), loaded into the foe atlas. `Field.chill` adds it as a still child of the foe's body the first time the foe is chilled and swaps or hides its texture when the tier changes, so it flips with the foe, runs no actions and draws in the foe atlas's batch.

Verified here:

- All six `Tools/check.sh` suites pass. Rules and Recruits passed in the shared folder. Balance stopped there on another session's unfinished rises removal, so Balance, Pacing, RunPacing and Bench were run on a copy of the last commit with only this pass's `Core/Battle.swift` change. A new Rules case checks that a base Frost tower records rank 0, a B2 tower rank 2 and an A3 B1 tower rank 3, and that a battle saved without the key decodes with the chill intact.
- `.art/review/chill-vale.png`, `chill-abbey.png` and `chill-vault.png` place every foe plain and at each tier with the body tinted as Field tints it. At a 390-point phone's 1x the three tiers read apart on all three lands, and tier 3 is obvious on every foe.
- `swiftc -parse Game/Field.swift` passes. `chill.png` is registered in the Xcode project with `Tools/pbx.py`.

Still needs a Mac build:

- Type-checking `Field.swift`: the new `Actor.ice` and `iceTier` fields, `Field.chill` and the atlas loader for `chill.png`.
- On a phone: the ice sits on each foe's feet (anchor `chillGround`, 26/112) and flips with leftward lanes. The Warden, Ram, boss and flying shades need a look, since the ice is scaled to the body width, not each foe's model.
- Frame cost in a crowded fight with a B2 or A3 Frost tower chilling most of the lane (`-meter`). The ice should not add draw calls, because it shares the foe atlas and blend mode. If a foe stands within about 7 points of depth behind another, its ice can draw over the nearer foe's body; check that this is not noticeable.

## One Warden, no heritage choice • 17 December 2026

Made on a Windows 11 PC with Swift 6.4 for Windows (Foundation only). No Mac, simulator or device was available.

The Human, Briarfolk and Riverborn choice is gone. There is one Warden (Mara until renamed, the `knight` portrait), and the skill comes only from the equipped weapon, as before; a profile without gear falls back to the starter bell. The `Look` type and `Profile.look` are removed, version 2 migration keeps its own `Legacy.Hero`, and the unused `ranger` and `mage` portraits, their Blender scripts and their four project entries each are deleted.

Verified here:

- Rules and Recruits pass on the live tree. Balance, Pacing, RunPacing and Bench pass on a copy of the last commit with only this pass's `Core/Gear.swift` and `Core/Profile.swift`. On the live tree, Balance trips on the in-progress rises removal, which changes no lineage code. A new Rules case loads a version 3 save that still stores `look: "mage"` with a bow equipped and a custom name: it decodes, keeps the gear and name, and casts Volley. The version 2 migration case now expects the default name instead of a heritage name.
- `swiftc -parse` passes on `Game/Panels.swift`, `Game/WatchView.swift` and `Game/Game.swift`. No UI test touched the heritage buttons.

Still needs a Mac build:

- Type-checking the SwiftUI changes: the Gear tab without the heritage row, the name field placeholder from `wardenName`, and the "Level N Warden • spell" line under the portrait.
- The project file after removing `ranger.png` and `mage.png` by hand: confirm Xcode opens it and the bundle has no missing resources.
- The UI test suite, and a look at the Gear tab and skill button on a phone.

## Playtest fixes: tab switching, damage on impact, real map edges • 17 December 2026

Made on a Windows 11 PC with Swift 6.4 for Windows (Foundation only) and Blender 5.2. No Mac, simulator or device was available.

Verified here:

- Rules, Recruits, Balance, Pacing, RunPacing and Bench pass. They were run on a copy of the last commit with only this pass's `Core/` and `Tests/` changes, because other work was in progress in the same folder. A new Rules case checks that an arrow leaves the foe untouched on the tick it is loosed and hurts it on landing. The existing one-tick combat checks now wait for shots to land. Balance results are in [Balance](Balance.md#damage-on-impact--17-december-2026).
- The three land bakes are 1526 × 1448: the board plus 220 points of real terrain on each side. The Vale road and river run on past the board. The Vault's edge pool stops at the cave wall. Inside the board the paintings match the previous bake apart from render noise, except near the side edges, which are no longer darkened.
- `Field.swift`, `DamageNumbers.swift` and `WatchView.swift` parse. They were not type-checked.

Needs a Mac, simulator or iPhone:

- Tab switching: moving between bottom tabs should swap the page at once, with no flash of the battle behind it. Opening or closing the tab layer still fades.
- Shots: damage numbers, hit flashes and health bars should change as each arrow, thorn, bolt or shell arrives, and foes should die on impact. Ember shells, Meteor and Arrowstorm should land on the pack rather than behind it.
- Map edges: on an iPhone SE, 13 mini, 17 and 17 Pro Max, the field's sides should show continuous terrain, with no mirror and no dimmed band.

## Warden sheet, bag and materials • 17 December 2026

Made on a Windows 11 PC with Swift 6.4 for Windows (Foundation only) and Blender 5.2. No Mac, simulator or device was available.

Verified here:

- New Rules cases (`Rules.stash`) cover materials paid at settlement (one per 10 kills, three more for a win, in the road's land, nothing extra for a loss under 10 kills), every stat having a material, reforging (refused without enough material, for a stat already on the item, for a line that does not exist, and for Affinity without a tower), Affinity choosing and retuning its tower, reforging a worn piece changing the battle's stat totals, the stash surviving a save round trip, and `Profile.sheet` matching the battle's own range and damage formulas.
- `bash Tools/check.sh` passes all six suites, run together with the projectile-flight and portal work in the same working tree. Combat numbers did not change, so Balance needed no new targets. Pacing is unchanged, because materials are a new currency and do not feed renown or ore.
- Material icons for Briar Resin, Cinder Ash and Choir Silver were rendered with the Blender pipeline (`Tools/Blender/heroes/mat-*.py`, `python Tools/art.py heroes mat-vale`), checked next to the gear icons on the panel colour, and registered with `Tools/pbx.py` next to `gear-helm.png`.
- `Game/Panels.swift` parses with the Swift compiler. An independent read of the change looked for type and API errors. It found no errors. On its advice, one long accessibility-label expression in `wornSlot` was split into separate `let` constants.

Needs a Mac, simulator or iPhone:

- Building `Game/Panels.swift`: the paper-doll Gear page, the sectioned sheet, the bag grid with filters, the sort menu and materials, and the reforge picker in the item card. None of it was type-checked.
- Running `testDelveScreens`. It still looks for the "Thaw" text, a "Charm II, …" slot, the lantern in the bag and the Wear and Salvage buttons, all of which the new layout keeps.
- Layout at phone width. The bag grid uses six 50-point columns (336 points), which should fit a 375-point phone inside the page padding. Check it at the largest accessibility text size, the portrait column between two slot columns, and the tower rows' four numbers on one line.
- The material icons at 50-point and 22-point sizes on the panel colour.
- Human playtests: whether players find reforging (it is behind a tap on a stat line), whether 2–6 materials per reforge against about 6 per win feels right, and whether the tower numbers on the sheet make the stats easier to understand.

## High ground removed • 17 December 2026

The circular rises (high ground, +15% tower range) are gone from all three maps. Their data is removed from `Core/Map.swift`. The help text on the Warden sheet and in the guide, the README, `Docs/Progression.md` and `Docs/Research.md` no longer mention high ground. Rules now checks that no land has a rise, in place of the old reach test. The three land JPEGs were re-baked from a fresh `MapExport` (`python Tools/art.py lands`) and checked at phone size: no platforms remain. The rise code (`Ground.rise`, the 15% in `Battle.reach`, `Painter.rises`, the land bake's rise shaping) is left in place but unused, so a future map could bring high ground back. Balance and RunPacing then needed two follow-ups, recorded in [Balance](Balance.md): Tithe pays 40 instead of 45, and the RunPacing Night watch script builds its first tower at (640, 560) instead of on the old rise. `Docs/Preview/Maps` still shows the old rises until `Tools/maps.sh` is run on a Mac.

## Floating road-start portals • 17 December 2026

Made on a Windows 11 PC with Swift 6.4 for Windows (Foundation only). No Mac, simulator or device was available. This replaces the stone gates: each road now starts at a clean floating portal with no border.

Verified here:

- `Tools/fx.py` draws `fx-portal`, an upright oval with a flickering white-hot rim around a deep, nearly opaque violet heart. `fx-swirl` turns inside it. The stone gate model (`Tools/Blender/lands/portal.py`) and its six images are deleted and removed from the Xcode project. `fx-portal.png` is registered with `Tools/pbx.py`.
- Each portal floats 84 × 110 points at the first point of its road where all of it shows: 116 points below the top edge, or 24 in from a side. Foes come out of it as soon as they reach the board. `python Tools/art.py portals` composites every land with one goblin hidden behind a portal and one stepping out. These were checked at board size and at a 390-point phone's 1x on Thornvale, Cinder Abbey and The Deep Choir. On a road that enters from a side, the portal is drawn turned (45% width). Abbey's two roads share one portal. Flyers start from the same entries.
- `Game/Field.swift` parses and `Tools/check.sh` passes. The map paths and foe spawn points are unchanged.

Needs a Mac, simulator or iPhone:

- Building `Field.drawPortals`. It uses the same `glow` textures as the field's effects, but it has not been type-checked.
- Seeing it in motion. Portals sort with foes at `5 + y / 1500`, so a foe should stay hidden behind the portal and step out of it. The swirl should turn every 6 s, the portal should bob 4 points, the light on the road should pulse and sparks should rise off the rim. With Reduce Motion it all holds still.
- Foes still spawn 40 points off the board, so each one walks for under a second before it shows. A foe wider than the portal may peek past its sides while it is behind.

## The Warden's gear • 17 December 2026

Verified on a Windows 11 PC with Swift 6.4 for Windows (Foundation only) and Blender 5.2. No Mac, simulator or device was available for this pass.

Verified here:

- `Tools/check.sh` passes all six suites. New Rules cases cover every gear rule: slots by level, equip, unequip and salvage, the full bag, commissions, stat values by rarity and item level, each stat in combat, all four sets at two and three pieces, the three weapons and their effects, boss loot and set-piece targeting, seeded drops that never touch combat rolls, rarity odds over 10,000 rolls, finds kept after a defeat, the training yard dropping nothing, save round trips and a version 2 save (a mage with a talent, discipline and relics) migrating once into a Thaw staff, worn charms and a bag.
- Balance meets every route minimum with the gear each road expects ([Balance](Balance.md#the-wardens-gear--17-december-2026)). Pacing puts the first full set on the sixth win. RunPacing's eighteen paths still reach rank 3 by wave 3 or 4.
- Gear icons for the bell, bow, staff, helm, gloves and mantle were rendered with the Blender pipeline, checked at full size and at row size on the panel colour, and registered with `Tools/pbx.py`. Charms reuse the relic marks.
- Every changed app and UI test source parses with the Swift compiler. They were not type-checked.
- An independent read of the Game/ and UITests changes found one build break: `Core/Gear.swift` was missing from the checked-in Xcode project. It is now registered by hand, mirroring `Loot.swift`, the same entries XcodeGen writes. That read also found the tower card's crit leaving out gear Precision (the delve UI test now expects 12%), Salvage working mid-wave, a stale salvage confirmation and three label issues. All of them are fixed.

Needs a Mac, simulator or iPhone:

- Building Game/ and UITests/: the Warden tab (Gear, Bag, Towers, Levels), the forge's commissions, the haul's gear rows, the `.loot` glint on the field and the finds counter in the HUD.
- Running the UI tests. `testDelveScreens` now checks the migrated Warden, the bag's Wear and Salvage buttons and the forge's commissions.
- A version 2 save made by the previous build opening on device: heroes, talents and relics should become gear, and a battle saved mid-wave should continue.
- How the new icons, the uncommon green and the drop glint read at phone size, and whether a legendary find feels special enough.
- Human playtests: whether the bag and comparison are understood without help, whether 30 bag slots are enough, and whether found gear feels worth having on Heroic roads, where foes are tougher to match it.

## Native iPhone pass • 17 December 2026

Xcode 27.3 (27C47) on a MacBook Pro. Physical device: iPhone 16 Pro (iOS 27.3) over Wi-Fi with a development signature. Simulator: iPhone 17 (iOS 27.0). Simulator figures are marked; every frame-time, memory and thermal figure below was measured on the iPhone.

The worst case is the debug `-stress` fight: Deep Choir, 16 towers of all eight kinds at ranks 3/1 or 1/3, 130 foes with 4,000 health kept on the road, 2× speed. `-meter` prints frame pacing, update cost, node count, memory footprint and thermal state every ten seconds. Device builds for measurement were Debug with `-O` so the debug scenarios stay available.

| Measure (iPhone 16 Pro, `-stress`) | Before this pass | After |
|---|---|---|
| Frame rate | 59.8 fps | 59.6–60.0 fps |
| Frame p95 | 16.67 ms | 16.67 ms |
| Frame p99 | 34–39 ms | 16.67 ms in most windows; at most 33 ms over 5.5 min |
| Update p50 / p99 | 1.07 / 11–14 ms | 0.78 / 7–9 ms |
| SwiftUI share of samples (Time Profiler) | 16% | 6.7% |
| Instruments Animation Hitches, 25 s | not taken | 1 hitch (16.7 ms) |
| First foes of a battle (`-demo`) | 31 ms update spike | none over 13 ms |
| Memory footprint over 5.5 min | not taken | 127–128 MB, flat |
| Thermal state over 5.5 min | not taken | Nominal throughout |
| Launch to first frame (App Launch) | not taken | about 0.21 s |

- Time Profiler (two 20 s captures) attributed the hitches to: full SwiftUI re-evaluation at up to 10 Hz, about 130 repeating walk-cycle actions, per-hit `SKAction` construction, `UIColor.description` string keys for glow textures, autosave encoding (7–8 ms with 130 foes) on the main thread and a first-wave atlas decode. Each was fixed and re-measured (see the commit log for this pass).
- Frame spikes of 40–90 ms seen in `-meter` logs came from streaming the console over Wi-Fi. They did not appear in the Instruments hitch trace, which records without the console.
- Leaks: the Instruments Leaks template over 45 s of `-stress` found no leaks. Objects allocated after the first five seconds are SpriteKit effects that were still on screen when the trace ended and an audio-session thread stack.
- Draw calls (Simulator overlay `-draws`): 221 draws for about 1,130 nodes in `-stress`. Every walk frame now comes from one runtime atlas, and health bars and fills sit in their own depth bands.
- Lifecycle on the Simulator: sending the app home mid-wave reopens it behind the pause menu (new UI test `testInterruptionPauses`), and a relaunch from a mid-wave save opens paused (updated `testDefense`). The While Away card also holds the fight until it is dismissed.
- UI tests on iPhone 17 Simulator: 6 of 6 passed (`testDefense`, `testInterruptionPauses`, `testThornvaleCampaign`, `testMastery`, `testDelveScreens`, `testRewardsAndRunes`). `Tools/check.sh` passed on macOS in 2 min 28 s; `Core/` and `Tests/` did not change in this pass.
- Release: a signed Release archive builds (12 MB app, iOS 17.0 minimum, version 1.0.0 build 1, strategy games category). Export for App Store Connect stops at "No Accounts": Xcode has no signed-in Apple account, and the team only holds 7-day personal provisioning profiles. Nothing was uploaded or distributed.

Not verified in this pass:

- Other iPhone sizes. Simulators for iPhone SE (3rd generation), 13 mini and 17 Pro Max were created, but Simulator access was not granted while you were away. Sizes were checked by calculation (see [Progress](Progress.md#native-iphone-pass-macbook-17-december-2026)).
- Older devices. The only physical device was an iPhone 16 Pro. An A12 iPhone XS, the oldest iOS 17 device, has roughly a third of its CPU throughput, so `-stress` there is expected to fall below 60 fps.
- Battery drain over a long session, VoiceOver order on device, and human playtests.

## Formations, Siege Ram and training yard • 17 December 2026

Verified on a headless Ubuntu 22.04 server (36-core Xeon) with the Swift 6.0.3 toolchain, Blender 4.2.5, ImageMagick and FFmpeg. No Mac, simulator or device was available for this pass.

Verified here:

- `Tools/check.sh` passes: Rules, Recruits, the parallel Balance sweep, Pacing, RunPacing and the new Bench. New cases: the formation order of every road, gaps and lineup counts for every wave, Siege Ram gating, its split into four wolves, stun immunity and a single crack event, the wave preview, the defeat diagnosis for an unseen Shade, path-commitment warnings, the training yard (gating, gold, no lost hearts, nothing settled), and a save restored mid-wave that replays byte for byte against the original.
- The two clocks for all eighteen tower paths ([Progression](Progression.md#within-a-watch)) and the balance tables in [Balance](Balance.md).
- A model of the Thornvale UI test (eight Archers over waves 1–4, then one Marksman rank per Archer before each later wave) wins wave 8 with 4 hearts.
- Ram sprites: rendered, cropped with a shared box (both 312 × 280) and inspected against the painted foes on the field colour. `crack.wav` and `rumble.wav` were inspected as waveforms. Regenerating `Tools/Cues.py` left every existing cue byte-identical.
- An independent read-through of every Game/ and UITests change found no compile errors, no missing `switch` cases and matching accessibility identifiers. Its three minor suggestions were applied.
- A second independent audit of the whole change set found one crash and fixed it: a vigil save made before this pass and restored early in a ram wave held a longer queue than the new lineup, which gave a negative lane. Spawning now clamps the index, and Rules reproduces the case and failed before the fix. Also fixed: wolves from a ram broken at the gate no longer appear past it, the training yard no longer records sightings or pays renown for them, a delve's mid-boss is named correctly in the diagnosis, the Mage's pushback spares heavy foes, and three upgrade texts now mention rams. The parallel sweep was confirmed free of shared mutable state.
- Known and accepted: a save from before this pass, restored during its old final boss wave, finishes that boss and then continues to the new, longer road.

Second pass, same day:

- 1,920 battles with random builds exposed waves that never ended. After the pushback fix the same battles all ended. Recruits reproduces the case and fails with the old rule, and Balance now plays 120 random battles on every run.
- Every app and UI test source parses with the Swift compiler. `Game.swift` (without its `@main` scene) and `Soundscape.swift` type-check in debug and release form against stand-ins for Apple's frameworks, so mistakes in real API signatures could still slip through. `Field.swift`, `WatchView.swift`, `Panels.swift` and the UI tests were only parsed.
- The model of the Thornvale UI test still wins wave 8 with 4 hearts after wave 7 changed.

Needs a Mac, simulator or iPhone:

- Building Game/ and UITests/. They were reviewed but not compiled.
- Running the UI tests, especially the longer Thornvale test (timeouts of 120 s per wave and 180 s for the boss) and the updated wave labels.
- The ram on the field: size, the crack swap and its burst, the rolling bob and how it reads in a crowd. The cracked frame and the `Shell cracked` popup were never seen in motion.
- Audio levels for `crack` and `rumble`, and music ducking with `AVAudioPlayer.setVolume(_:fadeDuration:)`.
- Device frame rate, thermal state and battery over a 14-wave road. Bench measures only the rules.
- Human playtests: whether 8–14 waves feel too long at 1×, whether the formation hints are understood, and whether the first Shade wave is fair.

## Reproducible checks

- `Tools/check.sh` compiled the shared rules with the Swift compiler and passed. Cases cover invalid and locked placements, branching upgrades, pre-wave refunds, save round trips, skill cooldown, automated waves, defeat, first clear, quest claim, drop guarantee, crafting, idle cap and time reversal, and a vigil defeat with a saved best.
- Five scripted approaches played all nine campaign missions, for 45 runs. The first tuning pass failed beyond the first map for every script. After changes to the health curve, wave composition and gold, the reference mixed build with manual skills completed every mission. In the final simulation, Archer-only cleared two missions and Ember-only cleared two. The script starts each map with base renown and a compass and simulates previously unlocked characters. These results establish a feasible route. They cannot establish difficulty for people, build parity or retention.
- Xcode UI tests passed twice together. One places towers, casts, opens and closes panels and verifies the towers persist after termination. The other plays a full four-wave first road at double speed, reaches the victory report, travels to Cinder Abbey and checks the Storm button. Each test has an isolated save. Earlier screenshots revealed missing tower artwork and build markers. Explicit image loading and node depth corrected those defects. A later pass moved AVFoundation work off the main actor and interpolated positions between fixed ticks.
- An unsigned Release archive succeeded for generic iOS with device family [1], arm64 and deployment target 17.0. Xcode’s App Intents metadata tool skipped extraction because the app has no App Intents dependency. The app bundle is about 20 MiB uncompressed locally. The app icon is 1024 × 1024 with no alpha channel. The privacy plist passed syntax validation.
- Local build outputs are ignored by Git. The final result bundle is `.build/Run3.xcresult` and the unsigned archive is `.build/Elderwatch-Release.xcarchive`. They can be regenerated with the shared scheme. See [the release worksheet](Release.md) for missing device, distribution and review work.

## Delve pass • 16 December 2026

- Added three delves (missions 9–11), a two-tier talent tree per hero, six delve-only epic relics, a second relic slot and two contracts. New profile fields are optional, so earlier version 1 saves still decode. Mission identifiers did not change shape.
- `Tools/check.sh` passed. New rule cases cover delve locks, the 7-wave two-boss lineup, guaranteed epic drops without duplicates, the second slot, full-price selling with the Ossuary Charm, talent tiers that stay inert until their rank and a save round trip of the new fields.
- The balance script now gives each mission the renown that first clears alone guarantee. That changed no earlier outcome. Delve health was tuned per delve (×1.3, ×1.4, ×1.25). In all three delves the single-tower and unassisted builds lose and both skill-assisted mixed builds win. The Undercroft's Dirge rule makes it the hardest at any health level, so it carries the lowest health multiplier.
- Xcode UI tests passed together (3 of 3) on iPhone 17 with iOS 27.0, including a new test of the talent, Forge and Atlas delve screens using the `-delve` debug save. A manual simulator session placed towers and fought the first Ashen Reliquary wave. Large-texture colour blending did not tint the map in SpriteKit, so delves use a multiply overlay instead. [Delve preview](Preview/Delve.png).
- Not done in this pass: no device profiling, no human playtest of delve difficulty and no new character art. Delve lords reuse the boss sprite at a larger size with a purple tint.

## Signature and rendering pass • 16 December 2026

- Added one signature upgrade per tower for 80 gold after its first specialisation. Pierce strikes a second enemy. Wildfire adds 8 damage per extra enemy caught, up to 24. Shatter destroys chilled non-bosses under 15% health. Arc chains to two more enemies within 220 of the target, regardless of tower reach. Radiance splashes half damage within 120. The new tower field is optional, so earlier saves still decode.
- `Tools/check.sh` passed. Rule cases cover the specialisation requirement, cost, single purchase and refund, plus a controlled two-enemy encounter that checks the exact effect of Pierce, Shatter, Wildfire and Radiance. The strongest balance script now buys signatures. All 60 outcomes were unchanged, and every mission still has a winning route.
- Replaced every `SKShapeNode` with `glowWidth` (each shot and 18 ambient motes) with sprites using small pre-rendered glow textures. Bursts use a cached ring texture. The SpriteKit view now sets `ignoresSiblingOrder`, and child nodes have explicit depths. In the debug `-demo` battle on the iPhone 17 simulator, average app CPU over 40 s fell from 18.7% and 22.9% to 15.4% and 17.0% across two runs each. Simulator numbers indicate direction only. Device energy and frame pacing still need Instruments on hardware.
- A frame sequence of the demo confirmed beams, kill rings, health bars and draw order. Xcode UI tests passed (3 of 3), including a step that specialises an Archer and finds Pierce. An unsigned Release build for generic iOS succeeded.

## Placement, maps and upgrade paths pass • 16 December 2026

- Replaced the nine fixed build sites with free placement. Each map now has two lanes, defined in Core/Map.swift and smoothed with Catmull-Rom curves. Thornvale has two entries and a split. Cinder Abbey has one entry, a crossing and two exits. The Deep Choir has a figure of eight around a lake. Roads, obstacles, chasms, map edges and the gate approach block building. Water accepts only Frost, and high ground adds 15% reach. Maps are painted by Game/Painter.swift at load. `Tools/maps.sh` renders them, with an optional grid of buildable ground, for review.
- Replaced specialisation and signature upgrades with two paths of three ranks per tower, 30 upgrades in all. Only one path may pass rank 1. Statuses: burn, chill, brittle, shock and stun. Golems split into golemlings. Ranks 3 add timed abilities or auras. Each tower attack has its own effect: travelling arrows, a lobbed fireball with a delayed blast, a frost ring with ice shards, jagged chain lightning and a falling pillar of light.
- Saves are version 2. A version 1 save keeps its profile and mission, and restarts that battle on the new map, since pedestal towers have no position. A rules case covers this migration.
- `Tools/check.sh` passed. Rules cases cover ground classes per map, refused placements (locked tower, road, water, crowding), high-ground reach, the path rule and costs, full refund before wave 1, open space on every map, combat duels per tower and rank (armour, Bodkin, aim, veil and Hawkeye, burn, chill, brittle, chain, shock, golem split, Arrowstorm, Inspire) and the existing reward, idle and save cases.
- Balance: shorter split lanes made the old tuning far too hard. Every build lost on most missions. A speed and health grid settled on foes 15% slower and with 15% less health than the first fix (overall 40% slower than before the redesign). The sweep now uses a greedy placement search (24-point grid, most lane within reach) and seven builds over 12 missions, 84 runs. Every mission has 2–6 winning builds. Marksmen and Beacon each win 11, Siege 9, Archers 7, Frost+Storm and Tempest 4, Embers 2. Builds without veil sight fall to the shade waves, as designed. The sweep fails if any mission has fewer than two winning builds or one build is flawless everywhere.
- Xcode UI tests passed (3 of 3). They place towers by map coordinates, check a refused road placement, buy an upgrade with the two-tap confirmation, cycle the aim and win Thornvale with eight Archers. A manual simulator session placed towers by tap and drag and checked the blocked-ground overlay. In the `-demo` battle average app CPU over 20 s was 17.2% and 18.0%, close to the 15.4–17.0% before this pass.
- Not done in this pass: device profiling, a human playtest of the new maps and the upgrade paths, and new tower art for upgraded ranks. Ranks are shown with pips and a rune circle at rank 3.

## Progression pass • 16 December 2026

- Added watch levels 1–15 with an unlock at every level, 15 unique runes in three rarities with five sockets, four elemental reactions, three foes (Warden, Wisp, Mender), Heroic roads with land rules, a discovery codex and six contracts. The design is in [Progression.md](Progression.md). Profile data lives in an optional ledger, so earlier saves decode. The rules case strips the ledger and decodes the result.
- `Tools/check.sh` passed. About 40 new rule checks cover levels, sockets and swaps, a rune on every first clear without duplicates, bad-luck protection, rune dust, level-up notes, Heroic gating, foe health, roster and rewards, foe introduction order, each reaction (including Ashfall blocking fire), Warden shields against lightning and arrows, Wisps out of Ember and Frost reach on their shorter sky road, Mender healing, Ricochet and Phoenix Cinder. The checks found one bug: Heroic Thornvale had no Wardens despite its rule. Heroic roads now field every foe type.
- Balance: the first reaction tuning made mixed builds flawless almost everywhere. Reaction damage was cut and foe health raised. Geared Archers dominated, so Galeheart, Ricochet, Seeker and Pinpoint were reduced. The sweep now runs fresh, geared and Heroic tables (231 runs). Every mission has 2–6 winning builds fresh, 3–6 geared and 2–6 Heroic. No build is flawless everywhere. Geared mono-Archers still win all 12 missions.
- Xcode UI tests passed (4 of 4). A new test reveals the haul (level 4 and a legendary rune), sockets it, swaps a Storm rune on a level 10 save and finds the Heroic entry in the Atlas. Xcode updated itself during the pass. The simulator service restarted, and the tests were rerun on the new version. In the `-demo` battle average app CPU over 20 s was 18.2% and 17.4%, against 17.2% and 18.0% before. An unsigned Release build for generic iOS succeeded.
- Not done in this pass: no device profiling, no human playtest of drop pacing or Heroic difficulty, and no new art. Wardens and Menders are tinted existing sprites. Wisps are procedural.

## Balance, pacing and readability • 16 December 2026

- Xcode 27.3 (27C47), iOS 27.0 simulator. Regenerated the project with XcodeGen. [Full baseline and final tables](Balance.md) compare 3e53d5d with this pass. The original seven builds retained 2–6 winning routes fresh, 3–6 geared and 2–6 Heroic. Geared Archers fell from 12 wins (10 flawless) to 10 (8 flawless). Solo Heroic Archers fell from 7 to 1. The separate Ember-led Firelight build won all 12 geared encounters. Its wins never contribute to the route minimums.
- `Tools/check.sh` passed. Rules exercise independent drop and rarity rolls, exact rarity boundaries, dry streaks, level thresholds, level 10 Heroic finds, dust, the delve contract, bronze shields, a shared Galeheart timer, spawn events, a fatal burn at the gate and old or malformed battle data. The optional timer preserves version 2. Invalid battle ranks restart the mission with the profile intact. A future version is rejected by the decoder.
- [Pacing estimates](Progression.md#estimated-watch-counts) use 5,000 deterministic winning routes. Median watches to level 15 went from 31 to 21 with active discovery and contracts. Median first epic remained 3, first legendary moved from 11 to 9. These estimates assume a particular clear order. No human difficulty, retention or drop satisfaction data was collected.
- Two full Xcode UI runs passed on iPhone 17 (4/4 each). The second included the new assertions for restarting a Heroic road, the legendary Frost rune label and the find forecast. Inspected the [haul](Preview/Haul.png) and [forecast](Preview/Forecast.png) screenshots from that run.
- [Heroic battle](Preview/Showcase.png) shows special foes, pennants and Superconduct in a staged debug fight on iPhone 17e. The staged fight uses extra health and gold for visual review. Also inspected a large-text haul on that simulator and restored the original text setting. The HUD stays at Large, scrolling panels cap at Accessibility 2 and some headings use fixed sizes. Code review covered the shared battery saver and Reduce Motion path, cancelled reveals and haptic settings. Spoken VoiceOver order, system Reduce Motion and physical haptics still need hands-on verification.
- After UI testing, launched the debug `-demo` battle twice on iPhone 17. After three seconds of warm-up per launch, process CPU time over 20 seconds averaged **15.5% and 16.9%** of one core. The corresponding means of 20 one-second `ps` samples were 15.2% and 16.9%. No apparent regression against the previous 17–18% simulator range. Combat skips cooldown-only targeting work and redundant position and aura calculations. SpriteKit caches actor references and uses a set for removals. Hardware frame pacing, energy and thermals remain unmeasured.
- The generic unsigned Release build succeeded. Inspected the arm64 bundle, iPhone-only portrait Info.plist, launch configuration, local assets, icon and privacy manifest. Source and direct library checks found no network, ad, purchase or tracking integration. App Intents metadata extraction skipped because the app has no App Intents dependency. See the [release worksheet](Release.md) for missing policy and support URLs, signing, privacy review, hardware checks and distribution work.

## Damage numbers and critical strikes • 16 December 2026

- `Tools/check.sh` passed. Rules enumerate 10,000 percentile pairs for all five towers at four upgrade configurations. Targeted encounters cover per-target rolls, misses, Deadshot, armour, partial and full shields, overkill, burns, hero hits and deterministic continuation across a save. Missing preference and random-state keys decode with defaults.
- [Before and after tables](Balance.md#critical-strikes) cover 231 reference battles. The first tuning trial left one Fresh route through the Ashen Reliquary. After revising accuracy, every mission has 3–6 winning builds Fresh, 4–6 Geared and 2–6 Heroic. The additional 12 Firelight simulations all won. The 5,000-route settlement estimates were unchanged.
- All four Xcode UI tests passed on iPhone 17 with iOS 27.0. Checked the [tower percentages](Preview/AttackStats.png) before and after an upgrade and the persisted damage toggle after relaunch. Inspected white and yellow hits at 1× and [2×](Preview/Critical.png), plus clustered reactions in the staged Heroic battle. The first capture showed overlapping reaction names, so subsequent callouts move to the side and repeated names have a longer cooldown. The unsigned generic iOS Release build passed in Xcode 27.3.
- Two 20-second debug `-demo` runs on iPhone 17, each with a three-second warm-up, used **16.9% and 17.5%** of one core by process CPU time. The means of one-second `ps` samples were 15.2% and 15.9%. This is close to the 17–18% simulator baseline. Hardware frame pacing, energy and thermals remain unmeasured.
- Reviewed the fade-only path for Reduce Motion and battery saver in code. Hands-on checks of system Reduce Motion and spoken VoiceOver, plus human playtesting of combat difficulty, remain open.

## Review and game feel pass • 16 December 2026

- Reviewed 2a92774 (critical strikes, damage numbers, rebalance, pacing). Its checks reproduced: `Tools/check.sh` passed with the published tables, and Xcode UI tests passed (4 of 4) before any change.
- Damage numbers rendered a new texture for every distinct value on the main thread, with a 128-entry cache that burn totals and crits kept missing, and each number was its own draw call. Numbers are now composed from one glyph atlas rendered at map load, so the whole layer batches and nothing rasterises mid-battle. Debug `-demo` CPU on iPhone 17 (same script, 20 s after 5 s warm-up) fell from 16.9% and 17.5% to 11.1% and 13.6%.
- Reaction and boss callouts were thin serif labels with a faint shadow and lost against the outlined numbers. They now use the same heavy ink outline, cached per text.
- Several first sightings at once (common on Heroic roads) replaced each other within a second. Discoveries now queue, 3.5 s each. Travelling clears the queue.
- Feel: foes flash when a blow lands, timed to arrow and fireball flight. Killed foes squash and fade instead of vanishing. A boss arrival flashes its entry and announces itself with a horn and a warning haptic. A boss death holds the simulation for 0.14 s with slowed effects, a burst, a shake, a thud and a heavy haptic. Critical strikes have their own ping, at most three a second. Frequent cues vary slightly in pitch and level. Reduce Motion and battery saver skip the flashes, pops and hit stop. `.fall` now carries the unit id so the field can tell deaths from leaks.
- `-showcase` now includes a boss for reviewing the telegraph. `Tools/Cues.py` adds `crit`, `horn` and `slam`; existing cues render byte-identically.
- `Elderwatch 2.xcodeproj` had reappeared. Documents syncs with iCloud Drive, which creates numbered conflict copies. It went to the Trash, and `.gitignore` now excludes numbered project copies.
- `Tools/check.sh` passed. Xcode UI tests passed (4 of 4), including the full Thornvale campaign with its boss. An unsigned Release build for generic iOS succeeded. The boss telegraph and callouts were inspected in simulator captures. The boss-death hit stop ran in the UI test but was not captured on screen. Device frame pacing and haptics remain unverified on hardware.

## Typography, iconography and critical feedback • 16 December 2026

- Reviewed the incoming combat work. The original crit ping ran when an attack fired, the flash divided flight time by game speed, and the number followed the projectile’s scene clock. The three now share the flight delay. Previously the ten-tick audio limit permitted six pings per second at double speed. A 340 ms real-time cooldown now applies at both speeds. The four-point glint lasts 185 ms, has a separate 150 ms cooldown and disappears with Reduce Motion or battery saver. The quarter-second [strike cue](../Game/Audio/crit.wav) combines a falling low tone and a short metallic ring. No extra shake or hit stop is attached to crits.
- [Impact preview](Preview/Impact.png) from the iPhone 17e staged Heroic battle shows white and yellow values, the discovery strip and the custom HUD. Checked outline contrast and spacing in an 8.84-second silent simulator recording. Boss callouts now clamp to their measured width. The signed distance field in Combat.png packs ten digits and “Miss” in 832 × 96 pixels. Only combat numbers use a custom shader. Reaction labels cache one outlined texture per phrase. Body text and headings use native text rendering.
- On iPhone 17, [road rewards](Preview/Rewards.png) fit the illustrated summary, unlock, legendary drop and navigation at the default text size. On iPhone 17e, checked the Ashen Reliquary HUD and the same reward panel at Accessibility Large. The panel wraps and scrolls. Restored the simulator’s previous text setting. The existing Dynamic Type limits remain Large in the HUD and Accessibility 2 in panels. First-round screenshots revealed dim goals and text shifting as socket actions changed width. The revised [quest log](Preview/Contracts.png) keeps goals readable and the rune rows reserve room for “Socketed”.
- XcodeGen regenerated the project. Xcode 27.3 built the unsigned arm64 iPhone Release target for iOS 17 and later. Validated both plists, UIAppFonts, the opaque 1024 × 1024 app icon, all 51 marks, two licences, Combat.png and audio resources. Running Tools/Icon.swift, Tools/Type.swift and Tools/Cues.py in a clean output directory reproduced the generated files byte for byte.
- `Tools/check.sh` passed including the new fatal-hit identity check. The complete results matched the previous critical-strike log byte for byte, including 231 reference battles, 12 Firelight battles and 5,000 pacing routes. No odds or progress thresholds changed.
- All four Xcode UI tests passed twice on iPhone 17 with iOS 27.0, including the final contrast and spacing changes. The expanded test opens the quest log and verifies that sound, battery saver and damage-number settings survive relaunch. Reviewed final captures of the Atlas, heroes, quest log, forge and rune screens. [Crest and complete icon sheet](Preview/Insignia.png).
- Two iPhone 17 debug `-demo` runs after three seconds of warm-up used **14.6% and 17.4%** of one core over 20 seconds each by process time. Means of one-second `ps` samples were 14.7% and 16.4%. These runs preceded the final panel-only contrast and spacing adjustments. The previous working tree’s short CPU samples varied. No device performance claim follows from these runs.
- Physical phone GPU timing, energy, haptics, audio latency and speaker balance, spoken VoiceOver, system Reduce Motion and human playtesting remain open.

## Simulator previews

Reduced-size captures. Battle, Atlas, Placing and Upgrades come from the placement pass. Haul, Forecast and Showcase are from the readability pass. Attack Stats and Critical come from the combat pass. The other previews predate placement.

[Attack Stats](Preview/AttackStats.png) · [Critical](Preview/Critical.png) · [Battle](Preview/Battle.png) · [Placing](Preview/Placing.png) · [Upgrades](Preview/Upgrades.png) · [Atlas](Preview/Atlas.png) · [Heroes](Preview/Heroes.png) · [Forge](Preview/Forge.png) · [Victory](Preview/Victory.png) · [Haul](Preview/Haul.png) · [Runes](Preview/Runes.png) · [Forecast](Preview/Forecast.png) · [Showcase](Preview/Showcase.png) · Maps: [Thornvale](Preview/Maps/vale.png), [Cinder Abbey](Preview/Maps/abbey.png), [Deep Choir](Preview/Maps/vault.png)


## Wave pacing and tower upgrades • 16 December 2026

- A read-only check found a local campaign save and backup. The app keeps cumulative progress without a per-session event log. No matching Elderwatch crash report was available. A copy of the pre-change save decoded and round-tripped with its mission, wave, gold, level progress, unlocked roads, runes and sockets intact. Personal save data stays out of the repository.
- The [balance comparison](Balance.md#two-pack-waves) covers 231 reference runs and 12 additional Firelight runs. Three tuning passes addressed early gold, difficulty on the later roads and how far an all-Archer build could go. Two final runs of `Tools/check.sh` produced identical tables, reward results for 5,000 seeded campaigns and timing results for 12 scripted openings.
- [RunPacing](../Tests/RunPacing.swift) checks for exactly one supply award and restores during the break in every wave of the 12 standard encounters. It checks boss position, Auto timing, final-wave payment, Steward and Tithe, every legal rank pair, two opening builds and all ten paths on Thornvale Night watch. The spend-first scripts require at least 60 seconds of combat after rank 3.
- [Tower lineup](Preview/TowerRanks.png) and [mid-wave supplies](Preview/Supplies.png) were captured on the iPhone 17 simulator. The lineup uses debug-only staged positions. All 60 atlas cells have distinct pixel hashes and at least five pixels of margin. Rebuilding with `swift Tools/Towers.swift` reproduced all five files byte for byte.
- All five UI tests passed on iOS 27.0, including four waves and travel, guide expansion, save recovery, talent and relic screens, rune rewards, and a live Glacier purchase with a second path. The defence and mastery tests passed again after adding the pack countdown and passive pulses. A final [mastery test](Preview/Mastery.png) also passed after making the locked and mastered path explanations available on tap.
- The unsigned generic iOS Release app built successfully (11 MB on disk). App and privacy property lists passed lint. Bundle checks found the fonts, sounds, marks and five rank sheets. Xcode skipped App Intents metadata because there is no AppIntents dependency.
- Two 20-second debug `-demo` samples after three seconds of warm-up used 15.0% and 18.5% of one core by process time. The prior samples were 14.6% and 17.4%. A separate 20-second `-showcase` sample with upgraded towers and special foes used 22.5% of one core. This small simulator sample cannot establish device frame rate, battery use or thermal behaviour. No new build was installed on the physical phone during this pass.

## Review of the wave and tower pass • 16 December 2026

- The iPhone save from the earlier build showed four roads cleared, three with all 12 hearts, and 367 kills in a short session. The waves were too easy and over too quickly. The save holds totals only, so wave timings came from the scripted runs. It was copied read-only and kept out of the repository.
- Upgrade pieces now draw behind the tower instead of over it. The Archer roof, Ember flame, Frost crystal, Storm orb and Dawn sun stay visible at every rank, while side pieces and rank 3 crowns widen and raise the silhouette. Rank 3 gems and hybrid gems stay in front. `swift Tools/Towers.swift` rebuilds all five sheets. The [tower lineup](Preview/TowerRanks.png) was recaptured with `-parade`.
- Reaching rank 3 now shows the ability's name in the path's colour.
- Text now consistently uses foes (not enemies), range (not reach) and hearts (not gate health). Map descriptions are one or two short sentences. The guide's reaction line names all four pairs.
- `Tools/check.sh` passed after the art and text edits, with output identical to the run before them. All five UI tests passed before and after the callout. The unsigned generic iOS Release build succeeded. The callout and new sheets have not yet been seen on the physical iPhone.

## Visual identity pass • 16 December 2026

- Terrain: facet heights follow smooth noise instead of independent random values, and facet contrast is relative to flat ground. All three lands have a new palette ramp, soft contact shadows, roads with darker edges and a worn centre, graded shallows, stone cliffs on high ground, pines beside broadleaf trees, a redesigned gatehouse and a soft-light grade. The earlier road edge stroke drew hatch marks along curves. It was replaced with a two-pass surface mesh. [Maps](Preview/Maps/vale.png) were regenerated with `Tools/maps.sh`.
- Interface: new umber, parchment and brass palette, flat plaques with hairline borders, a single panel surface and quieter loot cards with no glows or saturated gradients. Cinzel is now limited to titles and section heads. Names use Alegreya Sans Bold.
- Field: a shared effect palette replaces the UIKit system colours. Range rings are thinner, tower shadows are soft and health bars are slimmer. Ambient motes and the blocked-ground shade are quieter. Critical numbers are warm gold.
- Regenerated the tower rank sheets with muted socket and trim colours. Regenerated all marks and the app icon through the new colour grade.
- Type-checked against the iOS 17 simulator SDK and built Debug with Xcode for iPhone 17 (iOS 27.0) with no new warnings. Inspected the staged Heroic battle, Cinder Abbey, the rewards haul and the rune panel in the simulator. Updated the [showcase](Preview/Showcase.png) and [rewards](Preview/Rewards.png) captures. UI tests, `Tools/check.sh`, the Insignia sheet and the other preview captures were not rerun. No gameplay code changed.

## Panels and navigation pass • 17 December 2026

- The tab bar stays live while a tab page is open, so tabs switch directly. The open tab carries a brass marker, and tapping it again closes the page. Dialogs (pause, report, field guide, leave, away) size to their content instead of filling the screen.
- Segments split the long pages: Atlas (Roads, Heroic, Delves, Vigil, opening on the kind of road in play), Heroes (Hero, Talents, Levels), Forge (Relics, Trade) and Quests (Contracts, Codex, Lore). Talent tiers and trades are side-by-side choices, so all four tiers fit on one iPhone 17 screen. Heroic roads are grouped by land, so each rule appears once.
- Function: Runes has a socket strip that shows each tower's rune and filters the collection. Forge shows the equipped slots. Contracts sort ready-to-claim first and show counts for kills, relics, flawless roads, reactions and vigil waves. The codex shows foes met as a grid. Pause groups its settings in one card and folds privacy and credits into a disclosure.
- Two UI test assertions moved with the layout: the quest page is found by its Contracts segment, and Mastery talents by opening the Talents segment. All other identifiers and labels are unchanged.
- Type-checked and built for the iOS 17 simulator SDK. Xcode UI tests passed (5 of 5) on iPhone 17 with iOS 27.0, including the full Thornvale campaign. Inspected all five tab pages, the pause dialog and the battle HUD in the simulator. Large Dynamic Type sizes and VoiceOver order on the new pages were not checked.

### Second panels pass • 17 December 2026

- Atlas: locked roads now name the road that unlocks them (for example "Clear Cinder Abbey • Night watch"). The next road to play carries a filled "Next" tag. Flawless clears are tagged "Flawless" instead of using a medal that looked like a quest icon.
- Heroes › Levels lists upcoming levels first, with renown still needed for the next one. Unlocked levels follow in a second card.
- Forge is one page: relics, then guild trade. The Trade segment held a single choice and was removed.
- Codex: undiscovered reactions name their elements in one compact row each, instead of four identical "Unknown reaction" rows.
- The field guide's header button is "Back" and returns to Pause. The battery saver note now sits under its own toggle.
- At accessibility text sizes, rows move their state tag under the text so descriptions keep the full width. Socket and foe labels scale down instead of clipping. Checked Heroes and Runes at Accessibility Large.
- The UI test taps "Back" to leave the field guide.

### Runes overview • 17 December 2026

- The Runes page is now a grid with one row per tower and one column per rarity (Rare, Epic, Legendary). All 15 runes and every socket show at once. Found runes show their mark tinted by rarity, the socketed rune is filled brass with a check, and undiscovered runes are dim.
- Tapping a rune selects it and opens a detail card below the grid: name, rarity and tower, effect, and one action (Socket, Swap in with the rune it replaces, or Remove from socket). Full sockets, level-gated sockets and mid-wave locks are explained in the card instead of a disabled row. A tap no longer sockets a rune straight away, so browsing can't change a loadout by accident.
- The forecast of the next finds moved under the grid as "Next finds", with the found count.
- Each grid cell keeps its `rune-<name>` identifier and its full label. The UI tests now tap the card's `rune-action` button to socket a rune.

## Thorn, Ballista and Belfry • 17 December 2026

- Three towers unlock on the Night watch roads: Thorn (Thornvale), Ballista (Cinder Abbey) and Belfry (The Deep Choir). Each has two three-rank paths, three runes (24 in all), base art from `Tools/Keeps.swift`, rank sheets from `Tools/Towers.swift`, rune marks from `Tools/Icon.swift` and its own battle effects. The Ballista's first path is "Piercer", so it doesn't share a name with Ember's Siege path.
- The battle shop holds a five-tower roster, edited between waves in Heroes › Towers. Saves without a roster keep the first five unlocked towers. New unit, profile and hazard fields decode from older saves (checked in `Tests/Recruits.swift`).
- `Tools/check.sh` passed, including the new Recruits rules (unlock and roster, blight cap and anti-heal, pierce, knockback recovery, Vespers aura, old-save decoding), the newcomer balance table with its bounds, and run pacing for all six new paths. The original seven balance builds and the Firelight check matched the previous output. See [Balance](Balance.md#thorn-ballista-and-belfry--17-december-2026).
- Type-checked and built Debug for iPhone 17 (iOS 27.0). In the simulator, checked the Heroes › Towers roster (removing Storm and adding the Ballista updated the shop), built a Ballista and saw its bolt and pierce damage on wave 1. Reviewed the rank sheets and rune marks as images.
- Xcode UI tests passed (5 of 5) on iPhone 17 with iOS 27.0, including the full Thornvale campaign and socketing a rune through the new detail card. The build tested predates one text change, the Belfry's shop hint.
- Not yet checked: the Thorn and Belfry effects in battle, the eight-row Runes grid on screen, `-parade2`, the roster at accessibility text sizes, and the Tower ranks preview image (not regenerated).

## Blender art pass • 17 December 2026

Done on Windows (RTX 5090, Blender 5.2 with OptiX, Swift 6.4 for Windows). No Xcode build or simulator run was possible, so every SpriteKit and SwiftUI change below is unverified.

- Every tower family, rank and specialisation, all eight foes, the three heroes, the coin, the loot chest and the three battlefields were rebuilt as low-poly Blender models and rendered through `Tools/art.py`. Each tower sheet was checked in colour and greyscale (base, both branches to rank 3 and the mixed cells). Every family's two rank-3 branches differ in silhouette. Foes were checked as strips in colour and greyscale. The whole set was composited on the baked Thornvale at gameplay scale and at 390-point phone @1x (`python Tools/art.py review`).
- `Rules`, `Recruits`, `Pacing` and `RunPacing` compiled and passed with `swiftc` on Windows. `Balance` crashed at start-up on Windows because `setvbuf` with a zero-size line buffer is an invalid parameter in the Windows CRT. It now runs unbuffered and passes.

### Still to check on the Mac

1. `xcodegen` then build: Field.swift (`walk`, `pace`, baked terrain), WatchView.swift (Atlas thumbnail from the bake), World.swift (`Foe.art` for the warden and mender).
2. The 12 new resources are in the bundle (`land-*.jpg`, `walk-*.png`, `warden.png`, `mender.png`).
3. In battle: walk cycles play at a sensible cadence for slow (golem, boss) and fast (wolf) foes, mirrored foes still face their direction of travel, the Warden switches to the broken-shield frames when its shield breaks, and reduced motion holds frame 0.
4. Terrain: each land lines up with its lanes, water, chasms and build grid. Check the shaded no-build overlay against the baked roads, and the delve multiply overlay on top of the bake.
5. Tower sprite anchors and the game's offset shadow against the baked lighting (key light from upper left; baked shadows fall to the right and up).
6. Memory and frame rate on a device with a late wave and the boss: three 1086 × 1448 terrain textures are never resident together (the cache keeps one), but each rank sheet is 768 × 672.
7. UI tests (5 of 5), then regenerate Docs/Preview screenshots, which still show the old art.
8. Effects: `Field.glow` now tints the greyscale `fx-*.png` art with a hard-light blend. Check that colours match the composite in `.art/review/fx-field.png`; if they come out washed or dark, the blend or premultiplied alpha differs from the Python twin `fx.tint`. Then fire every tower and path: arrows and bolts point along their flight with the trail behind them, the mortar shell spins with its fuse, embers and the meteor glow, lightning chains look continuous, and hit sparks and smoke land on the target. Watch a crowded late wave at double speed for frame drops, since each arrow is now three short-lived nodes.
9. Tower shadows now sit up and right of the base (12, 2) to agree with the baked light.

## Combat effects and battlefield redesign • 17 December 2026

- Replaced the CoreGraphics effect drawing in Field.swift. Projectiles are modelled sprites. Glows, rings, frost and ward circles, light pillars, beams, shards, sparks and smoke are greyscale textures tinted at load. Lightning is built from sprites. Impacts gained a spark, and fire and blight gained smoke or spores. Reduced motion is unchanged.
- Checked on Windows with Python twins of the runtime tint and the action timings: `.art/review/fx-sheet.png`, `fx-field.png` and `fx-blast-frames.png`. Field.swift was not compiled; see items 8 and 9 above.
- Rebaked all three battlefields with themed set dressing: Thornvale's farmstead, fields, orchards and mill; Cinder Abbey's burnt nave, braziers and graveyard; and the Deep Choir as a cavern with crystal veins, glowing pools and choir pipes. Lanes, water, chasms and rises were unchanged and line up with `.art/maps.json`. An overlay of the buildable grid confirmed that tall props stand only on blocked ground. A few low items (outcrops, shore stones, reeds) sit on open cells, at 2–5 px tall. Still to improve: the Abbey's plain ash ground and pink-tinted roads, the straight-edged Deep Choir pools, and the small mill wheel.
