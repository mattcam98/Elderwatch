# Progression design

How Elderwatch keeps a player moving from the first road to the last level. Progression is mostly horizontal: new ways to play, not bigger numbers. Vertical gains (starting gold, sockets) are small, and each one opens a choice.

## Time horizons

| Horizon | Length | What the player is chasing |
|---|---|---|
| Moment | Seconds | Reactions announced on the field, shields breaking, legendary rune abilities firing, Halo hearts restored |
| Wave | 30–60 s | Upgrade paths, a rank 3 ability, a hero skill timed for the boss, swapping a rune between waves |
| Watch | 5–12 min | The haul: renown fills the bar, a level may land, a rune reveals with its rarity's light and sound |
| Session | 20–40 min | The next level unlock, a contract, the next road, a first Heroic clear for its epic rune |
| Campaign | Days | 15 levels, 8 towers, 24 runes, 12 relics, 12 contracts, 4 reactions and 10 foes in the codex, vigil records |

## Within a watch

Each wave has two packs. Once the first pack enters, the next waits four seconds. Foes already on the road keep moving. The header shows the gold delivery while the field stays clear for aiming. The bar under the enemy count shows arrivals. Split golems can increase the enemy count without pushing the arrival bar backwards.

| Wave | Gold at the break | Gold towards the next wave |
|---|---:|---:|
| 1–2 | 40 | 75 |
| 3 onwards | 25 | 55 |

Kill income still depends on the foe and road. Steward adds 8 to the between-wave payment, and each Tithe adds 45. The final wave has no next-wave payment. Battle gold resets on departure. Auto waits seven seconds between waves, and the player can always call the next wave early. All timings use simulation seconds, so 2× halves the wait.

Roads run 8 + land + 2 × tier waves: Pilgrimages 8–10, Night watches 10–12, Hollow oaths 12–14. Delves have 12, with the mid-boss on wave 6 and the lord on wave 12. Every road opens with the same four lessons, then cycles through the rest:

| Formation | The question it asks | Spacing |
|---|---|---|
| Single file | Does the defence cover the road? | 0.7–1.2 s |
| Wolf rush | Can it slow fast foes early? | 0.55 s |
| Tight packs | Does splash or pierce have a crowd? Packs keep to one lane and stay plain | 0.16 s inside, 2.6 s between packs of six |
| Armoured column | Can it blast or pierce golems? | 1.25 s |
| Shades | Can it see veiled foes? The first road mixes one in eight into goblins | 0.7–1.2 s |
| Wisps overhead | Can it hit the sky? From the third road | 0.7–1.2 s |
| Menders in the column | Can it focus the healers? From the second Night watch | 0.4 s inside, 1.9 s between |
| Siege ram | Where does the shell break? From the second Night watch | Rams lead the second pack |
| Boss | Everything, with the land's power | As the road |

The wave preview names the formation and shows its signature foe. The Siege Ram is slow, takes 42% from arrows like a golem, ignores stuns and pushback, cracks visibly and audibly at half health, and breaks into four wolves where it dies. An early break leaves the most road to catch them; Heavy Shot, Bodkin, Storm and Ballista bolts are the natural counters.

Health grows by 10% per wave plus 1.3% times the square of the wave index (0.8% on the first road). Income stays near 150–200 gold per wave, so upgrades carry the defence.

[Run pacing](../Tests/RunPacing.swift) checks the study's two clocks: a three-tower opening that saves for one path must reach rank 3 within the first 60% of waves and still have at least half of the combat time to come. Every one of the eighteen paths reaches rank 3 in wave 3 or 4 and spends 75–85% of the run's combat at rank 3. Previously rank 3 landed on wave 3 of 4 with about 80 seconds left.

A defeat names its costliest breach: an unseen Shade points at detection, Wisps over an Ember and Frost defence point at the sky, a foe at high health points at coverage, otherwise the foe's hint. Rank 2 previews say which path they cap at rank 1.

The training yard, open after Thornvale, is an endless vigil with every foe, 50,000 gold, no lost hearts and no rewards, for comparing finished paths without replaying a run.

## Towers and the roster

Five towers are open from the start or early: Archer, Ember and Frost at once, Storm after the first road and Dawn after the second. Three more unlock on the Night watch roads, so each land's hardest standard road pays out a new way to fight:

| Tower | Role | Unlocks after | Paths (rank 3) | Answers |
|---|---|---|---|---|
| Thorn | Damage over time | Thornvale • Night watch | Blight (Withering: blighted deaths spread blight) · Briar (Strangleroot: every 9 s, roots the three strongest) | Menders and Cinders regeneration: blight stops healing. Golems and bosses: stacks ignore armour |
| Ballista | Line damage | Cinder Abbey • Night watch | Piercer (Lance: every 4th bolt triples and knocks back) · Winch (Barrage: every 8 s, 5 bolts in a fan) | Long straight roads and packs in single file. Double damage to Warden shields |
| Belfry | Control and support | The Deep Choir • Night watch | Carillon (Grand Peal: every 12 s, every foe takes 40 and is knocked back) · Knell (Requiem: every 3rd toll stuns) | Fast packs and leaks near the gate. Its toll reaches hidden Shades. Vespers lifts nearby crit chance by 10 points |

Each new tower teaches one rule the first five don't: blight stacks (up to 3; with Virulence, two per hit up to 5) at 6 damage per second per stack and blocks healing; bolts strike every foe on a line out to full reach; tolls push foes back along the road. Knockback has a 1.6 s recovery per foe, undoes at most 60% of the ground gained since the last push and never moves bosses or rams. Stacked Belfries and Frosts can't hold a road indefinitely (rules tests walk a golem to the gate past Grand Peal belfries, and past Knell belfries mixed with Deep Chill frosts).

The battle shop holds five towers. Heroes › Towers lists all eight with their role and unlock road, and a tap adds or removes one between waves. Until the player edits it, the roster is the first five towers unlocked. A newly unlocked tower joins automatically while there is room; otherwise the haul says to add it in Heroes. Before five towers are unlocked, the shop fills its spare slots with the next locked towers so the player can see what is coming.

## Levels

Renown sets the level. Early levels come quickly (25 renown apart), with up to 75 renown between late levels. Every level unlocks something you can see. The Heroes panel shows the bar, the next unlock and the full track.

| Level | Renown | Unlock |
|---|---|---|
| 2 | 25 | Guild training, rune socket I |
| 3 | 50 | Discipline talents, +5 starting gold |
| 4 | 75 | Heroic roads, +5 starting gold |
| 5 | 100 | Mastery talents, +5 starting gold |
| 6 | 140 | Rune socket II |
| 7 | 185 | Second relic slot |
| 8 | 235 | +5 starting gold, legendary runes twice as often |
| 9 | 290 | Rune socket III |
| 10 | 350 | A find on every Heroic win, epic or better while available |
| 11 | 410 | +5 starting gold |
| 12 | 475 | Rune socket IV |
| 13 | 545 | Rune dust doubles |
| 14 | 615 | +5 starting gold |
| 15 | 690 | Rune socket V, the title Elder of the Watch |

Renown sources: wins (first clears pay most), Heroic wins (30 first, 12 again), contracts (10 each), discoveries (5 each), Inscription and vigils. Losses pay a little, scaled by kills, so a failed attempt still moves the bar.

## Runes

Twenty-four unique runes, three per tower. Rare runes refine a tower. Epic runes change how it fights. Legendary runes add a timed ability with its own effect. A socket holds one rune and applies it to every tower of that type. Five sockets match the five-tower roster, so a full roster can be fully socketed. Runes swap freely between waves.

| Tower | Rare | Epic | Legendary |
|---|---|---|---|
| Archer | Ricochet Fletching: arrows bounce for 35% | Seeker’s Mark: every 6th arrow sears | Galeheart Quiver shares one lance across all Archers every 8 s, dealing 50 in a line with knockback |
| Ember | Searing Pitch: blasts ignite, +4 burn | Twin Comet: a second comet for 60% | Phoenix Cinder: burning deaths erupt and spread fire |
| Frost | Glacial Heart: +15% reach | Rimeshackle: every 3rd pulse roots | Winter’s Crown: every 9 s, a 4 s blizzard on the thickest crowd |
| Storm | Copper Coil: +1 hop, 15% farther | Static Field: strikes leave a shocking field | Skyforge Rod: every 5th strike triples, stuns and leaps to every shocked foe |
| Dawn | Morning Glass: +10% reach, longer sear | Halo of Mercy: kills restore up to 3 gate health | Dawnbreaker: every 11 s, a beam through the strongest foe for 110 in line |
| Thorn | Nettle Sap: blight lasts 2 s longer | Wildgrowth Seed: each hit also blights the nearest other foe | Heartwood Briar: every 10 s, thorns erupt under the largest group for 3 blight and a 1 s root |
| Ballista | Tempered Rails: +15% reach | Chainshot: bolts knock foes back | Skypiercer Bolt: every 12 s, a bolt across the field through the strongest foe for 160 that pins all it hits |
| Belfry | Bronze Tongue: +15% toll radius | Sanctus Bell: tolls sear for 2 s | The Elder Bell: every 10 s, foes near the gate are knocked far back, wherever the Belfry stands |

### Drops

- The first clear of each road always drops a rune. Replays drop one 35% of the time, or 50% when flawless.
- A first Heroic win drops an epic or better, with a strong legendary chance. Repeat Heroic wins drop 60% of the time until level 10, then 100%. First clears and level 10+ wins prioritise epic or better. If both tiers are exhausted, the player receives a missing rare, then dust when complete.
- Delves still give their epic relics, then a rune 50% of the time. Vigils that hold 10 waves roll once.
- The base roll is 4% legendary (8% from level 8) and 22% epic. The chance to find a rune, its rarity and the choice within its tier use separate draws. A first Heroic clear adds 30 percentage points to the legendary roll. Bad-luck protection guarantees epic or better by find four since the last epic or better and a legendary by find nine since the last legendary, while available. The Runes forecast counts finds, so a replay without a drop leaves it unchanged.
- Runes never duplicate. Drops favour towers you have unlocked. Once all 24 are found, finds become rune dust: 10 ore, or 20 from level 13.

## Estimated watch counts

[Tests/Pacing.swift](../Tests/Pacing.swift) settles 5,000 seeded routes using the game’s reward rules. Each plays nine roads, three delves, nine Heroics, then repeats Heroics in order. All watches win without a flawless bonus. The active route discovers each foe, sees one new reaction per watch for four watches, fields three tower types, sockets the first rune, forges on wins 2 and 9 if possible and claims contracts promptly. It assumes 30 kills per win and no time away. The wins-only column counts just settlement renown. This isolates the level curve from contracts and discoveries.

| Level | Active median before | Active median now | Wins only now |
|---|---:|---:|---:|
| 1 | 0 | 0 | 0 |
| 2 | 1 | 1 | 2 |
| 3 | 1 | 1 | 3 |
| 4 | 1 | 1 | 4 |
| 5 | 2 | 2 | 5 |
| 6 | 3 | 3 | 7 |
| 7 | 4 | 4 | 10 |
| 8 | 5 | 6 | 12 |
| 9 | 8 | 9 | 14 |
| 10 | 11 | 10 | 16 |
| 11 | 13 | 12 | 18 |
| 12 | 15 | 14 | 20 |
| 13 | 18 | 17 | 23 |
| 14 | 21 | 19 | 29 |
| 15 | 31 | 21 | 35 |

The active route earns 180 + 75 + 270 = 525 renown from first wins, 65 from 13 discoveries and 100 from ten contracts. This puts the fifth socket at the last unique clear. The prior 800 threshold left 110 renown after that, or ten more 12-renown Heroic wins. A player who skips the side goals can still face seven wins between the last two levels. The earlier level 8 in the old model partly reflects a bug that paid the delve contract for reaching level 7.

| First rune of tier | Mean before → now | Median before → now | 90th percentile before → now |
|---|---:|---:|---:|
| Epic only | 2.91 → 2.98 | 3 → 3 | 4 → 4 |
| Legendary | 9.36 → 7.55 | 11 → 9 | 13 → 9 |

The first three ordinary finds each have a 74% chance to be rare if no higher tier has appeared. The chance of at least one epic **or better** by the third is 1 − 0.74³, about 59.5%. Find four closes the gap. A legendary can precede the first exact epic. With nine guaranteed road finds, every such route reaches a legendary before entering a delve. Human play, failed watches, idle renown and taking a Heroic earlier will change the timing.

## Hits and critical strikes

Tap a tower for its next attack’s hit chance, critical chance **given a hit**, and critical damage. Each purchased rank on either path adds one percentage point to crit chance. A standard critical deals 150% damage before resistances and shields. A missed attack consumes the shot and applies no damage or on-hit effects. For example, an unranked Archer has a 96% × 8% = 7.68% chance to fire a critical per attempt.

| Tower | Hit chance | Base crit on hit | Crit on hit with four ranks |
|---|---:|---:|---:|
| Archer | 96% | 8% | 12% |
| Ember | 100% | 8% | 12% |
| Frost | 100% | 5% | 9% |
| Storm | 100% | 7% | 11% |
| Dawn | 98% | 10% | 14% |

Each direct target rolls separately, including both Twin String arrows, foes in an Ember blast, Frost pulses, Storm hops and both Tuning Fork targets. Deadshot replaces the roll on every fourth volley with a guaranteed hit for 600% damage. The ordinary multiplier never stacks with it. Attack modifiers such as Thunderhead still affect the basic strike. Additional damage from hero skills, reactions, standalone abilities, ricochets, Radiance splash and hazards has no extra hit or critical roll.

White numbers show ordinary damage. A yellow number is slightly larger and rises farther. The amount is the combined loss of shield and health after mitigation, rounded to the nearest whole point with a minimum of one for positive damage. Overkill is excluded. Misses display “Miss”. Ongoing damage accumulates per foe for up to 0.6 seconds. A crowded field gives criticals priority. Reduce Motion and battery saver replace the rise and scale animation with a fade. Critical strikes add a short four-point glint and brass chime at projectile arrival. The glint has a 150 ms cooldown and the sound has a 340 ms cooldown in real time, including at 2× speed. A boss defeat takes priority over the chime. Hiding numbers leaves the impact cues enabled. Reduce Motion and battery saver suppress the glint.

Discoveries and their level unlocks use the existing strip above the tower shop. The queue waits while a tower is selected, placement is active or a menu covers the field. Claiming a contract that raises the watch level shows the unlocks in the quest log. Rare, epic and legendary items carry blue, violet and amber accents, with rarity names on drops and in the collection’s accessibility labels.

The simulation uses a deterministic SplitMix64 sequence starting from the road ID. The current state travels with the battle save. Replaying the same road with identical inputs gives the same results. Hiding numbers in Pause changes only the presentation.

## Reactions

Elements on the same foe react. Each reaction is announced on the field, plays a cue and enters the codex for 5 renown on first sight. Reactions reward mixed builds without forcing them: Frost+Storm and Tempest went from 1–2 scripted wins to 8–9 once reactions were in.

| Reaction | Recipe | Effect |
|---|---|---|
| Thermal Shock | Ember + Frost | Consumes burn and chill for a burst: 20 + 6% max health (2% on bosses), half to neighbours |
| Superconduct | Storm + Frost | Brittle for 3 s and 12 damage around the target |
| Overload | Storm + Ember | 30 damage around the target and knockback on non-bosses |
| Pinpoint | Dawn + Archer | Arrows on seared foes deal 30% more, pierce armour and hit shields at full strength |

## Foes that change strategy

New foes arrive in campaign order, so each one asks a new question when the player has the tools to answer it.

| Foe | First seen | Question it asks | Answer |
|---|---|---|---|
| Warden | Cinder Abbey | A bronze shield worth 110% of its health. Arrows deal half to it even with Bodkin, unless seared | Storm deals double to shields |
| Wisp | Deep Choir | Flies straight from entry to gate, skipping the lane. Ember and Frost can’t target it | Archers, Storm, Dawn and towers near the gate |
| Mender | Fifth road | Heals nearby foes 6% every 2.5 s (1.5% for bosses) | Strong or First aim, burst, Dawn |

## Heroic roads

From level 4, any cleared road can be replayed as Heroic: health ×1.2 (×1.08 in the Deep Choir, which also removes casting), special foes on every road, and a land rule that bans a familiar answer.

| Land | Rule |
|---|---|
| Thornvale | Iron toll: arrows deal 40% less, Wardens doubled |
| Cinder Abbey | Ashfall: foes can’t burn, Menders doubled |
| Deep Choir | Silent choir: no hero skills, Wisps doubled |

The first Heroic win on a road pays 30 renown, 15 ore and a find, epic or better while available. The Atlas marks each road's Heroic entry and whether it is won.

## Contracts

Twelve one-time contracts each pay 10 ore and 10 renown. The new six point at the new systems: discover all four reactions, socket a rune, clear a Heroic road, win five roads flawlessly, hold 15 vigil waves and find a legendary rune.

## Feedback

- **Haul screen.** The renown bar fills, then a level-up banner lists what opened, then each find reveals one at a time: rare (blue, chime), epic (violet, rising triad), legendary (orange, rays, brass call and bell cascade). Reduce Motion skips the reveal delays and springs. Haptics follow the in-game setting.
- **Field.** Each reaction has its own burst and label. Galeheart flies as a spearhead with wind ribbons. Dawnbreaker is a swelling band of light with a screen shake. Phoenix fire rises in two wings. Blizzards and static fields tint their ground. A bronze Warden drops its kite shield when the shield ring breaks. Wisps have swept wings and a diamond core. Menders carry a jade staff with a pale cross. The first upgrade adds a side piece, the second pairs the sides and the third raises a crown. Pieces stand behind the tower, so the roof, flame, crystal, orb or sun that names the family stays visible at every rank. Reaching rank 3 also calls out the ability's name. Mixed builds keep a gem or a second side piece, and the pips record both ranks. [Tower lineup](Preview/TowerRanks.png) shows base towers, then ranks 1–3 of the first and second paths.
- **Navigation.** The Runes tab shows a dot when a free socket fits a rune you own. Quests shows a dot for claimable contracts.
- **Sound.** `Tools/Cues.py` renders the rarity, level-up and reaction cues in pure Python.

## Balance guard

`Tools/check.sh` runs seven scripted builds across every mission in three tables: fresh, geared (runes by stage) and Heroic. Each table must have at least two winning builds on every mission (three when geared), and no build may be flawless everywhere. Latest result:

| Table | Winning builds per mission |
|---|---|
| Fresh | 2–6 |
| Geared | 4–7 |
| Heroic | 2–6 |

[Full before and after results](Balance.md#two-pack-waves). Geared mono-Archers clear 11 of 12 missions and finish 10 flawlessly. The mixed Firelight script clears all 12 geared missions. These scripts measure specific placements and buying orders.
