# Balance sweep

## The Long Watch • 19 December 2026

The nine roads, three delves, Heroic roads and vigils did not move in this pass: every line `Tools/check.sh` printed before the change is printed again after it (fresh wins by build still 9, 1, 4, 9, 9, 10, 8), and `Tools/same.sh 5fecfb6` finds 108 scripted battles ending in the same state to the bit on the rules before this pass and on these.

The Long Watch was tuned with the lab (`Tools/lab.sh --long`), which plays bots rather than fixed scripts. A bot places by lane coverage with seeded jitter, buys between waves and during them, casts, ascends and takes the Elder rite. Every result below is a scripted outcome, not a human win rate.

| Bot | Plays |
|---|---|
| Bell, Bow, Staff | One rounded defence (Archer, Ember, Frost, Storm, Dawn) with the same plan and the same dice. Only the Warden's weapon differs |
| Economy | Dawn's Tithe first, then a rounded defence, with the bell. A Warden who has only cleared Thornvale's Pilgrimage has no Dawn yet, so there it is a three-tower defence |
| Rush | Two towers, then one path at a time to rank 3, with the bow |
| Splash | Ember, Storm, Ballista and Frost, with the staff |
| Spam | Archers only, up to sixteen, and no upgrade until all sixteen stand. It falls before then |
| Beginner | Any tower in the shop wherever it reaches road, random upgrades, sometimes sitting on gold. It casts and ascends like the rest and carries the bell |

Bell, Bow, Staff and Economy are the rounded bots the win targets are set for. Rush and Splash mark a narrow defence, Spam and Beginner the floor.

Two kits. **Just opened** (`fresh`) is a Warden on the day that land's watch opens: the roads up to its Pilgrimage cleared, the gear the next road expects (uncommon on Thornvale and the Abbey, rare on the Deep Choir) and one rare rune for each road cleared, as far as her sockets go: none on Thornvale, one on the other two. **End of campaign** (`geared`) has all nine roads cleared, an epic kit with a three-piece set and a weapon effect, and legendary runes.

### Score

`--score` reduces a run of watches to nine distances from target, summed. Lower is better.

| Term | Target |
|---|---|
| fresh | Rounded bots win 3 watches in 10 the day it opens |
| geared | Rounded bots win 7 in 10 from the end of the campaign |
| lands | The three lands' end-of-campaign win rates stay close |
| hearts | A winning watch loses four hearts or more along the way, counted before any are mended |
| narrow | Rush and Splash get past the second boss and rarely win |
| novice | A just-opened Beginner falls between wave 16 and wave 30 on every land |
| minutes | A winning watch takes 15 to 25 minutes of combat at 1×, on every land and for both kits |
| wall | On each land and for each kit, no wave before the last takes more than 30% of the hearts lost, among the watches that reached it |
| rite | The first Elder of a winning watch stands between wave 18 and wave 25 |

### Search

The first-guess numbers scored 1.73: every rounded bot won every watch without losing a heart. Four things had to change in the rules before any set of numbers could score well. Each was found by reading the lab's output or by a review, not by the search:

- **Health alone only made waves longer.** A probe counted 54 Ascensions in 40 waves. Late haste, Resolve and the Bellsong fade were added so late waves press the gate.
- **Outcomes were all or nothing.** Every boss took all twelve hearts, as on the roads, and two Siege Rams at six apiece did the same, so a watch was either flawless or over. Bosses before the last now take 4, 5 and 6, and a ram takes 4.
- **Siege waves always met Veiled champions**, because formations repeat every twelve waves and four champions took turns every four. The order now slips a place every fourth wave.
- **The bell's heal won watches on its own.** Bellstrike restores 2 hearts a cast. A review found the Bell bot casting about 70 times a watch and winning after losing 21 to 27 hearts, where the same defence with a bow or staff fell. On a Long Watch it now restores 1 heart, once a wave.

`Tools/tune.py long` searched seventeen numbers with its built-in seeded search (Optuna was not installed). The early searches ran about 130 trials at up to three seeds while the score and the rules were still changing, followed by hand trials on the Abbey and the Deep Choir. Those picked numbers on the same four seeds they were then reported on, and a review showed the reported rates did not hold on other seeds. The last step was redone to keep the three jobs apart:

| Seeds | Used for |
|---|---|
| 0 to 3 | The search: 41 trials from the earlier numbers, six bots, 144 watches a trial. Best score 0.22 against 0.49 for the earlier numbers |
| 100 to 107 | Choosing: the search's best, rounded to plain numbers, against the earlier numbers. 384 watches each |
| 200 to 207 | Reporting: the tables below. Nothing was chosen on these |

On the choosing seeds the new numbers held end-of-campaign wins level across the lands (24, 23 and 25 of 32, against 24, 17 and 23) and left just-opened wins where they were within noise (15 of 96 against 19). Five numbers moved, all slightly: the last boss ×3.7 to ×3.5, the Abbey's health 72% to 69%, the Deep Choir's wave size 75% to 87%, haste 2.5% to 2.7% a wave and the Bellsong fade 0.14 to 0.11.

### Result

`Tools/lab.sh --long --runs 8 --seed-base 200`: 384 watches, no stalled wave, score 0.31 (fresh 0.13, lands 0.11, wall 0.06, the rest under 0.01). Wins are out of 8 watches a cell.

| | Thornvale | Cinder Abbey | Deep Choir | All |
|---|---:|---:|---:|---:|
| Just opened: Bell, Bow, Staff, Economy | 0, 0, 0, 0 | 3, 0, 3, 1 | 6, 0, 3, 0 | 16 of 96 |
| End of campaign: Bell, Bow, Staff, Economy | 8, 6, 8, 5 | 6, 6, 8, 2 | 8, 4, 6, 0 | 67 of 96 |
| Rush, Splash, Spam, Beginner, either kit | 0 | 0 | 0 | 0 of 192 |
| Median wave reached, just opened: Bell, Bow, Staff, Economy | 28, 26, 27, 22 | 33, 30, 36, 37 | 40, 38, 38, 40 | |
| Median wave reached, just opened: Rush, Splash, Beginner, Spam | 27, 20, 16, 12 | 28, 24, 22, 12 | 27, 23, 22, 8 | |
| Minutes of combat at 1× in wins, just opened | no wins | 19.4 | 25.5 | |
| Minutes of combat at 1× in wins, end of campaign | 21.3 | 16.7 | 22.9 | |
| The same with the 7 s rests | 25.9 | 24.0, 21.2 | 30.1, 27.4 | |
| First finished fighting path in wins, wave | 24 | 25, 24 | 26, 25 | |
| First Elder in wins, wave | 22 | 23, 22 | 24, 23 | |
| Share of combat with a finished fighting path | 48% | 52%, 51% | 43%, 46% | |
| Hearts lost and mended in wins, just opened | no wins | 10, 4 | 15, 6 | |
| Hearts lost and mended in wins, end of campaign | 8, 0 | 4, 0 | 7, 0 | |

Where two figures share a cell they are just opened, then end of campaign. A finished fighting path leaves out Dawn's Tithe, which Economy buys by wave 3. The first Elder can come before it because the Dawn that holds Tithe may take the rite.

Against the brief's table:

| Target | Result |
|---|---|
| 40 to 50 waves, a boss on 10 and every 10 | 40 waves, bosses on 10, 20, 30, 40 |
| 15 to 25 minutes | Met from the end of the campaign: 16.7 to 22.9 minutes of combat at 1×. A just-opened Deep Choir win runs 23.8 to 26.4. Less at 2× and 3× |
| First upgrade on wave 2 to 3 | Wave 1: the bots buy a first rank as soon as the opening gold allows. Not changed, since the opening is shared with the roads |
| First specialisation on wave 6 to 10 | Wave 2 to 3 for these bots, which build tall. The path commit is cheap by design on the roads; the Long Watch did not move it |
| First maximum rank on wave 20 to 25 | Wave 24 to 26 for a first finished fighting path, 22 to 24 for a first Elder |
| At least 30% of play at maximum rank | 43 to 52% of combat with a finished fighting path |
| Speeds 1×, 2×, 3× | Added |
| Endless after victory | The endless vigil already exists and is unchanged |

What the tables do not show, and where the targets are missed:

- **A just-opened watch is held 1 time in 6, not 3 in 10, and never on Thornvale.** Thornvale's watch opens after one road, with four towers and no rune socket yet. The rounded bots reach wave 26 to 28 there and fall, 19 of 32 on the siege wave 26 or the wave after. The same numbers give an end-of-campaign Warden 27 of 32. One health curve can't serve both, so Thornvale's watch is a goal to come back to. `march.lands[0]` is the number to lower if human play says a first attempt should be winnable.
- **Early wins still lean on the bell.** Just opened, Bell held 9 of 24, Staff 6, Economy 1 and Bow none; on the choosing seeds 9, 4, 0 and 2. From the end of the campaign the weapons are close (22, 22 and 16 of 24) and winners mend nothing. The bell's one heart a wave matters to a defence that is leaking; the bow's and staff's skills deal fixed damage that the late waves outgrow.
- **For an end-of-campaign Warden the watch is decided in waves 38 and 39.** Those two take 59%, 68% and 57% of the hearts a rounded defence loses on the three lands, so the no-wall target is missed there. Just opened, losses are spread: the worst wave takes 12 to 28%.
- **Land differences this size come and go between seed sets.** End-of-campaign wins by land were 24, 23, 25 of 32 on one unseen set and 27, 22, 18 on the next. With 32 watches a cell, one cell's rate is good to about ±15 points.
- **Economy trails.** It held 7 of 24 from the end of the campaign and none on the Deep Choir, against 16 to 22 for the three weapon bots.
- These are bots. They do not reposition, sell or adapt to the champion a preview names.

### What the lab says about the roads

`Tools/lab.sh --runs 3 --kits fresh,geared` plays the same bots on the nine roads and three delves, and `--paths` audits upgrade paths. Both are reports, not gates; the gates for the roads remain the tables below. Nothing on the roads was changed in response, because every change there has to go back through those tables.

- **Roads are generous to these bots.** Over 288 watches a kit, every rounded bot won every road fresh and geared, Rush 94 and 97%, Beginner 75 and 86%, Spam 8%. Ascension carries the narrow and the random bot, not the rounded ones: with `--no-ascend` the rounded bots still win every fresh road, while Rush falls to 36% and Beginner to 42%. The scripted builds below are tighter because they are fixed build orders, not because they never ascend. Spam falls on wave 5, to the first Shades.
- **Four paths trail.** Each path led a mixed defence and was rushed to rank 3 over 936 watches:

| Tower | Path | Wins | Hearts left | Kills per 100 gold |
|---|---|---:|---:|---:|
| Archer | Marksman, Volley | 97%, 67% | 11.6, 7.5 | 22.4, 19.9 |
| Ember | Pyre, Siege | 96%, 90% | 11.5, 10.8 | 12.2, 13.3 |
| Frost | Rime, Glacier | 93%, 96% | 11.2, 11.5 | 17.4, 11.3 |
| Storm | Tempest, Conduit | 95%, 92% | 11.3, 11.0 | 13.5, 11.7 |
| Dawn | Judgement, Beacon | 100%, 78% | 12.0, 9.4 | 13.4, 4.9 |
| Thorn | Blight, Briar | 73%, 90% | 8.3, 10.0 | 4.0, 4.9 |
| Ballista | Piercer, Winch | 98%, 100% | 11.7, 12.0 | 18.6, 20.6 |
| Belfry | Carillon, Knell | 53%, 67% | 5.8, 7.9 | 8.6, 9.5 |

  Volley trails Marksman by 31 points, and both Belfry paths and Thorn's Blight sit well under the rest when asked to lead. Beacon, Carillon and Tithe-style paths are support, so a low kill count is expected of them; the win rates are the signal. These are the first candidates for a road pass.

## High ground removed • 17 December 2026

With the rises gone, the placement AI builds in new spots. Beacon became flawless on every Heroic road, which breaks the dominance guard. Tithe now pays 40 between waves instead of 45; Beacon drops a life on one Heroic road again (flawless 9 → 8) and every other table is unchanged. Trials that cut Dawn damage to 30 or 31, Inspire to 13% or 14%, Tithe to 35, or Revelation's range bonus did not clear the guard.

RunPacing's Night watch script built its first tower on Thornvale's old rise at (376, 544). Without the 15% the Ballista rush lost outright on wave 4, even with 40 damage or 400 range. The script now builds at (640, 560) beside the shared road, where all eighteen rushes win. Ballista stats are unchanged.

## Damage on impact • 17 December 2026

Arrows, thorns, Ballista bolts, Ember shells, Arrowstorm and Meteor now hurt when they land, not when they are loosed: 0.06 to 0.4 seconds later. Two rules keep that from wasting shots. A tower passes over a foe that blows already in the air will kill, counting its shield, unless no one else is in reach. Lobbed shells and spells aim where their target will be when they land.

Wins against the previous sweep (Archers, Embers, Frost+Storm, Marksmen, Siege, Beacon, Tempest):

| Table | Before | Now |
|---|---|---|
| Fresh | 9, 1, 3, 9, 9, 10, 9 | 8, 2, 3, 9, 9, 11, 8 |
| Geared | 11, 2, 5, 11, 12, 11, 10 | 11, 2, 5, 11, 11, 11, 10 |
| Heroic | 4, 0, 6, 5, 7, 9, 8 | 4, 0, 6, 4, 7, 9, 7 |
| New towers, fresh | 5, 5, 4, 0, 1, 0 | 5, 5, 4, 0, 2, 0 |
| New towers, geared | 6, 7, 6, 5, 2, 0 | 5, 7, 5, 5, 2, 0 |

Every route minimum still holds, and Firelight still wins all 12 geared missions. Random builds win road 6 41 times in 60 (was 40) and road 8 11 times (was 13). The road 8 floor drops from 12 to 10: the last road is slightly harder now that blows take time to land.

## The Warden's gear • 17 December 2026

Heroes, talents and relics became one Warden in found gear (see [Progression](Progression.md#the-warden-and-gear)). The scripts keep their placements; each now wears the kit a player would have by that road. Fresh runs wear the starter kit on the first road, uncommon finds on the other Pilgrimages and rares from the Night watches, in every slot their level opens. Geared runs wear one rarity better (rare, then epic), with a set matched to the build and the weapon effect it wants: Archers and Marksmen hunt in Huntsman's Garb, Embers and Siege in Pyre Regalia, Beacon in Bellwarden's Vestments, Frost and Tempest in Rimeward Plate. Heroic runs wear the epic kit.

Tuning, in order:

1. With the designed stat values (+1.5% Might, Haste and Reach per line, +4% Affinity) geared scripts swept too many missions and broke the flawless guard. Might, Haste and Reach fell to +1% per line and Affinity to +3%; Precision (+1 point), Focus (+3%) and Fortune (+2 gold) are unchanged.
2. Gear is now expected, so foe health grows with the loot band each road drops: ×1 on the first road, then ×(1 + 0.13 × 0.5, 1, 1.5, 1.75) for bands 0–3 and up. 0.13 meets every guard; 0.14 made Beacon flawless on every Heroic road.
3. Set bonuses were cut where one script swept a table: Huntsman's two pieces raise critical damage to 175% (was 200%), the full set adds 5 critical points to Archers and Ballistae (was 10% damage). Pyre's full set gives +10% to burning foes (was 15%). Bellwarden recharges 2 s sooner (was 3 s) and hits 30% harder (was 40%) and no longer restores a heart.
4. [RunPacing](../Tests/RunPacing.swift) dresses its Night watch rushes in the rare kit too; in the starter kit the Storm and Ballista rushes lost.

### Fresh

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ♥12 | ✗w8 | ✗w8 | ♥12 | ♥12 | ✗w8 | ♥12 | 4 |
| 1 | ✗w4 | ♥4 | ♥12 | ♥12 | ♥10 | ✗w5 | ♥12 | 5 |
| 2 | ♥2 | ✗w5 | ✗w10 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| 3 | ♥12 | ✗w5 | ✗w10 | ♥12 | ♥12 | ♥12 | ♥11 | 5 |
| 4 | ♥12 | ✗w5 | ♥12 | ✗w11 | ♥12 | ♥12 | ✗w11 | 4 |
| 5 | ♥12 | ✗w5 | ✗w12 | ✗w12 | ✗w12 | ♥12 | ✗w12 | 2 |
| 6 | ♥10 | ✗w5 | ✗w12 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| 7 | ✗w13 | ✗w5 | ♥12 | ♥10 | ♥12 | ♥8 | ♥12 | 5 |
| 8 | ✗w14 | ✗w5 | ✗w14 | ♥12 | ✗w14 | ♥12 | ✗w14 | 2 |
| 9 | ♥12 | ✗w5 | ✗w6 | ♥12 | ♥8 | ♥12 | ♥12 | 5 |
| 10 | ♥12 | ✗w5 | ✗w12 | ✗w12 | ♥12 | ♥12 | ♥12 | 4 |
| 11 | ♥12 | ✗w5 | ✗w6 | ♥12 | ✗w6 | ♥12 | ♥12 | 4 |
| wins | 9 | 1 | 3 | 9 | 9 | 10 | 9 |  |
| flawless | 7 | 0 | 3 | 8 | 7 | 9 | 8 |  |

### Geared

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ♥12 | ♥2 | ✗w8 | ♥12 | ♥12 | ♥8 | ♥12 | 6 |
| 1 | ♥8 | ♥6 | ♥12 | ♥12 | ♥12 | ✗w8 | ♥10 | 6 |
| 2 | ♥7 | ✗w5 | ✗w10 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| 3 | ♥12 | ✗w5 | ✗w10 | ♥12 | ♥12 | ♥12 | ♥11 | 5 |
| 4 | ♥12 | ✗w5 | ✗w11 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| 5 | ♥12 | ✗w5 | ✗w12 | ♥12 | ♥12 | ♥12 | ✗w12 | 4 |
| 6 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥12 | ♥12 | ♥12 | 6 |
| 7 | ♥10 | ✗w5 | ♥12 | ♥11 | ♥12 | ♥12 | ♥12 | 6 |
| 8 | ✗w14 | ✗w5 | ✗w14 | ♥12 | ♥12 | ♥12 | ✗w14 | 3 |
| 9 | ♥12 | ✗w5 | ♥11 | ♥12 | ♥12 | ♥12 | ♥12 | 6 |
| 10 | ♥12 | ✗w5 | ♥12 | ✗w12 | ♥12 | ♥12 | ♥12 | 5 |
| 11 | ♥12 | ✗w5 | ✗w12 | ♥12 | ♥10 | ♥12 | ♥12 | 5 |
| wins | 11 | 2 | 5 | 11 | 12 | 11 | 10 |  |
| flawless | 8 | 0 | 4 | 10 | 11 | 10 | 8 |  |

### Heroic

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ✗w4 | ✗w5 | ♥12 | ✗w4 | ♥12 | ♥12 | ♥12 | 4 |
| 1 | ♥12 | ✗w5 | ♥12 | ♥8 | ♥12 | ♥12 | ♥12 | 6 |
| 2 | ♥12 | ✗w4 | ✗w10 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| 3 | ✗w4 | ✗w5 | ♥12 | ✗w4 | ♥12 | ♥12 | ♥12 | 4 |
| 4 | ♥12 | ✗w4 | ♥12 | ✗w11 | ♥12 | ♥12 | ♥10 | 5 |
| 5 | ♥12 | ✗w4 | ✗w12 | ♥12 | ♥8 | ♥12 | ✗w12 | 4 |
| 6 | ✗w4 | ✗w5 | ♥12 | ♥6 | ♥12 | ♥12 | ♥12 | 5 |
| 7 | ✗w13 | ✗w4 | ♥12 | ✗w13 | ✗w13 | ♥12 | ♥12 | 3 |
| 8 | ✗w14 | ✗w4 | ✗w14 | ♥12 | ✗w14 | ♥10 | ♥12 | 3 |
| wins | 4 | 0 | 6 | 5 | 7 | 9 | 8 |  |
| flawless | 4 | 0 | 6 | 3 | 6 | 8 | 7 |  |

The Ember-led Firelight script still wins all 12 geared missions. The newer-tower scripts win 5, 5, 4, 0, 1 and 0 fresh missions and 6, 7, 6, 5, 2 and 0 geared. Random builds win road 6 40 times in 60 and road 8 13 times. Margins are thin in places: Beacon finishes 8 of 9 Heroic roads flawlessly.

## Formations and longer roads • 17 December 2026

Roads now run 8–14 waves (delves 12) with named formations and the Siege Ram, so every earlier table below describes a different game. Same seven scripts, placement search and notation: ♥ gives gate health at victory, ✗w the wave lost. Mission IDs 0–2 are Pilgrimage, 3–5 Night watch, 6–8 Hollow oath and 9–11 delves.

Tuning, in order:

1. With the old linear health curve, longer roads let every build snowball: Siege won all 12 missions in two tables and Geared Archers won all 12. A sweep over the square term (0.01–0.03) found 0.013 (0.008 on the first road) as the only value meeting every route minimum.
2. Siege still won every fresh mission. Concussion's area stun drops from 0.5 to 0.35 seconds, which ended that, and rams resist it. A new check fails the sweep if any build wins every fresh mission.
3. Frost+Storm won 2 fresh missions. Overcharge rises from +40% to +60% damage: 3 fresh, 7 Heroic.
4. The first road's Shade wave wiped a defence without detection in one wave. It now mixes one Shade in eight among goblins, so it costs that defence 8 hearts, which is a warning it can survive.

5. A second pass played 240 random builds (two to four tower types, random paths and hero) over missions 6, 7, 8 and 10, fresh and geared. 36 of those 1,920 runs never ended: Knell bells pushed slowed foes back farther than they could walk while Menders healed them. A push now undoes at most 60% of the ground gained since the last one, and Overload's push follows the same limits. The same 1,920 runs then all ended.
6. The same pass compared each tower's two paths in identical decks (60 decks on missions 7 and 8, fresh). Four were lopsided, so their weaker side was raised:

| Tower | Weaker path | Win rate before → after | Stronger path after | Change |
|---|---|---|---|---|
| Archer | Volley | 39% → 49% | Marksman 73% | Arrowstorm 45 → 60 |
| Storm | Tempest | 41% → 50% | Conduit 61% | Thunderhead ×2 → ×3, Overcharge +60% → +50% |
| Dawn | Beacon | 32% → 39% | Judgement 72% | Tithe +30 → +45 |
| Thorn | Blight | 16% → 30% | Briar 55% | Virulence adds 2 stacks, Rot +15% → +30%, Withering spreads full blight within 130 |

7. Roads 1–4 repeated a formation back to back where a later foe was not unlocked yet. Wolves now stand in for Wisps on roads 1 and 2, and Shades replace the first of two columns on roads 2–4. Packs were tried there first, but goblins pay less than golems, and the Piercer opening then lost to the Night watch boss.

Larger raises were rejected: they let Siege win every fresh mission or made Beacon flawless on every Heroic road. Marksman, Judgement and Briar are still the safer picks on the last roads. Known limit: fourteen Skewer Ballistas can pin a foe forever if it can't be killed. No random build did this, because their bolts kill real foes.

The tables below are from after both passes.

Solo Ember still loses at the first Shade wave on every road, by design: blasts need visible targets to aim at. Solo Thorn, Ballista and Belfry stay below the Archer as before. The Ember-led Firelight script wins all 12 geared missions.

### Fresh

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ♥12 | ✗w8 | ✗w8 | ♥12 | ♥12 | ✗w8 | ♥12 | 4 |
| 1 | ♥2 | ♥4 | ♥12 | ♥12 | ♥12 | ✗w5 | ♥12 | 6 |
| 2 | ✗w4 | ✗w5 | ✗w10 | ♥12 | ♥12 | ♥12 | ♥12 | 4 |
| 3 | ♥12 | ✗w5 | ♥7 | ♥12 | ♥12 | ♥12 | ♥12 | 6 |
| 4 | ♥12 | ✗w5 | ♥12 | ♥9 | ♥10 | ♥12 | ✗w11 | 5 |
| 5 | ♥12 | ✗w5 | ✗w12 | ♥4 | ♥10 | ♥12 | ✗w12 | 4 |
| 6 | ♥8 | ✗w5 | ♥6 | ♥12 | ♥12 | ♥12 | ♥12 | 6 |
| 7 | ✗w13 | ✗w5 | ♥12 | ✗w13 | ♥12 | ♥12 | ♥12 | 4 |
| 8 | ✗w14 | ✗w5 | ✗w14 | ♥4 | ✗w14 | ♥12 | ✗w14 | 2 |
| 9 | ♥12 | ✗w5 | ✗w12 | ♥12 | ♥10 | ♥12 | ♥12 | 5 |
| 10 | ♥10 | ✗w5 | ✗w12 | ✗w6 | ♥12 | ♥12 | ♥12 | 4 |
| 11 | ♥12 | ✗w5 | ✗w6 | ♥12 | ♥10 | ♥12 | ♥12 | 5 |
| wins | 9 | 1 | 5 | 10 | 11 | 10 | 9 |  |
| flawless | 6 | 0 | 3 | 7 | 7 | 10 | 9 |  |

### Geared

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ♥12 | ✗w8 | ✗w8 | ♥12 | ♥12 | ✗w8 | ♥12 | 4 |
| 1 | ♥9 | ♥4 | ♥12 | ♥12 | ♥12 | ✗w5 | ♥12 | 6 |
| 2 | ♥6 | ✗w5 | ✗w10 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| 3 | ♥12 | ✗w5 | ✗w10 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| 4 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥12 | ♥12 | ♥12 | 6 |
| 5 | ♥12 | ✗w5 | ✗w12 | ♥12 | ♥8 | ♥12 | ♥12 | 5 |
| 6 | ♥12 | ✗w5 | ♥10 | ♥12 | ♥12 | ♥12 | ♥12 | 6 |
| 7 | ✗w13 | ✗w5 | ♥12 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| 8 | ✗w14 | ✗w5 | ✗w14 | ♥6 | ♥12 | ♥12 | ✗w14 | 3 |
| 9 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥12 | ♥12 | ♥12 | 6 |
| 10 | ♥11 | ✗w5 | ♥12 | ✗w6 | ♥12 | ♥12 | ♥12 | 5 |
| 11 | ♥12 | ✗w5 | ✗w12 | ♥12 | ♥12 | ♥12 | ♥12 | 5 |
| wins | 10 | 1 | 6 | 11 | 12 | 10 | 11 |  |
| flawless | 7 | 0 | 5 | 10 | 11 | 10 | 11 |  |

### Heroic

| Mission | Archers | Embers | Frost+Storm | Marksmen | Siege | Beacon | Tempest | Routes |
|---|---|---|---|---|---|---|---|---|
| 0 | ✗w4 | ✗w5 | ♥12 | ♥4 | ♥12 | ♥12 | ♥12 | 5 |
| 1 | ♥12 | ✗w5 | ♥12 | ♥12 | ♥12 | ♥12 | ♥12 | 6 |
| 2 | ♥12 | ✗w4 | ♥12 | ♥7 | ✗w10 | ♥12 | ♥12 | 5 |
| 3 | ✗w4 | ✗w5 | ♥10 | ✗w4 | ♥12 | ♥12 | ♥12 | 4 |
| 4 | ♥12 | ✗w4 | ✗w11 | ✗w11 | ♥12 | ♥12 | ♥12 | 4 |
| 5 | ♥12 | ✗w4 | ✗w12 | ✗w12 | ✗w7 | ♥12 | ♥8 | 3 |
| 6 | ✗w2 | ✗w5 | ♥12 | ♥8 | ♥12 | ♥12 | ♥12 | 5 |
| 7 | ✗w13 | ✗w4 | ♥12 | ♥12 | ♥12 | ✗w13 | ♥12 | 4 |
| 8 | ✗w14 | ✗w4 | ✗w14 | ♥3 | ✗w14 | ♥12 | ✗w14 | 2 |
| wins | 4 | 0 | 6 | 6 | 6 | 8 | 8 |  |
| flawless | 4 | 0 | 5 | 2 | 6 | 8 | 7 |  |

### Placement

On every road, the best legal spot covers 2.4–4.4 times more lane than the median spot within reach of the road (Archer 2.7–3.2×, Frost and Belfry up to 4.4×). Bends and crossings stay worth more than a rank, as the study recommends, so the maps did not change.

### Simulation cost

[Bench](../Tests/Bench.swift): 16 ranked towers of every kind against 130 tough foes cost 0.14 ms per 30 Hz step on average and 1.7–2.0 ms at worst on the build server's Xeon. Device numbers are still needed.

## Earlier sweeps • 16 December 2026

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

## Thorn, Ballista and Belfry • 17 December 2026

[Balance.swift](../Tests/Balance.swift) adds six builds that use the new towers on missions 4–11. A cell shows – until every tower in the deck is unlocked: Thorn after mission 3, Ballista after 4 and Belfry after 5. The original seven builds and the Firelight check are unchanged by this pass.

| Build | Deck | Lead path |
|---|---|---|
| Thornwood | Thorn, Archer, Thorn, Frost | Thorn Blight |
| Rampart | Ballista, Archer, Ballista, Ember | Ballista Piercer |
| Carillon | Archer, Belfry, Archer, Storm | Belfry Knell |
| Thorns, Ballistae, Bells | four of one tower | – |

### Fresh

| Mission | Thornwood | Rampart | Carillon | Thorns | Ballistae | Bells |
|---|---|---|---|---|---|---|
| 4 | ♥8 | – | – | ✗w5 | – | – |
| 5 | ✗w6 | ♥8 | – | ✗w3 | ✗w5 | – |
| 6 | ♥8 | ♥12 | ♥12 | ✗w5 | ♥4 | ✗w3 |
| 7 | ♥10 | ♥10 | ✗w7 | ✗w5 | ♥8 | ✗w2 |
| 8 | ✗w7 | ♥10 | ♥12 | ✗w3 | ✗w5 | ✗w3 |
| 9 | ♥12 | ♥10 | ♥12 | ✗w5 | ✗w6 | ✗w2 |
| 10 | ✗w6 | ♥8 | ✗w7 | ✗w5 | ♥6 | ✗w2 |
| 11 | ✗w6 | ✗w4 | ♥12 | ✗w5 | ✗w6 | ✗w3 |
| wins | 4 | 6 | 4 | 0 | 3 | 0 |

### Geared

| Mission | Thornwood | Rampart | Carillon | Thorns | Ballistae | Bells |
|---|---|---|---|---|---|---|
| 4 | ♥6 | – | – | ✗w6 | – | – |
| 5 | ✗w6 | ♥8 | – | ✗w5 | ✗w5 | – |
| 6 | ♥12 | ♥12 | ♥12 | ♥12 | ♥10 | ✗w4 |
| 7 | ♥12 | ♥12 | ♥12 | ♥7 | ♥6 | ✗w2 |
| 8 | ♥12 | ♥8 | ♥12 | ♥10 | ✗w6 | ✗w3 |
| 9 | ♥12 | ♥12 | ♥12 | ♥12 | ✗w6 | ✗w2 |
| 10 | ♥12 | ♥12 | ♥12 | ♥12 | ♥10 | ✗w2 |
| 11 | ✗w7 | ♥10 | ♥12 | ♥10 | ✗w6 | ✗w4 |
| wins | 6 | 7 | 6 | 6 | 3 | 0 |

The suite now fails if a mixed build drops below 3 fresh or 5 geared wins, if four Thorns or four Ballistae beat 3 fresh or 6 geared wins (no stronger than the generalist Archer build), or if Belfries alone win anything. The Belfry is a support tower by design.

Open question: geared Carillon is flawless on all six roads it can reach. The original seven builds are held to "never flawless everywhere", and this build would fail that rule. It needs play-testing before the Belfry's support numbers come down further.

Tuning on the way: the first pass had Carillon at 0 fresh wins and Bells failing on wave 1. Belfry: cost 65 → 60, delay 3.0 → 2.5 s, damage 8 → 12, knockback 28 → 32. Thorn: cost 60 → 55, delay 0.9 → 0.85 s, damage 5 → 6, blight 5 → 6 per second per stack. Ballista: cost 80 → 75, damage 34 → 36, delay 2.2 → 1.8 s, the last step after the run-pacing replay lost Thornvale's Night watch with a Piercer rush. Heavy Clapper gained +6 damage. Dirge's slow fell from 30% to 25%. Carillon also now leads with Archers and takes Knell, because a Belfry-first opening had no damage.

An early version let stacked knockback hold foes indefinitely, which stalled the simulator. Knockback then gained a 1.6 s recovery per foe, and each simulated wave fails if it runs past ten minutes.

[Run pacing](../Tests/RunPacing.swift) replays all six new paths on Thornvale's Night watch. Each reaches rank 3 on wave 3. Knell, which spends everything on control, reaches rank 3 with all 12 hearts but loses the road to its boss. Bosses ignore knockback, so a lone Belfry rush can't carry, and the replay checks Belfry pacing only.
