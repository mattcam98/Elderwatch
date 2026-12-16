# Progression design

How Elderwatch keeps a player moving from the first road to the last level. Progression is mostly horizontal: new ways to play, not bigger numbers. Vertical gains (starting gold, sockets) are small, and each one opens a choice.

## Time horizons

| Horizon | Length | What the player is chasing |
|---|---|---|
| Moment | Seconds | Reactions announced on the field, shields breaking, legendary rune abilities firing, Halo hearts restored |
| Wave | 30–60 s | Upgrade paths, a rank 3 ability, a hero skill timed for the boss, swapping a rune between waves |
| Watch | 4–12 min | The haul: renown fills the bar, a level may land, a rune reveals with its rarity's light and sound |
| Session | 20–40 min | The next level unlock, a contract, the next road, a first Heroic clear for its epic rune |
| Campaign | Days | 15 levels, 15 runes, 12 relics, 12 contracts, 4 reactions and 9 foes in the codex, vigil records |

## Levels

Renown sets the level. Early levels come quickly (25 renown apart), later ones slowly (110 apart). Every level unlocks something you can see. The Heroes panel shows the bar, the next unlock and the full track.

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
| 10 | 350 | Epic or better rune on every Heroic win |
| 11 | 420 | +5 starting gold |
| 12 | 500 | Rune socket IV |
| 13 | 590 | Rune dust doubles |
| 14 | 690 | +5 starting gold |
| 15 | 800 | Rune socket V, the title Elder of the Watch |

Renown sources: wins (first clears pay most), Heroic wins (30 first, 12 again), contracts (10 each), discoveries (5 each), Inscription and vigils. Losses pay a little, scaled by kills, so a failed attempt still moves the bar.

## Runes

Fifteen unique runes, three per tower. Rare runes refine a tower. Epic runes change how it fights. Legendary runes add a timed ability with its own effect. A socket holds one rune and applies it to every tower of that type, so five sockets cover all five towers. Runes swap freely between waves.

| Tower | Rare | Epic | Legendary |
|---|---|---|---|
| Archer | Ricochet Fletching: arrows bounce for 35% | Seeker’s Mark: every 6th arrow sears | Galeheart Quiver: every 8 s, a gale lance through the lane for 50, with knockback |
| Ember | Searing Pitch: blasts ignite, +4 burn | Twin Comet: a second comet for 60% | Phoenix Cinder: burning deaths erupt and spread fire |
| Frost | Glacial Heart: +15% reach | Rimeshackle: every 3rd pulse roots | Winter’s Crown: every 9 s, a 4 s blizzard on the thickest crowd |
| Storm | Copper Coil: +1 hop, 15% farther | Static Field: strikes leave a shocking field | Skyforge Rod: every 5th strike triples, stuns and leaps to every shocked foe |
| Dawn | Morning Glass: +10% reach, longer sear | Halo of Mercy: kills restore up to 3 gate health | Dawnbreaker: every 11 s, a beam through the strongest foe for 110 in line |

### Drops

- The first clear of each road always drops a rune. Replays drop one 35% of the time, or 50% when flawless.
- A first Heroic win drops an epic or better, with a strong legendary chance. Repeat Heroic wins drop 60% of the time. From level 10 every Heroic drop is epic or better.
- Delves still give their epic relics, then a rune 50% of the time. Vigils that hold 10 waves roll once.
- The base roll is 4% legendary (8% from level 8) and 22% epic. Bad-luck protection guarantees an epic after four rare finds in a row and a legendary within 12 finds.
- Runes never duplicate. Drops favour towers you have unlocked. Once all 15 are found, finds become rune dust: 10 ore, or 20 from level 13.

## Reactions

Elements on the same foe react. Each reaction is announced on the field, plays a cue and enters the codex for 5 renown on first sight. Reactions reward mixed builds without forcing them: Frost+Storm and Tempest went from 1–2 scripted wins to 8–9 once reactions were in.

| Reaction | Recipe | Effect |
|---|---|---|
| Thermal Shock | Ember + Frost | Consumes burn and chill for a burst: 20 + 6% max health (2% on bosses), half to neighbours |
| Superconduct | Storm + Frost | Brittle for 3 s and 12 damage around the target |
| Overload | Storm + Ember | 30 damage around the target and knockback on non-bosses |
| Pinpoint | Dawn + Archer | Arrows on seared foes deal 30% more and pierce armour |

## Foes that change strategy

New foes arrive in campaign order, so each one asks a new question when the player has the tools to answer it.

| Foe | First seen | Question it asks | Answer |
|---|---|---|---|
| Warden | Cinder Abbey | A bronze shield worth 110% of its health. Arrows deal half to it | Storm deals double to shields |
| Wisp | Deep Choir | Flies straight from entry to gate, skipping the lane. Ember and Frost can’t reach it | Archers, Storm, Dawn and towers near the gate |
| Mender | Fifth road | Heals nearby foes 6% every 2.5 s | Strong or First aim, burst, Dawn |

## Heroic roads

From level 4, any cleared road can be replayed as Heroic: health ×1.2, every foe type on every road, and a land rule that bans a familiar answer.

| Land | Rule |
|---|---|
| Thornvale | Iron toll: arrows deal 40% less, Wardens doubled |
| Cinder Abbey | Ashfall: foes can’t burn, Menders doubled |
| Deep Choir | Silent choir: no hero skills, Wisps doubled |

The first Heroic win on a road pays 30 renown, 15 ore and an epic or better rune. The Atlas marks each road's Heroic entry and whether it is won.

## Contracts

Twelve one-time contracts each pay 10 ore and 10 renown. The new six point at the new systems: discover all four reactions, socket a rune, clear a Heroic road, win five roads flawlessly, hold 15 vigil waves and find a legendary rune.

## Feedback

- **Haul screen.** The renown bar fills, then a level-up banner lists what opened, then each find reveals one at a time: rare (blue, chime), epic (violet, rising triad), legendary (orange, rays, brass call and bell cascade). Respects Reduce Motion.
- **Field.** Each reaction has its own burst and label. Galeheart flies as a spearhead with wind ribbons. Dawnbreaker is a swelling band of light with a screen shake. Phoenix fire rises in two wings. Blizzards and static fields tint their ground. Wardens show a shield ring that breaks into shards. Wisps are glowing orbs with orbiting motes. Menders glow green and pulse.
- **Navigation.** The Runes tab shows a dot when a free socket fits a rune you own. Quests shows a dot for claimable contracts.
- **Sound.** `Tools/Cues.py` renders the rarity, level-up and reaction cues in pure Python.

## Balance guard

`Tools/check.sh` runs seven scripted builds across every mission in three tables: fresh, geared (runes by stage) and Heroic. Each table must have at least two winning builds on every mission (three when geared), and no build may be flawless everywhere. Latest result:

| Table | Winning builds per mission |
|---|---|
| Fresh | 2–6 |
| Geared | 3–6 |
| Heroic | 2–6 |

Geared mono-Archers win all 12 missions, 10 flawlessly. That is acceptable for a fully geared player, but it is the first place to look if Archers dominate real play.
