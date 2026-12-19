# Elderwatch overhaul brief (19 December 2026)

The request was a long general brief: reach the pull of Bloons TD 3–5 with Elderwatch's own identity, using Blender skills, a gauntlet loop, a list of open-source tools and a table of pacing targets. This is that brief rewritten against the code as it actually stands, so the work goes where the gaps are. [Progress](Progress.md#long-watch-pass-19-december-2026) logs what was done.

## What the audit found

Most of the brief already exists. The game is native Swift (SpriteKit, SwiftUI) with a rules core in `Core/` that compiles on Linux and is played headless by `Tools/check.sh`: 231 scripted battles, 120 random builds and pacing checks, all on the real rules.

| Brief asks for | Already in the game | Gap |
|---|---|---|
| Targeting: first, last, strongest, weakest, closest, lock | First, Last, Strong, Close | Weakest. Lock was not added: towers already pass over foes that shots in the air will kill. |
| Projectiles: pierce, bounce, chain, homing, splash | Ballista lines, Ricochet rune, Storm chains, Ember blasts, shots that land on impact | None |
| Elements: freeze, burn, poison, stun, armour break, shatter | Chill, burn, blight, stun, sear, brittle, Shatter and four reactions | None |
| Enemies that need different answers | Swarm, fast, armoured and splitting, veiled, shielded, flying, healer, carrier, bosses with wrath | Regeneration, slow immunity and heavy armour as traits any foe can carry |
| Branching upgrades with a capstone | Two paths of three ranks, one path past rank 1, an ability at rank 3 | Nothing expensive to save for late in a long run |
| Economy | Bounties, supplies, wave clears, early start bonus, selling, Tithe | None |
| One hero with gear | One Warden, six gear slots, sets, 24 runes, professions | None |
| Game feel, mobile controls | Damage numbers, crits, hit stop, haptics, drag placement, reach preview, 2× | 3× |
| Replayability | Heroic roads, delves, endless vigils, contracts, training yard | A long standard game |
| Headless simulation | `Tests/Balance.swift` and friends | Bots for play styles, pacing and spike metrics, a parameter file, an optimiser |
| 40–50 waves, 15–25 minutes, a boss every 10 | Roads of 8–14 waves and 5–13 minutes, one boss | The largest gap |

The pacing table in the brief describes a different shape of game from the nine roads. The roads are short lessons, tuned across a dozen sweeps, and stay as they are. The table is met by a new mode built for it.

## Decisions

1. **Keep the engine.** No move to Godot or GDevelop, and no package dependencies. The research notes say why.
2. **The Long Watch** is the Bloons-length game: forty waves on one land, a boss every tenth, new foes every ten waves, champions from wave 16 and the Elder rite from wave 15. Each land's opens when its Pilgrimage is cleared.
3. **Champions are traits, not new models.** Trollblood, Rimebound, Veiled and Ironbound ride on existing foes, as regrow, camo and fortified ride on any bloon. Each asks for an answer the roster already has, and none needs new art. The code calls them elites; the game calls them champions, because Elite is already a tower's second star.
4. **The Elder rite** is the late purchase to save for: one tower of each type, once a path is finished.
5. **Numbers are data.** `Core/Tuning.swift` holds costs, damage, health, the economy and the wave curves. The game ships the defaults; the lab loads overrides.
6. **The lab** (`Tools/lab.sh`) plays eight bots that stand for the brief's play styles and prints wins, pacing, spikes and a score. `Tools/tune.py` searches the tuning file against that score, with Optuna when it is installed and a built-in search when it is not.
7. **Blender**: not installed on this Mac, and not needed for this pass. The art pipeline already runs Blender headless (`blender -b`) on the Windows PC and the Linux server.
8. **Gauntlet loop**: the bar is the brief's pacing table plus every existing test, measured by the lab. Builders and critics are separate agents; a critic reads the diff and the lab output cold and names the biggest gap.

## Targets for the Long Watch

| Metric | Target | Measured by | Result |
|---|---|---|---|
| Waves | 40, a boss on 10, 20, 30 and 40 | `Tests/March.swift` | Met |
| Length at 1× | 15–25 minutes of combat | Lab pacing table | 16.7–22.9 from the end of the campaign. A just-opened Deep Choir win runs 23.8–26.4 |
| First upgrade | Wave 1–3 | Lab pacing table | Wave 1 |
| First Elder | Wave 18–25 | Lab pacing table | Wave 22–24 |
| Play with a finished tower | At least 30% of combat | Lab pacing table | 43–52%, not counting Dawn's Tithe |
| A Warden who has just opened it | Wins about 3 in 10 with a rounded defence | Lab, fresh kit, unseen seeds | Missed: 16 of 96, none on Thornvale, most with the bell |
| A Warden from the end of the campaign | Wins about 7 in 10, with hearts lost | Lab, geared kit, unseen seeds | Met: 67 of 96, losing 4 to 8 hearts |
| No wall | No wave before the last takes over 30% of the hearts lost on any land | Lab spikes | Met just opened (12–28%). Missed from the end of the campaign: waves 38 and 39 take 57–68% between them |
| Speeds | 1×, 2×, 3× | UI test | Met |
| Cost of a step | Within the existing bench | `Tests/Bench.swift` | 0.101 ms mean, as before |
| Existing roads | Every table in `Tools/check.sh` unchanged | `Tools/check.sh`, `Tools/same.sh` | Unchanged to the bit |

[The Long Watch sweep](Balance.md#the-long-watch--19-december-2026) has the full tables and what they do not show.
