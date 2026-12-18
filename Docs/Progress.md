# Overhaul progress (Dec 2026)

Log for the pass based on the Bloons TD design study. Update it after each step.

## Toolchain (Linux server)

- Swift 6.0.3 at `/opt/swift/usr/bin` (`export PATH=/opt/swift/usr/bin:$PATH`). `Tools/check.sh` builds and runs `Core/` and `Tests/` here in about 2.5 minutes.
- Blender 4.2 at `/opt/blender/blender` (headless, Cycles on CPU). ImageMagick, FFmpeg, NumPy, SciPy and Polars installed system-wide.
- `Game/` (SpriteKit, SwiftUI, AVFoundation) and `UITests/` can't be compiled on Linux. They were reviewed by reading and parse cleanly. `Game.swift` and `Soundscape.swift` also type-check against small stand-ins for Apple's frameworks.
- `SOFT=1 .build/check/Balance` prints every failed balance target instead of stopping at the first.

## Decisions

- **Longer roads**: 4–8 waves became 8–14 (`8 + land + 2·tier`); delves are 12 with a mid-boss on wave 6. Reason: the study's two clocks. Rank 3 used to arrive on wave 3 of 4. Now every path reaches it by wave 3–4 and fights for 75–85% of the run's combat.
- **Formations**: each wave has a named, intended problem with its own spacing, and the preview names it.
- **Siege Ram** (the study's carrier): slow, arrow-resistant, ignores stuns and pushback, cracks at half health (texture, sound, popup) and splits into four wolves. Appears from the second Night watch.
- **Health curve**: `1 + 0.10·w + 0.013·w²` (0.008 on the first road). Concussion stun 0.5 → 0.35 s. No build may win every fresh mission.
- **Defeat diagnosis**: the battle records its costliest breach and names a hypothesis.
- **Training yard** (the study's sandbox): endless vigil, 50,000 gold, no lost hearts, no rewards, open after Thornvale.
- **Commitment warning**: rank 2 previews name the path they cap.
- **Audio**: `crack` (shell breaks) and `rumble` (heavy arrival) cues; warnings duck the music for 1.4 s.
- **Tower art kept painted.** A Blender tower kit was prototyped for the Archer family. At sprite size it read thinner and plainer than the painted bodies, and the existing overlays are already specific to each family and path. The prototype was deleted. The kit is kept for the ram.
- **Maps unchanged**: the best spot covers 2.4–4.4× the lane of the median spot on every road.
- **Rendering unchanged**: sprites, glow textures and batching are already in place. Lightning shape nodes are short-lived (about three alive at a time). Device profiling is needed before changing anything.

## Second pass

- Fixed endless waves: pushback plus slows plus healing could hold foes forever (36 of 1,920 random runs, now 0).
- Raised the weaker path of Archer, Storm, Dawn and Thorn. Numbers and method are in [Balance](Balance.md).
- Roads 1–4 no longer repeat a formation back to back.
- Locked Thorn, Ballista and Belfry now name the road that unlocks them. They all said Cinder Abbey.
- Ram arrivals rumble in the training yard.
- The balance suite plays 120 seeded random battles and fails on any wave that never ends.

## Done

- [x] Toolchain; baseline green.
- [x] Formations, longer roads, Siege Ram, tuned curve, parallel balance sweep, dominance check.
- [x] RunPacing two clocks; Rules updated and extended (determinism byte-for-byte, ram, crack, diagnosis, yard, commitment).
- [x] Game: ram rendering and crack, delve lord fix, delve text, staged ram in `-showcase`, diagnosis on defeat, cues and ducking, yard in Atlas and header, field guide lines.
- [x] UITests: Thornvale played over 8 waves with upgrades; wave labels updated.
- [x] Blender kit and ram renderer; `Tools/pbx.py`; Bench.
- [x] Docs: README, Progression, Balance, Verification, Tools/Blender/README.
- [x] Independent review of the Game/UITests diff (no blockers; minor fixes applied).

## Open (needs Apple hardware or people)

See [Verification](Verification.md#formations-siege-ram-and-training-yard--17-december-2026): build and UI tests on macOS, ram readability in motion, audio levels, device FPS, thermals and battery, human playtests of run length and the first Shade wave.

## Native iPhone pass (MacBook, 17 December 2026)

Toolchain: Xcode 27.3 (27C47), iOS 27.0 Simulator, iPhone 16 Pro (iOS 27.3) paired over Wi-Fi. Signing team `FLULF65XYA`, now set in the project. Measurements are in [Verification](Verification.md#native-iphone-pass--17-december-2026).

### How to resume

- Build and install on the paired iPhone over Wi-Fi: `xcodebuild -project Elderwatch.xcodeproj -scheme Elderwatch -configuration Release -destination 'id=<device id>' -allowProvisioningUpdates build`, then `xcrun devicectl device install app --device <device id> <path to Elderwatch.app>`. `xcrun devicectl list devices` lists device ids.
- Profile the worst case on a device with a Debug build and `SWIFT_OPTIMIZATION_LEVEL=-O`, launched with `-stress -meter`. `xcrun xctrace record --template 'Time Profiler' --device <id> --attach Elderwatch` works over Wi-Fi when the game is already running.
- `-draws` shows SpriteKit's draw, node and fps counters.

### Decisions

- **Proportional board.** The 1086 × 1448 board used to stretch to fit the field, by 23% on an iPhone SE and 8% on an iPhone 17. The scene now takes the view's aspect and a camera centres the board. The land bakes carry real terrain 220 points past each side, so the spare edge shows the land itself; it used to show the board's edge mirrored and dimmed. Lanes and the Vale river continue past the frame and foes walk in from it. Margins at the computed field size: SE 3 about 35 pt a side, 13 mini and 17 about 8–15 pt, 17 Pro Max about 3 pt. Beyond 1.4× the board's aspect, where the painting ends, the scene stretches again.
- **Interruptions pause.** Going inactive or to the background mid-wave opens the pause menu, and a mid-wave save reopens paused. The screen stays awake only while a wave is fought.
- **HUD refresh.** At most 5 Hz, and only when a shown value changed. A full SwiftUI pass cost more than a simulation step on the phone.
- **Walk cycles** are advanced in `Field.sync` from one clock, at simulation speed, instead of one repeating action per foe. Feet keep pace at 2×.
- **Saves** encode and write on a serial background queue. Going inactive or to the background waits for the write. The backup is now the previous good save, not a copy of the same bytes. An unreadable save is set aside as `.corrupt` and play continues with saving, rather than never saving again; only a save from a newer version blocks saving.
- **Placement.** The scene renders at 60 fps while placing or inspecting (it was 20 between waves). The ghost moves without rebuilding the field. Once a gesture becomes a drag it stays one. A drop just off buildable ground moves to the nearest buildable point within 32 map units (about 11 pt), and the ghost shows where the tower will land.
- **Feedback.** Haptic generators are prepared and kept, and at most one haptic fires every 80 ms. Sound cues are preloaded. Music resumes after an audio interruption ends.
- **Frame budget.** Catch-up after a hitch is capped at a few steps. Cosmetic embers and smoke are capped at 48 per frame. The frame rate drops to 30 fps at serious thermal state.
- **Release metadata.** Version and build come from `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION`, and the app declares the strategy games category (Game Mode). The credits no longer mention AI illustrations; the art is the Blender pass.

### Done

- [x] Build: Simulator, device and signed Release archive, with no warnings.
- [x] Device profiling: Time Profiler, Animation Hitches, Leaks/Allocations, App Launch, and a 5.5-minute worst-case soak with thermals and memory.
- [x] Fixes listed above, each re-measured on the iPhone.
- [x] UI tests: the helper maps points through the proportional board; added `testInterruptionPauses`; `testDefense` expects the paused restore.
- [x] Screens reviewed on the iPhone 17 Simulator: battle, placement, pause, field guide, Atlas, Heroes, Runes and While Away.

### Open

- TestFlight needs a paid Apple Developer Program membership, an App Store Connect record for `com.mattcam.Elderwatch` and an account signed in to Xcode. The current team is a personal team with 7-day profiles, so the build installed on the iPhone stops launching when its profile expires; rebuild from Xcode to renew it.
- Screenshots on an iPhone SE, mini and Pro Max (Simulator access to those devices was not granted during this pass). Check the header on SE with long titles ("The Deep Choir" already truncates at 7-digit gold in the training yard).
- An A12–A13 device for frame rate, and an hour-long session for battery.
- VoiceOver order on device, human playtests, published privacy and support URLs, and App Store screenshots and metadata.

## Glory pass (18 December 2026)

Bigger moments on top of the existing systems: a player-called ultimate, kill chains, tower veterancy, boss phases and a comeback. Rules are in [Tests/Glory.swift](../Tests/Glory.swift); every new field is optional, so older saves decode.

### Decisions

- **Ascension is the power spike, and it is the player's.** The Bellsong fills from kills (bosses 18, rams 6), crits, reactions and chain milestones, and does not fill during the Eclipse. Ascension drops the Great Bell (45% of health to foes near it, 25% to rams, 8% to bosses, plus 60) and stuns everything but rams and bosses, then gives 8 s of double fire rate, double skill recharge and certain crits. The closing peal deals 12% (bosses 4%) and pushes foes back. The scripted builds in Tests/Balance.swift never ascend, so the balance tables measure the game without it.
- **Kill chains**: a kill within 1.6 s of the last continues the chain. Milestones at 10, 25, 50, 100 and 200 add 4 to 20 Bellsong.
- **Veterancy is crit only.** Stars at 20, 60 and 150 kills add 2, 4 and 6% crit, and a Legend's kills sing double. A damage bonus (up to +20%, then +12%, then +7%) made geared Archers win all 12 roads and Heroic Beacon flawless on all nine, so it was removed. Kills credit the tower whose blow landed last, including shots still in the air when they land.
- **Boss wrath and stagger move together.** Wrath alone (bulwark, surge, escorts) closed roads 7 and 8 to all but one fresh build; stagger alone made bosses easy. Final: a 5% bulwark at each threshold, a 2.5 s surge at 1.5× speed, and two then three escorts at 80% of wave health. Heroic bosses call three then four at full wave health.
- **The guard marches behind its boss.** Escort wolves used to outrun the boss and became every First-aimed tower's target, screening the boss: the Night watch Ballista rush in Tests/RunPacing.swift lost its last boss at 18% health. Escorts now walk at the boss's pace and stay at least 18 behind it until it falls. Heroic guards still charge ahead. Thornvale's Pilgrimage, the teaching road, calls no guard: with one, the eight-Archer campaign in UITests lost its last wave to the leaking guard.
- **Stagger** comes from damage (35 per full health), crits (+2), deadshots (+14), stuns on bosses (3 + 5 per second of stun), pushback on bosses (2 + a tenth of the push) and reactions (+10). It decays 1 per second and breaks at 100 for 3 s at +50% damage. Deadshot stagger decided two scripted runs: at 20, geared Archers won the Deep Choir's Hollow oath (they shouldn't win all 12 roads); at 6, the geared Archer, Belfry and Storm build lost the Ashen Reliquary's mid-boss.
- Tuning these took a dozen full sweeps. Single-road probes (`Balance 8`, a copy of RunPacing that plays one rush) found which piece decided each flipped run.
- **Last Stand** fills the Bellsong once per watch at four hearts or fewer. It changes nothing for a build that never ascends.
- **Presentation**: a boss bar with wrath marks, bulwark and stagger; a chain counter; the Bellsong bell with a pulse when ready and a violet countdown during the Eclipse; a violet veil and golden corona over the land; the Great Bell drop with shockwaves and a hit stop; callouts for chains, promotions, wrath, Broken and the Last Stand; stars and a Legend halo on towers; feats on the report; three new field guide topics.

### Balance after the pass

All targets in Tests/Balance.swift and Tests/RunPacing.swift hold. Fresh wins by build: Archers 9, Embers 1, Frost+Storm 4, Marksmen 9, Siege 9, Beacon 10, Tempest 8 (before: 9, 1, 0, 9, 8, 10, 3). Geared: 11, 1, 7, 12, 10, 11, 12 (before: 11, 1, 3, 11, 10, 11, 7). Heroic: 4, 0, 6, 4, 6, 9, 9 (before: 4, 0, 6, 4, 8, 9, 6). Newcomers geared: Thornwood 5, Rampart 7, Carillon 5. Random builds win road 6 39 times in 60 and road 8 13 times (before: 40 and 13). Bench: 0.099 ms mean step. Scripted builds never ascend, so none of this counts Ascension.
