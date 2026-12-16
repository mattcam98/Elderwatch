# Balance sweep • 16 December 2026

[Jump to the wave and tower progression comparison](#two-pack-waves).

[Reference builds](../Tests/Balance.swift) used the same placement grid, spending order, heroes and gear before (3e53d5d) and after this pass. Each cell shows **before → after**. A single value is unchanged. ♥ gives gate health at victory. ✗w gives the wave lost. Routes counts victorious builds. Mission IDs 0–2 are Pilgrimage, 3–5 Night watch, 6–8 Hollow oath and 9–11 delves, each in Thornvale, Abbey and Choir order.

The scripts isolate combat from the economy. Fresh gives 20 renown per prior road, Geared adds 30 and selects the highest allowed rune tier per deck, and Heroic adds another 150. Scripts can use a hero or gear earlier than normal play allows. These are deterministic stress tests. Player win rates and optimal play remain unknown.

## Fresh

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ✗w4 | ✗w4 | ✗w4 | ♥12 | ♥12 | ♥12 | ✗w4 | 3 |
| 1 | ♥6 → ♥4 | ✗w5 | ♥12 | ✗w5 | ♥12 | ✗w5 | ♥12 | 4 |
| 2 | ♥8 → ♥6 | ✗w5 | ✗w6 | ♥12 | ✗w6 | ♥12 | ♥12 | 4 |
| 3 | ♥12 | ✗w5 | ✗w5 | ♥12 | ♥12 | ♥12 | ✗w5 | 4 |
| 4 | ✗w6 | ✗w5 | ♥12 | ✗w6 | ✗w6 | ✗w6 | ♥12 | 2 |
| 5 | ♥8 → ♥7 | ✗w5 | ✗w7 | ♥10 → ♥9 | ✗w7 | ♥12 | ♥12 | 4 |
| 6 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥6 | ♥12 | ♥12 | 6 |
| 7 | ✗w7 | ✗w5 | ♥12 | ✗w7 | ♥8 | ♥8 | ✗w7 | 3 |
| 8 | ✗w8 | ✗w5 | ✗w8 | ♥12 → ♥10 | ✗w7 | ♥12 | ♥12 | 3 |
| 9 | ✗w4 | ✗w4 | ♥12 | ♥12 | ✗w7 | ♥12 | ✗w4 | 3 |
| 10 | ✗w4 | ✗w4 | ♥12 | ✗w4 | ♥2 | ✗w4 | ♥12 | 3 |
| 11 | ♥12 | ✗w4 | ✗w4 | ♥10 → ♥5 | ✗w7 | ♥12 | ✗w4 | 3 |
| wins | 6 | 0 | 6 | 8 | 6 | 9 | 7 | – |
| flawless | 3 | 0 | 6 | 6 → 5 | 3 | 8 | 7 | – |

## Geared

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ♥12 | ♥12 | ✗w4 | ♥12 | ♥12 | ♥12 | ✗w4 | 5 |
| 1 | ♥10 → ♥8 | ♥6 | ♥12 | ✗w5 | ♥12 | ✗w5 | ♥12 | 5 |
| 2 | ♥8 | ✗w5 | ✗w6 | ♥12 | ♥10 | ♥12 | ♥12 | 5 |
| 3 | ♥12 | ✗w5 | ✗w5 | ♥12 | ♥12 | ♥12 | ♥11 | 5 |
| 4 | ♥12 | ✗w5 | ♥12 | ♥11 | ♥10 | ♥11 | ♥12 | 6 |
| 5 | ♥12 | ✗w5 | ✗w7 | ♥12 | ✗w7 | ♥12 | ♥12 | 4 |
| 6 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥10 | ♥12 | ♥12 | 6 |
| 7 | ♥12 → ✗w7 | ✗w5 | ♥12 | ♥12 → ✗w7 | ♥10 → ♥8 | ♥12 | ♥12 | 6 → 4 |
| 8 | ♥12 | ✗w6 | ✗w8 | ♥12 | ✗w8 | ♥12 | ♥12 | 4 |
| 9 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥10 | ♥12 | ♥12 | 6 |
| 10 | ♥12 → ✗w7 | ✗w4 | ♥12 | ♥12 → ♥11 | ♥4 | ♥12 | ♥12 | 6 → 5 |
| 11 | ♥12 | ✗w5 | ✗w7 | ♥12 | ✗w6 | ♥12 | ✗w4 | 3 |
| wins | 12 → 10 | 2 | 6 | 11 → 10 | 9 | 11 | 10 | – |
| flawless | 10 → 8 | 1 | 6 | 10 → 8 | 3 | 10 | 9 | – |

## Heroic

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ✗w4 | ♥5 | ♥12 | ♥12 → ♥11 | ♥12 | ♥11 | ♥12 | 6 |
| 1 | ♥12 → ♥8 | ✗w5 | ♥12 | ♥12 → ♥11 | ♥10 | ♥12 | ♥12 | 6 |
| 2 | ♥12 → ✗w6 | ✗w5 | ✗w6 → ♥12 | ♥12 | ✗w6 | ♥12 | ✗w6 → ♥11 | 3 → 4 |
| 3 | ✗w4 → ✗w3 | ✗w5 | ✗w5 | ♥12 → ♥8 | ♥12 | ✗w5 | ✗w5 | 2 |
| 4 | ♥12 → ✗w6 | ✗w3 | ♥12 | ♥10 → ♥9 | ♥10 → ♥12 | ♥12 | ♥12 | 6 → 5 |
| 5 | ♥12 → ✗w7 | ✗w5 | ✗w7 | ♥10 → ✗w7 | ✗w6 | ♥11 → ♥10 | ✗w7 → ♥6 | 3 → 2 |
| 6 | ♥2 → ✗w3 | ✗w5 | ♥12 | ♥5 → ✗w5 | ♥12 | ♥12 | ♥12 | 6 → 4 |
| 7 | ♥12 → ✗w7 | ✗w4 | ♥12 | ✗w7 → ✗w5 | ♥6 | ♥12 → ♥10 | ✗w7 | 4 → 3 |
| 8 | ♥12 → ✗w8 | ✗w4 → ✗w5 | ✗w8 | ♥4 → ✗w7 | ✗w6 | ♥12 | ♥7 → ♥8 | 4 → 2 |
| wins | 7 → 1 | 1 | 5 → 6 | 8 → 5 | 6 | 8 | 5 → 7 | – |
| flawless | 6 → 0 | 0 | 5 → 6 | 4 → 1 | 3 → 4 | 6 → 5 | 4 | – |

## What changed during tuning

- Separating Warden shields from golem armour alone left geared Archers at 12 wins and 10 flawless. A seared Warden still takes full arrow damage. Galeheart now shares its eight-second timer among Archers, keeping the 50-damage lance and pushback useful to a lone archer. The first shared-timer trial left only Beacon winning Heroic 5 among the reference builds. A six-second, 65-damage trial brought back all 12 geared wins.
- The Deep Choir combines silence with extra Wisps, so the final pass lowered its Heroic health multiplier from 1.20 to 1.08. This restored a second solution on Heroic 5 (Tempest) and left Heroic 8 with two. The other lands kept 1.20. Geared Archer wins must stay between 6 and 11. The Heroic Archer result warrants watching in player tests.
- A separate Firelight run with Mara, two Embers, Dawn and Storm won all 12 geared missions. It prioritises Pyre, Beacon and Conduit. This build cannot satisfy any of the seven-build minimums. Solo Ember remains weak against veiled and airborne foes.

## Critical strikes

These tables compare the preceding balance pass with the final hit and critical rolls. The same seven scripts and notation apply. The original tables above remain a record of the earlier changes.

In the first trial, Ember at 97% accuracy and Storm at 98% left only Frost+Storm winning the Fresh Ashen Reliquary. Guaranteeing contact for blast, pulse and chain targets restored Siege and Tempest there. Archer and Dawn keep an accuracy check. The separate geared Firelight script still wins all 12 missions.

### Fresh

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ✗w4 → ♥9 | ✗w4 | ✗w4 | ♥12 | ♥12 | ♥12 | ✗w4 | 3 → 4 |
| 1 | ♥4 → ♥5 | ✗w5 | ♥12 | ✗w5 | ♥12 → ♥8 | ✗w5 | ♥12 | 4 |
| 2 | ♥6 | ✗w5 | ✗w6 | ♥12 | ✗w6 | ♥12 | ♥12 | 4 |
| 3 | ♥12 → ♥8 | ✗w5 | ✗w5 | ♥12 | ♥12 | ♥12 → ♥7 | ✗w5 | 4 |
| 4 | ✗w6 | ✗w5 | ♥12 | ✗w6 | ✗w6 | ✗w6 → ♥8 | ♥12 | 2 → 3 |
| 5 | ♥7 | ✗w5 | ✗w7 | ♥9 → ♥10 | ✗w7 | ♥12 | ♥12 | 4 |
| 6 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥6 → ♥8 | ♥12 | ♥12 → ♥9 | 6 |
| 7 | ✗w7 | ✗w5 | ♥12 | ✗w7 | ♥8 → ♥4 | ♥8 → ♥10 | ✗w7 → ♥12 | 3 → 4 |
| 8 | ✗w8 | ✗w5 | ✗w8 | ♥10 | ✗w7 → ✗w8 | ♥12 | ♥12 | 3 |
| 9 | ✗w4 | ✗w4 | ♥12 | ♥12 | ✗w7 | ♥12 | ✗w4 | 3 |
| 10 | ✗w4 | ✗w4 | ♥12 | ✗w4 | ♥2 | ✗w4 | ♥12 | 3 |
| 11 | ♥12 | ✗w4 → ✗w5 | ✗w4 | ♥5 → ♥6 | ✗w7 | ♥12 | ✗w4 | 3 |
| wins | 6 → 7 | 0 | 6 | 8 | 6 | 9 → 10 | 7 → 8 | – |
| flawless | 3 → 2 | 0 | 6 | 5 | 3 → 2 | 8 → 7 | 7 | – |

### Geared

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ♥12 | ♥12 | ✗w4 | ♥12 | ♥12 | ♥12 | ✗w4 | 5 |
| 1 | ♥8 | ♥6 | ♥12 | ✗w5 | ♥12 | ✗w5 | ♥12 | 5 |
| 2 | ♥8 | ✗w5 | ✗w6 | ♥12 | ♥10 | ♥12 | ♥12 | 5 |
| 3 | ♥12 → ♥10 | ✗w5 | ✗w5 | ♥12 | ♥12 | ♥12 | ♥11 → ♥10 | 5 |
| 4 | ♥12 | ✗w5 | ♥12 | ♥11 | ♥10 → ♥12 | ♥11 → ♥12 | ♥12 | 6 |
| 5 | ♥12 | ✗w5 | ✗w7 | ♥12 | ✗w7 | ♥12 | ♥12 | 4 |
| 6 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥10 | ♥12 | ♥12 | 6 |
| 7 | ✗w7 | ✗w5 | ♥12 | ✗w7 | ♥8 → ♥10 | ♥12 | ♥12 | 4 |
| 8 | ♥12 | ✗w6 | ✗w8 | ♥12 | ✗w8 | ♥12 | ♥12 | 4 |
| 9 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥10 → ♥8 | ♥12 | ♥12 | 6 |
| 10 | ✗w7 | ✗w4 | ♥12 | ♥11 → ♥12 | ♥4 → ♥8 | ♥12 | ♥12 | 5 |
| 11 | ♥12 | ✗w5 | ✗w7 → ♥12 | ♥12 | ✗w6 | ♥12 | ✗w4 | 3 → 4 |
| wins | 10 | 2 | 6 → 7 | 10 | 9 | 11 | 10 | – |
| flawless | 8 → 7 | 1 | 6 → 7 | 8 → 9 | 3 → 4 | 10 → 11 | 9 | – |

### Heroic

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ✗w4 | ♥5 | ♥12 | ♥11 | ♥12 | ♥11 | ♥12 | 6 |
| 1 | ♥8 | ✗w5 | ♥12 | ♥11 → ♥10 | ♥10 → ♥12 | ♥12 | ♥12 | 6 |
| 2 | ✗w6 | ✗w5 | ♥12 | ♥12 | ✗w6 | ♥12 | ♥11 | 4 |
| 3 | ✗w3 | ✗w5 | ✗w5 | ♥8 | ♥12 | ✗w5 | ✗w5 | 2 |
| 4 | ✗w6 | ✗w3 | ♥12 | ♥9 → ♥5 | ♥12 | ♥12 | ♥12 | 5 |
| 5 | ✗w7 | ✗w5 | ✗w7 | ✗w7 | ✗w6 | ♥10 | ♥6 → ♥8 | 2 |
| 6 | ✗w3 | ✗w5 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥12 | 4 |
| 7 | ✗w7 | ✗w4 | ♥12 | ✗w5 → ✗w7 | ♥6 → ♥8 | ♥10 → ♥12 | ✗w7 | 3 |
| 8 | ✗w8 | ✗w5 | ✗w8 | ✗w7 → ✗w8 | ✗w6 | ♥12 | ♥8 → ♥9 | 2 |
| wins | 1 | 1 | 6 | 5 | 6 | 8 | 7 | – |
| flawless | 0 | 0 | 6 | 1 | 4 → 5 | 5 → 6 | 4 | – |

## Two-pack waves

The same [reference builds](../Tests/Balance.swift) ran on f67e462 and on the two-pack rules. Entries below compare remaining hearts, or the wave lost. Unchanged outcomes appear once. These scripts spend between waves. The separate [run timing test](../Tests/RunPacing.swift) spends during combat.

### Time to rank 3

The first road starts with an Archer and Ember. The script adds a second Archer, buys a single path on the first Archer, then invests in Ember. Mara casts against six or more foes or a boss. No sockets or relics. All times are combat seconds at 1× and exclude time in menus and between waves.

| Thornvale | Before, wave lengths | After, wave lengths | Rank 3 at | Time at rank 3 |
|---|---|---|---:|---:|
| Marksman | 15 / 17 / 36 / 47 | 32 / 34 / 46 / 54 | 77 s | 87 s |
| Volley | 15 / 16 / 39 / 47 | 31 / 30 / 48 / 57 | 85 s | 80 s |

Both original runs ended in defeat at rank 2. Both new runs won with 12 hearts. Spendable earnings through wave 2 rose from 154 to 338 gold, including kills. The added gold lets the player choose between a fourth tower and saving for a final ability. Durations are rounded per wave and elapsed seconds are truncated separately.

Night watch on the same road opens all five families. The script prioritises the named tower alongside Archer and Ember, saves for its final rank, then adds two more towers. These are repeatable examples with the starting hero and 60 renown.

| Path | Rank 3 wave | Seconds to rank 3 | Seconds left | Gate health |
|---|---:|---:|---:|---:|
| Marksman | 3 | 76 | 136 | 12 |
| Volley | 3 | 85 | 133 | 12 |
| Pyre | 3 | 89 | 103 | 12 |
| Siege | 3 | 108 | 108 | 12 |
| Rime | 3 | 93 | 119 | 12 |
| Glacier | 3 | 90 | 132 | 12 |
| Tempest | 3 | 104 | 106 | 12 |
| Conduit | 3 | 97 | 109 | 12 |
| Judgement | 3 | 107 | 98 | 12 |
| Beacon | 3 | 77 | 134 | 11 |

### Tuning notes

Longer waves put too much pressure on the Deep Choir and two delves in the first trial. The second trial let geared Archers clear every standard mission. The final version increases health more gradually on the opening road, trims base health for Heroics and delves, and applies extra growth from wave 3. The second pack starts with the boss, including waves with an odd number of regular foes. Endless vigils cap the regular queue at 24, other roads at 32.

Geared Archers still clear 11 of 12 roads and finish 10 flawlessly. Single-family Ember cannot target Wisps. Firelight, which pairs Ember with Dawn and Storm when unlocked, clears all 12 geared missions. Useful follow-up playtests include the fresh Deep Choir Night watch and Choir Undercroft, each of which had just two winning scripts.

### Fresh waves

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ♥9 → ✗w4 | ✗w4 → ♥12 | ✗w4 | ♥12 | ♥12 | ♥12 | ✗w4 → ♥12 | 4 → 5 |
| 1 | ♥5 → ✗w3 | ✗w5 → ♥2 | ♥12 | ✗w5 → ♥7 | ♥8 → ♥4 | ✗w5 | ♥12 | 4 → 5 |
| 2 | ♥6 → ✗w3 | ✗w5 → ✗w4 | ✗w6 | ♥12 | ✗w6 → ♥10 | ♥12 | ♥12 | 4 |
| 3 | ♥8 → ♥12 | ✗w5 → ✗w4 | ✗w5 → ♥10 | ♥12 → ♥11 | ♥12 → ♥8 | ♥7 → ✗w3 | ✗w5 → ♥10 | 4 → 5 |
| 4 | ✗w6 → ♥10 | ✗w5 → ✗w4 | ♥12 | ✗w6 | ✗w6 → ♥4 | ♥8 → ✗w3 | ♥12 | 3 → 4 |
| 5 | ♥7 → ♥12 | ✗w5 → ✗w3 | ✗w7 | ♥10 → ✗w7 | ✗w7 → ♥10 | ♥12 → ✗w3 | ♥12 → ✗w7 | 4 → 2 |
| 6 | ♥12 | ✗w5 → ✗w4 | ♥12 | ♥12 | ♥8 → ♥12 | ♥12 | ♥9 → ♥11 | 6 |
| 7 | ✗w7 → ♥4 | ✗w5 → ✗w3 | ♥12 | ✗w7 → ♥12 | ♥4 → ♥12 | ♥10 → ♥12 | ♥12 | 4 → 6 |
| 8 | ✗w8 → ♥12 | ✗w5 → ✗w4 | ✗w8 | ♥10 → ♥9 | ✗w8 → ♥12 | ♥12 | ♥12 → ✗w8 | 3 → 4 |
| 9 | ✗w4 → ♥12 | ✗w4 | ♥12 | ♥12 | ✗w7 → ♥10 | ♥12 → ✗w3 | ✗w4 → ♥10 | 3 → 5 |
| 10 | ✗w4 → ♥12 | ✗w4 | ♥12 | ✗w4 → ♥10 | ♥2 → ♥12 | ✗w4 → ✗w3 | ♥12 | 3 → 5 |
| 11 | ♥12 | ✗w5 → ✗w4 | ✗w4 | ♥6 → ♥12 | ✗w7 → ✗w4 | ♥12 → ✗w3 | ✗w4 | 3 → 2 |

### Geared waves

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ♥12 | ♥12 | ✗w4 → ♥12 | ♥12 | ♥12 | ♥12 | ✗w4 → ♥12 | 5 → 7 |
| 1 | ♥8 → ✗w4 | ♥6 | ♥12 | ✗w5 → ♥12 | ♥12 → ♥4 | ✗w5 | ♥12 | 5 |
| 2 | ♥8 | ✗w5 → ✗w4 | ✗w6 | ♥12 | ♥10 → ♥12 | ♥12 | ♥12 | 5 |
| 3 | ♥10 → ♥12 | ✗w5 → ✗w4 | ✗w5 → ♥10 | ♥12 | ♥12 → ♥8 | ♥12 | ♥10 | 5 → 6 |
| 4 | ♥12 | ✗w5 → ✗w4 | ♥12 | ♥11 → ✗w6 | ♥12 → ✗w5 | ♥12 → ♥11 | ♥12 → ♥10 | 6 → 4 |
| 5 | ♥12 | ✗w5 → ✗w4 | ✗w7 | ♥12 → ♥11 | ✗w7 → ♥10 | ♥12 | ♥12 | 4 → 5 |
| 6 | ♥12 | ✗w5 → ✗w4 | ♥12 | ♥12 | ♥10 → ♥12 | ♥12 | ♥12 | 6 |
| 7 | ✗w7 → ♥12 | ✗w5 | ♥12 | ✗w7 → ♥9 | ♥10 → ♥12 | ♥12 | ♥12 | 4 → 6 |
| 8 | ♥12 | ✗w6 → ✗w4 | ✗w8 | ♥12 | ✗w8 → ♥12 | ♥12 | ♥12 → ✗w8 | 4 |
| 9 | ♥12 | ✗w5 → ✗w4 | ♥12 | ♥12 | ♥8 → ♥12 | ♥12 | ♥12 | 6 |
| 10 | ✗w7 → ♥12 | ✗w4 → ✗w5 | ♥12 | ♥12 | ♥8 → ♥12 | ♥12 | ♥12 | 5 → 6 |
| 11 | ♥12 | ✗w5 → ✗w4 | ♥12 → ✗w7 | ♥12 | ✗w6 → ✗w4 | ♥12 | ✗w4 → ♥12 | 4 |

### Heroic waves

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ✗w4 → ✗w3 | ♥5 → ✗w4 | ♥12 | ♥11 → ✗w4 | ♥12 | ♥11 → ♥12 | ♥12 | 6 → 4 |
| 1 | ♥8 → ♥12 | ✗w5 → ✗w3 | ♥12 | ♥10 → ♥12 | ♥12 → ♥8 | ♥12 | ♥12 | 6 |
| 2 | ✗w6 → ♥12 | ✗w5 → ✗w3 | ♥12 | ♥12 → ✗w6 | ✗w6 | ♥12 → ♥2 | ♥11 → ♥12 | 4 |
| 3 | ✗w3 | ✗w5 → ✗w4 | ✗w5 → ♥12 | ♥8 → ✗w4 | ♥12 | ✗w5 → ✗w3 | ✗w5 | 2 |
| 4 | ✗w6 → ♥12 | ✗w3 | ♥12 | ♥5 → ♥8 | ♥12 → ♥6 | ♥12 | ♥12 | 5 → 6 |
| 5 | ✗w7 → ♥12 | ✗w5 → ✗w3 | ✗w7 | ✗w7 → ✗w6 | ✗w6 → ✗w5 | ♥10 → ✗w3 | ♥8 → ♥7 | 2 |
| 6 | ✗w3 | ✗w5 → ✗w4 | ♥12 → ✗w6 | ✗w5 → ♥2 | ♥12 | ♥12 | ♥12 | 4 |
| 7 | ✗w7 → ♥6 | ✗w4 | ♥12 | ✗w7 → ♥12 | ♥8 → ♥12 | ♥12 | ✗w7 | 3 → 5 |
| 8 | ✗w8 → ♥12 | ✗w5 → ✗w3 | ✗w8 | ✗w8 → ♥3 | ✗w6 → ♥2 | ♥12 | ♥9 → ✗w8 | 2 → 4 |
