# Progression design

How Elderwatch keeps a player moving from the first road to the last level. Progression is mostly horizontal: new ways to play, not bigger numbers. Vertical gains (starting gold, sockets, gear stats) are small, and each one opens a choice. One character, the Warden, carries all of it: the gear they wear, the runes they socket and the level they reach.

## Time horizons

| Horizon | Length | What the player is chasing |
|---|---|---|
| Moment | Seconds | Reactions announced on the field, shields breaking, legendary rune abilities firing, Halo hearts restored |
| Wave | 30–60 s | Upgrade paths, a rank 3 ability, the Warden's skill timed for the boss, a loot drop glinting on the road, swapping gear or a rune between waves |
| Watch | 5–12 min | The haul: renown fills the bar, a level may land, gear and runes reveal with their rarity's light and sound |
| Long Watch | 20–25 min at 1× | Forty waves on one land: a first finished path, the Elder rite, four bosses and a record |
| Session | 20–40 min | The next level unlock, a contract, the next road, a first Heroic clear for its epic rune, the third piece of a set |
| Campaign | Days | 15 levels, 8 towers, 24 runes, six gear slots filled with ever-higher item levels, four sets, 12 contracts, 4 reactions and 10 foes in the codex, vigil records |

## Within a watch

Each wave has two packs. Once the first pack enters, the next waits four seconds. Foes already on the road keep moving. The header shows the gold delivery while the field stays clear for aiming. The bar under the enemy count shows arrivals. Split golems can increase the enemy count without pushing the arrival bar backwards.

| Wave | Gold at the break | Gold towards the next wave |
|---|---:|---:|
| 1–2 | 40 | 75 |
| 3 onwards | 25 | 55 |

Kill income still depends on the foe and road. Fortune on the Warden's gear adds to the between-wave payment, and each Tithe adds 40. The final wave has no next-wave payment. Battle gold resets on departure. Auto waits seven seconds between waves, and the player can always call the next wave early. All timings use simulation seconds, so 2× halves the wait.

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

## The Long Watch

The roads are short lessons. The Long Watch is the long game they lead to: forty waves on one land, with the whole arc of a tower inside one sitting. Each land's watch opens when its Pilgrimage is cleared, in the Atlas beside the vigils. Nothing in it changes the roads, delves, Heroic roads or vigils.

| Waves | What marches | What the player gains |
|---|---|---|
| 1–10 | The first road's foes: goblins, wolves, golems, Shades. Waves grow from 12 foes to 22 | Towers, first upgrades, a first finished path |
| 11–20 | Wardens and Wisps join. Champions from wave 16 | The Elder rite opens on wave 15 |
| 21–30 | Menders and Siege Rams join | Elders of other tower types |
| 31–40 | Everything, with two kinds of champion a wave | The last boss |

- **Bosses** march on waves 10, 20, 30 and 40, each tougher than the wave curve alone (×1, ×1.8, ×2.6, ×3.5). Only the last ends the watch at the gate. The first three take 4, 5 and 6 hearts, and a Siege Ram takes 4 instead of the roads' 6, so a watch can be won bloodied.
- **Health** grows by 28% a wave, plus 0.25% times the square and 0.08% times the cube of the wave index, on a base of 0.83 of the first road's. The Abbey's foes carry 69% of that and the Deep Choir's 70%, because two gates and long lanes are harder to cover. The Deep Choir's waves are 87% of the size and its foes walk 30% faster, so its watch fits the same sitting.
- **Haste and Resolve.** Foes walk 2.7% faster each wave, so the last wave moves at twice the pace of the first. After the first boss they also harden: Resolve is the share of every slow, stun and push they shrug off, 0.6% more each wave. The field shows both. The silence of Ascension is not reduced.
- **The bell mends less.** On a road Bellstrike restores 2 hearts with every cast. Over forty waves that is about seventy casts, enough to win a watch on healing alone, so on a Long Watch it restores 1 heart and only with the first cast of each wave.
- **The Bellsong** fills more slowly as the watch goes on, by 1 / (1 + 0.11 × wave). Without the fade the growing waves called Ascension more than once a wave.
- **Loot** rises with the watch. Thornvale's first ten waves drop what its Pilgrimage does; each later land starts one band richer, each ten waves raise the band by one, and bosses from wave 30 drop epic or better. Set armour starts with the second band, so a Warden with one road cleared does not find it on wave 10.

### Champions

From wave 16 one foe in six marches as a champion: 95% more health, 3 more gold, a ring of its colour on the field. A wave fields one kind, named in the preview before it starts; the last ten waves field two. The kinds take turns, and the order slips one place every fourth wave so the same formation meets a different champion each time it comes round. Bosses, rams and golemlings are never champions.

| Champion | Rule | Answer |
|---|---|---|
| Trollblood | Regrows 3% of its health a second | Blight or fire: a burning or blighted Trollblood does not regrow |
| Rimebound | Can't be chilled. Fire deals 30% more | Ember. Frost defences need a second plan |
| Veiled | Hidden like a Shade. A Shade marches Ironbound instead | Dawn, Hawkeye Archers, a Revelation beacon |
| Ironbound | Arrows, bolts, barbs and bells deal half unless they pierce | Bodkin, piercing bolts, fire, frost, lightning and light |

Each asks for an answer the roster already has. They are traits on existing foes, as regrowth, camo and fortification ride on any bloon, so they needed no new models.

### The Elder rite

A finished path is reached by wave 20 at the latest. The Elder rite is what gold is for after that. From wave 15 (and at any time in the training yard), a tower with a rank 3 path can take the rite, one tower of each type:

| Tower | Cost | An Elder gains |
|---|---:|---|
| Frost, Belfry | 600 | 55% more damage, including the burns, burning ground and blight its blows leave; 10% more reach; a 25% faster clock for shots and abilities |
| Archer, Thorn | 650 | The same |
| Ember, Storm, Dawn, Ballista | 700 | The same |

The cost is refunded with the tower when it is sold. An Elder keeps its veteran rank and stars; the rite is not a rank. One Elder of each type means the choice is which tower, not whether.

### The Weak aim

A fifth aim, Weak, picks the foe with the least health and shield left in reach. It finishes wounded foes before a Mender restores them and stops a Trollblood regrowing.

### Rewards

| Outcome | Renown | Ore | Rune |
|---|---:|---:|---|
| First watch held on a land | 45 | 24 | Epic or better |
| Held again | 18 | 12 | Rare or better |
| Fallen | Half the waves held, up to 15 | A quarter, up to 8 | From 20 waves, one watch in two finds a rare or better |

The Atlas keeps the best on each land. A watch that is left or restarted before it ends pays nothing and sets no record, and the app says so before leaving.

### How it was tuned

Every number above is a default in [Core/Tuning.swift](../Core/Tuning.swift). They were searched with `Tools/tune.py` against the lab's Long Watch score on one set of seeds, chosen on a second and reported on a third. In the lab a Warden from the end of the campaign holds a watch about 7 times in 10 with a rounded defence, and one who has only just opened it about 1 time in 6, never on Thornvale: the first watch is a goal to come back to. [The Long Watch sweep](Balance.md#the-long-watch--19-december-2026) has the tables and what they miss.

## Towers and the roster

Five towers are open from the start or early: Archer, Ember and Frost at once, Storm after the first road and Dawn after the second. Three more unlock on the Night watch roads, so each land's hardest standard road pays out a new way to fight:

| Tower | Role | Unlocks after | Paths (rank 3) | Answers |
|---|---|---|---|---|
| Thorn | Damage over time | Thornvale • Night watch | Blight (Withering: blighted deaths spread blight) · Briar (Strangleroot: every 9 s, roots the three strongest) | Menders and Cinders regeneration: blight stops healing. Golems and bosses: stacks ignore armour |
| Ballista | Line damage | Cinder Abbey • Night watch | Piercer (Lance: every 4th bolt triples and knocks back) · Winch (Barrage: every 8 s, 5 bolts in a fan) | Long straight roads and packs in single file. Double damage to Warden shields |
| Belfry | Control and support | The Deep Choir • Night watch | Carillon (Grand Peal: every 12 s, every foe takes 40 and is knocked back) · Knell (Requiem: every 3rd toll stuns) | Fast packs and leaks near the gate. Its toll reaches hidden Shades. Vespers lifts nearby crit chance by 10 points |

Each new tower teaches one rule the first five don't: blight stacks (up to 3; with Virulence, two per hit up to 5) at 6 damage per second per stack and blocks healing; bolts strike every foe on a line out to full reach; tolls push foes back along the road. Knockback has a 1.6 s recovery per foe, undoes at most 60% of the ground gained since the last push and never moves bosses or rams. Stacked Belfries and Frosts can't hold a road indefinitely (rules tests walk a golem to the gate past Grand Peal belfries, and past Knell belfries mixed with Deep Chill frosts).

The battle shop holds five towers. Warden › Towers lists all eight with their role and unlock road, and a tap adds or removes one between waves. Until the player edits it, the roster is the first five towers unlocked. A newly unlocked tower joins automatically while there is room; otherwise the haul says to add it in Warden › Towers. Before five towers are unlocked, the shop fills its spare slots with the next locked towers so the player can see what is coming.

## The Warden and gear

Elderwatch has one main character, the Warden. There is no class, race or heritage to pick; players can only rename her (Mara by default). Nothing about the Warden is locked in: she grows through gear found on the road, and the equipped weapon sets her skill (bell: Bellstrike, bow: Volley, staff: Stillwater). The weapon slot is never empty; a profile without gear falls back to the starter bell.

### Why gear, and what it replaced

The old cast of three heroes asked one question: which skill? Talents then tuned that skill, relics bent one tower family each, and guild training added a little cooldown or gold. They were four menus with one purpose: shaping the defence around the player's taste. Gear folds them into one loop that also gives every wave a chance at a reward:

| Old system | Becomes | Why |
|---|---|---|
| Three heroes, unlocked on roads 1 and 2 | The **weapon** slot. A bell casts Bellstrike, a bow Volley, a staff Stillwater | The skill stays a deliberate choice, but it now drops, upgrades and can be swapped |
| Talents (class talent, discipline and mastery) | **Weapon effects** on epic and legendary weapons | The same 15 modifiers, now found rather than unlocked by level |
| Twelve relics, one or two slots | **Charm effects**. Every charm carries one; the six delve relics are epic charms | Same effects and names, same second slot at level 7 or a delve |
| Guild training (Watchfire, Steward) | The **Focus** and **Fortune** stats | Gold and recharge become things to build for |
| Runes and sockets | **Kept** | Runes reshape one tower family's attack. Gear shapes the whole defence. They answer different questions, and 24 unique finds with sockets remain the long collection |

### Slots

| Slot | Opens | Carries |
|---|---|---|
| Weapon | At once | The skill (bell, bow or staff), stats, and from epic a weapon effect |
| Charm | At once | A charm effect and stats |
| Helm | Level 2 | Stats, and from epic a set |
| Gloves | Level 3 | Stats, and from epic a set |
| Mantle | Level 5 | Stats, and from epic a set |
| Second charm | Level 7 or any delve clear | As the charm |

Slots open one at a time so a new player meets one idea per level. A weapon can be swapped but not removed, so there is always a skill. New saves start with an uncommon Hand Bell and an uncommon Brass Compass.

### Rarity and item level

| Rarity | Colour | Stat lines | Extra | Stat strength | Salvage |
|---|---|---:|---|---:|---:|
| Uncommon | Green | 1 | – | ×1 | 1 ore |
| Rare | Blue | 2 | – | ×1.1 | 3 ore |
| Epic | Violet | 2 | Weapon or charm effect, or a set on armour | ×1.25 | 8 ore |
| Legendary | Orange | 3 | As epic | ×1.4 | 20 ore |

Item level is set by where an item drops: 10 + 5 × band + 2 × land, so 10 in Thornvale's Pilgrimage up to 34 in a Heroic Hollow oath in the Deep Choir. Every stat line scales with item level ÷ 10, so a rare from the Deep Choir beats the same rare from Thornvale, and a later road keeps the bag interesting.

| Band | Where | Legendary | Epic | Rare | Uncommon |
|---:|---|---:|---:|---:|---:|
| 0 | Pilgrimage, vigil waves 1–5 | 0% | 4% | 26% | 70% |
| 1 | Night watch, Heroic Pilgrimage, vigil 6–11 | 1% | 7% | 32% | 60% |
| 2 | Hollow oath, Heroic Night watch, vigil 12–17 | 2% | 11% | 38% | 49% |
| 3 | Delve, Heroic Hollow oath, vigil 18–23 | 3% | 15% | 44% | 38% |
| 4 | Vigil 24 onwards | 5% | 20% | 50% | 25% |

### Stats

Each line names one stat. Its value at item level 10 and uncommon rarity:

| Stat | Effect | Base |
|---|---|---:|
| Might | Every tower deals more damage | +1% |
| Haste | Every tower attacks faster | +1% |
| Reach | Every tower reaches farther | +1% |
| Precision | Critical chance on every attack | +1 point |
| Focus | The skill recharges faster and hits harder (recharge capped at half) | +3% |
| Fortune | Gold between waves | +2 |
| Affinity | One tower family deals more damage (the damage type: arrows, fire, frost, lightning, holy, blight, bolts or tolls) | +3% |

Lines on one item never repeat a stat. A typical late kit of epics at item level 30 gives about +4% per general stat line and +11% per affinity line: enough to feel, too little to replace towers, paths or runes. Foes grow tougher with the loot band of each road (up to +23% health) so that found gear keeps pace rather than running ahead. Gear changes how a defence wins, not whether a bad placement does.

### Effects

**Weapon effects** (epic and legendary weapons, one each):

| Bell • Bellstrike: 30 to every foe, a 2 s stun, restores 2 hearts | Bow • Volley: 100 to the first 4 foes, 200 to bosses | Staff • Stillwater: chill 6 s, freeze 3 s, 90 to foes already chilled |
|---|---|---|
| Resound: double damage, no hearts | Fletching: 65 to every foe instead | Thaw: 90 to every foe, no freeze |
| Bulwark: stun 3.5 s | Quickdraw: recharges 5 s sooner | Deep Cold: towers deal 15% more to chilled foes |
| Tithe: +1 gold per foe struck | Bounty: kills pay 3 more gold | Undertow: pushes foes back |
| Toll of Ages: +150 to bosses | Pinning: stuns targets 1.5 s | Frostbite: Frost chills twice as long |
| Rime Toll: chills for 4 s | Snare: chills targets 4 s | Wellspring: recharges 4 s sooner |

**Charm effects** keep the relic names and effects: Brass Compass, Pitch Ring, Rime Prism, Sun Crown, Gale Feather and Quiet Bell roll on any charm. Sexton’s Lantern, Ossuary Charm, Ashen Censer, Prior’s Brand, Tuning Fork and Choir Shard roll only on epic or legendary charms, and each delve guarantees its two. Damage types change here: Prior’s Brand makes arrows ignore armour and burn, Sexton’s Lantern makes blasts chill.

### Sets

Epic and legendary helms, gloves and mantles belong to one of four sets. Each set leans on a playstyle the towers already support, so a set makes a build better at its own plan rather than better at everything.

| Set | Pieces | Two pieces | Three pieces | Plays with |
|---|---|---|---|---|
| Huntsman’s Garb | Hood, Bracers, Jerkin | Critical strikes deal 175% instead of 150% | Archers and Ballistae gain 5 critical points | Precision, bows, Prior’s Brand, Pinpoint |
| Pyre Regalia | Cowl, Gauntlets, Robe | Burns and blight deal 25% more | Burning foes take 10% more from every tower | Ember, Thorn, Pitch Ring, Thermal Shock |
| Rimeward Plate | Helm, Gauntlets, Cuirass | Chill lasts 30% longer | Chilled foes take 10% more from every tower | Frost, staffs, Rime Prism, Superconduct |
| Bellwarden’s Vestments | Coif, Gloves, Tabard | The skill recharges 2 s sooner | The skill hits 30% harder | Focus, bells, Quiet Bell, Choir Shard |

Three armour slots fit one full set, or two pieces of one set and a third armour piece with better stats. Sets are the main build decision; affinity, effects and runes then specialise it.

### Loot on the road

Every foe can drop gear when it dies. The drop shows on the field as a glint in its rarity's colour, and the HUD counts the watch's finds. Chances per kill: 0.5% for goblins and wolves, 0.8% for Shades and Wisps, 1% for Wardens and Menders, 1.2% for golems, 0.2% for golemlings, 15% for a Siege Ram and 100% for a boss. A typical 10-wave road finds three or four items. Bosses drop rare or better; delve lords, Heroic bosses and vigil bosses from wave 12 drop epic or better. From the second band on, a boss drops an epic armour piece of the set the Warden is closest to finishing, in a slot they lack: [Pacing](../Tests/Pacing.swift) puts the first full set on the sixth win (median and 90th percentile).

Items found are kept even when the gate falls: a failed attempt still moves the Warden forward. The training yard drops nothing. Drops use their own seed per watch, so they never change combat rolls and replaying a road finds different gear. The bag holds 30 items; finds beyond that are salvaged into ore and the haul says so.

### The forge

Ore buys **commissions**: a rare item of the player's choice at their best item level. Armour and weapons cost 30 ore (the weapon in a chosen kind). Charms cost the old relic prices for a chosen non-epic effect (10 to 40 ore). Commissions are the answer to bad luck: drops bring surprises, the forge fills the gap. Salvaging any bag item returns ore.

### Changing gear

Gear changes between waves, like runes and the roster. The Gear page is a character sheet: the armour slots frame the Warden's portrait on the left, the weapon and both charms on the right. Every slot is a square framed in its rarity's colour, with the item level in a corner and a gold dot on set pieces. Empty slots show their shape faintly, and locked slots name their level. Below it, a sheet in four bands reads the gear back as play: **Skill** (spell, effect and the weapon's effect), **Attributes** (each stat, what it does and its total, bonuses in green), **Towers** (each roster tower's damage, time between attacks, range and critical chance with gear, before paths and runes) and **Sets** (pieces worn and which bonuses are active). The tower numbers come from `Profile.sheet`, which uses the battle's own formulas, and a rules test holds the two together.

The Bag page is a grid of 30 framed spaces, with a faint crest in empty spaces. Filters (all, weapons, armour, charms) and a sort (rarity, slot, item level, newest) keep a full bag readable. Tapping a piece compares it line by line with what is worn in that slot. Below the grid sit the materials with their stack counts, and the ore total.

### Materials and reforging

Foes leave their land's material: **Briar Resin** in Thornvale, **Cinder Ash** in Cinder Abbey, **Choir Silver** in the Deep Choir. A watch pays one per 10 kills and three more for a win, on any road type except the training yard, and the haul names the amount. Materials stack without limit and take no bag space.

Materials pay for **reforging**: tap a line on any worn or bag piece and choose a stat it lacks. The new line takes the item's own strength for that stat, so item level and rarity still matter. Each stat belongs to one material: resin for Haste, Reach and Fortune, ash for Might and Precision, silver for Focus and Affinity. A reforge costs 2, 3, 4 or 6 of it, by rarity. An Affinity line names a roster tower, and retuning it to another tower is also a reforge.

Why: drops decide which pieces a player has, but a single bad line used to make a good item useless. Reforging turns that into a choice about the defence (more Reach for a Frost build, Affinity for the lead tower), and it gives each land a reason to be replayed. Every stat has a route, so no stat is dead. Stat values and combat formulas did not change, so Balance needs no new targets. In-battle consumables were left out: they would add another button to every wave and need field work.

### Older saves

Version 3 saves add the gear block. Version 3 saves written before the single Warden also carry a `look` (the old Human, Briarfolk or Riverborn heritage); loading ignores it. A version 1 or 2 profile migrates once:

- Each hero the player had unlocked becomes a rare weapon of that kind at their best item level; the selected one is equipped. A weapon keeps the hero's second class talent as its effect (epic), or, from rank 3, the chosen discipline.
- Every owned relic becomes a charm with the same effect: forged relics as rare charms, delve relics as epic. Worn relics stay worn.
- Runes, sockets, levels, roster, clears, records and contracts carry over unchanged. Guild training is retired; its effect lives on as Focus and Fortune.

## Levels

Renown sets the level. Early levels come quickly (25 renown apart), with up to 75 renown between late levels. Every level unlocks something you can see. The Warden panel shows the bar, the next unlock and the full track.

| Level | Renown | Unlock |
|---|---|---|
| 2 | 25 | Helm slot, rune socket I |
| 3 | 50 | Gloves slot, +5 starting gold |
| 4 | 75 | Heroic roads, +5 starting gold |
| 5 | 100 | Mantle slot, +5 starting gold |
| 6 | 140 | Rune socket II |
| 7 | 185 | Second charm slot |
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
- Each delve clear gives the next of its two epic charms, then a rune 50% of the time. Vigils that hold 10 waves roll once.
- The base roll is 4% legendary (8% from level 8) and 22% epic. The chance to find a rune, its rarity and the choice within its tier use separate draws. A first Heroic clear adds 30 percentage points to the legendary roll. Bad-luck protection guarantees epic or better by find four since the last epic or better and a legendary by find nine since the last legendary, while available. The Runes forecast counts finds, so a replay without a drop leaves it unchanged.
- Runes never duplicate. Drops favour towers you have unlocked. Once all 24 are found, finds become rune dust: 10 ore, or 20 from level 13.

## Estimated watch counts

[Tests/Pacing.swift](../Tests/Pacing.swift) settles 5,000 seeded routes using the game’s reward rules. Each plays nine roads, three delves, nine Heroics, then repeats Heroics in order. All watches win without a flawless bonus. The active route discovers each foe, sees one new reaction per watch for four watches, fields three tower types, sockets the first rune, commissions a charm on wins 2 and 9 if possible, keeps every find and wears a full set once it has one and claims contracts promptly. It assumes 30 kills per win and no time away. The wins-only column counts just settlement renown. This isolates the level curve from contracts and discoveries.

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
| 9 | 8 | 8 | 14 |
| 10 | 11 | 10 | 16 |
| 11 | 13 | 12 | 18 |
| 12 | 15 | 14 | 20 |
| 13 | 18 | 16 | 23 |
| 14 | 21 | 19 | 29 |
| 15 | 31 | 21 | 35 |

The active route earns 180 + 75 + 270 = 525 renown from first wins, 65 from 13 discoveries and 100 from ten contracts. This puts the fifth socket at the last unique clear. The prior 800 threshold left 110 renown after that, or ten more 12-renown Heroic wins. A player who skips the side goals can still face seven wins between the last two levels. The earlier level 8 in the old model partly reflects a bug that paid the delve contract for reaching level 7.

| First rune of tier | Mean before → now | Median before → now | 90th percentile before → now |
|---|---:|---:|---:|
| Epic only | 2.91 → 2.99 | 3 → 3 | 4 → 4 |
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

Each direct target rolls separately, including both Twin String arrows, foes in an Ember blast, Frost pulses, Storm hops and both Tuning Fork targets. Deadshot replaces the roll on every fourth volley with a guaranteed hit for 600% damage. The ordinary multiplier never stacks with it. Attack modifiers such as Thunderhead still affect the basic strike. Additional damage from the Warden's skill, reactions, standalone abilities, ricochets, Radiance splash and hazards has no extra hit or critical roll.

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
| Deep Choir | Silent choir: no Warden skill, Wisps doubled |

The first Heroic win on a road pays 30 renown, 15 ore and a find, epic or better while available. The Atlas marks each road's Heroic entry and whether it is won.

## Contracts

Twelve one-time contracts each pay 10 ore and 10 renown. The new six point at the new systems: discover all four reactions, socket a rune, clear a Heroic road, win five roads flawlessly, hold 15 vigil waves and find a legendary rune. Gear changed two older ones: Guild artisan asks for a commission at the forge, and Curator for a complete set worn at once.

## Feedback

- **Haul screen.** The renown bar fills, then a level-up banner lists what opened, then each find reveals one at a time: uncommon (green) and rare (blue) with a chime, epic (violet, rising triad), legendary (orange, rays, brass call and bell cascade). Reduce Motion skips the reveal delays and springs. Haptics follow the in-game setting.
- **Field.** Each reaction has its own burst and label. Galeheart flies as a spearhead with wind ribbons. Dawnbreaker is a swelling band of light with a screen shake. Phoenix fire rises in two wings. Blizzards and static fields tint their ground. A bronze Warden drops its kite shield when the shield ring breaks. Wisps have swept wings and a diamond core. Menders carry a jade staff with a pale cross. The first upgrade adds a side piece, the second pairs the sides and the third raises a crown. Pieces stand behind the tower, so the roof, flame, crystal, orb or sun that names the family stays visible at every rank. Reaching rank 3 also calls out the ability's name. Mixed builds keep a gem or a second side piece, and the pips record both ranks. [Tower lineup](Preview/TowerRanks.png) shows base towers, then ranks 1–3 of the first and second paths.
- **Navigation.** The Runes tab shows a dot when a free socket fits a rune you own. The Warden tab shows a dot when an open slot is empty and the bag holds an item for it. Quests shows a dot for claimable contracts.
- **Sound.** `Tools/Cues.py` renders the rarity, level-up and reaction cues in pure Python.

## Balance guard

`Tools/check.sh` runs seven scripted builds across every mission in three tables: fresh, geared (runes by stage) and Heroic. Each table must have at least two winning builds on every mission (three when geared), and no build may be flawless everywhere. Each script wears the gear a player would have found by that road. Latest result:

| Table | Winning builds per mission |
|---|---|
| Fresh | 2–5 |
| Geared | 3–6 |
| Heroic | 3–6 |

[Full results](Balance.md#the-wardens-gear--17-december-2026). Geared mono-Archers clear 11 of 12 missions and finish 8 flawlessly. The mixed Firelight script clears all 12 geared missions. These scripts measure specific placements and buying orders.
