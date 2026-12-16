# Verification record • 16 December 2026

Built with Xcode 27.2 on Apple silicon. The selected simulator was iPhone 17 with iOS 27.0. Verification used local debug and unsigned device builds. No Apple account, production signing key or external distribution was used.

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

## Simulator previews

These are reduced-size in-game captures from the second UI run before the last audio and interpolation change.

[Battle](Preview/Battle.png) · [Atlas](Preview/Atlas.png) · [Heroes](Preview/Heroes.png) · [Forge](Preview/Forge.png) · [Victory](Preview/Victory.png)

