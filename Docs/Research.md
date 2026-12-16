# Elderwatch market and production notes

## US iPhone snapshot • 16 December 2026

The US is the reference storefront for this comparison. I chose five relevant games from the first ten US results for [tower defense on 13 December](https://apptuninglab.com/rankings/us/tower-defense) and three RPGs from the [idle results on 12 December](https://apptuninglab.com/rankings/us/idle). The numbers below are positions for those specific searches. They measure discovery, and can vary by storefront, time, personalisation and collection method. Search results also contain unrelated genres and strategy hybrids. I selected direct comparisons across lane defence, merge, idle combat and profession-led RPGs.

Apple’s [US paid Strategy chart](https://apps.apple.com/us/iphone/charts/7017?chart=top-paid) also put Bloons TD 6 at #3 when checked. Ratings totals below are rounded counts from the US listings. They accumulate over a game's lifetime. These signals do not provide a current revenue, installs or retention ranking. The design assessments are hypotheses from listings, screenshots and review themes. They need validation with players.

| Game and signal | Experience, progression and return hook | Business model, risk and implication |
|---|---|---|
| [Kingdom Rush](https://apps.apple.com/us/app/kingdom-rush-tower-defense-td/id516378985) • TD #1 • 78K ratings | Illustrated lanes, clear build sites, heroes and specialist upgrades make choke points easy to read. Replaying a known map makes improvements visible. | Free with purchases. Extra heroes can fragment tactical access. Give every player a full roster through road clears. |
| [Raid Rush](https://apps.apple.com/us/app/raid-rush-tower-defense-td/id1662335371) • TD #3 • 58K | Bright modular paths let players shape enemy exposure and build a deck across runs. Spatial decisions create a reason to retry. | Free with purchases. Reviews mention ads and resource friction. Borrow the importance of geometry, keep each route legible before spending. |
| [Rush Royale](https://apps.apple.com/us/app/rush-royale-tower-defense-rpg/id1526121033) • TD #5 • 96K | Small colourful board, merging and unit decks compress many decisions into a thumb-sized space. PvP, co-op and clans create repeat goals. | Free with purchases. Random outcomes and collection differences complicate competitive fairness. Let players deliberately place and retarget every tower. |
| [The Tower](https://apps.apple.com/us/app/the-tower-idle-tower-defense/id1575590830) • TD #6, idle #22 • 20K | Minimal central defence, workshop upgrades, cards and background research. A personal best gives the next long run a clear purpose. | Free with purchases. Compounding stats can overwhelm positioning. Keep records by map and cap permanent power. |
| [Bloons TD 6](https://apps.apple.com/us/app/bloons-td-6/id1118115766) • TD #10 • 353K | Saturated silhouettes, branching upgrades and active heroes support map mastery and challenge runs. Distinct unit identities reward learning synergies. | $6.99 US plus purchases at check. Many layers are hard to teach at once. Start with three towers, introduce two more through wins. |
| [Epic Stickman](https://apps.apple.com/us/app/epic-stickman-rpg-idle-war/id6503872838) • idle #9 • 42K | Strong silhouettes, class selection, automated fighting and boss milestones make short check-ins understandable. | Free with purchases. Repetitive stat collection risks obscuring the character fantasy. Give classes different timing windows, effects and free talent changes. |
| [Idle Heroes](https://apps.apple.com/us/app/idle-heroes-idle-games/id1153461915) • idle #27 • 107K | Stylised hero portraits, training while away, assembling squads and guild activities give players overlapping goals. | Free with purchases and subscription offers. Huge rosters can burden new players with duplicate management. Use a small guild of named characters and no duplicate relic drops. |
| [Melvor Idle](https://apps.apple.com/us/app/melvor-idle/id1518963622) • idle #28 • 9.1K | Icon-led skill panels connect gathering and production to combat. Planning an offline task becomes a reason to return. | Free entry with paid unlocks and expansions. Dense menus can conceal the payoff. Keep two visible trade choices and show the exact return. |

### Product decision

The opportunity is to make the player remember a location and a tactical solution after an absence. An eight-hour break can fund every individual recipe. Players can also earn ore actively. No road requires waiting. A failed watch still gives limited rewards. Each completed road keeps its flawless mark. Endless vigils record the best wave separately.

The current build has no ads, trackers, account, purchases or online requirements. Test a modest one-time paid download before considering paid content. Pricing, demand, name availability, conversion and commercial viability are unverified. A useful first external test would compare an unprompted first session with one that explains the Archer and Frost interaction. Record time to first build, wrong taps, first clear, loadout diversity, whether players can explain the loss, and whether they return voluntarily. Use consented observation. No event collection is built in.

## Engine choice

[SpriteKit](https://developer.apple.com/documentation/spritekit) supplies Metal-backed 2D composition, effects and timing. SwiftUI handles the HUD, scrolling panels, semantic controls and app lifecycle. Native AVFoundation plays the local score and feedback. The art is pre-rendered from a fixed high angle with a faceted fantasy look. The game has no real-time 3D camera, skeletons or dynamic lighting. This is a practical trade for a single portrait screen where every tower must remain tappable.

[Unity](https://docs.unity3d.com/Manual/iphone-BuildProcess.html) would be attractive for a larger 3D team, a rigged character pipeline or platform expansion. [Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html) offers a strong scene editor and cross-platform 2D workflow. Both add an export step to Xcode for this iOS-only project. Re-evaluate the choice if camera movement, other platforms or a content editor become core requirements. No comparative battery benchmark was performed.

## Asset register and shortlist

| Source | Appropriate use and licence | Integration status |
|---|---|---|
| [Kenney Interface Sounds](https://kenney.nl/assets/interface-sounds) via [OpenGameArt](https://opengameart.org/content/interface-sounds) | CC0. Included archive notice in [Kenney.txt](Kenney.txt). | Shipped click_001, error_002, glass_001 and confirmation_001 converted from Ogg to 32 kHz mono WAV. |
| [Kenney Tower Defense Kit](https://kenney.nl/assets/tower-defense-kit) | CC0 modular medieval buildings, terrain and props. | Candidate for additional tower silhouettes or future 3D blockouts. |
| [Kay Lousberg skeletons](https://www.kaylousberg.com/game-assets/characters-skeletons) | Creator allows commercial use of the character pack. Check tier and licence supplied with each download. | Candidate for future faction models. |
| [Quaternius Animated Monster Pack](https://quaternius.com/packs/animatedmonster.html) | CC0 animated enemies in several 3D formats. | Candidate for rigged movement studies and rendered animation frames. |
| [Poly Haven](https://polyhaven.com/en/license) | CC0 textures and HDRIs. | Candidate for stone and timber surface references. Simplify detail at phone scale. |
| [Kenney Fantasy UI Borders](https://kenney.nl/assets/fantasy-ui-borders) and [Particle Pack](https://kenney.nl/assets/particle-pack) | CC0 fantasy panels and effect textures. | Candidates. The build uses native SwiftUI shapes, SF Symbols and SpriteKit effects. |

Original production assets include the three generated terrain paintings and a generated 16-sprite sheet, sliced into transparent PNGs under Game/Art. These were created for this project with OpenAI image generation. The app icon composites the knight over a custom gradient. The concrete roads and sites are hand mapped in Core/World.swift. The score and two cues originate in Tools/Score.py. No reference-game assets were imported. Keep the distinction between generated art and CC0 assets in future licence reviews. Review the name, artwork, source terms, platform usage and market-specific rights before committing to distribution.

