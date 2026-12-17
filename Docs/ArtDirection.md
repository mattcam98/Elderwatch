# Elderwatch art direction

One low-poly fantasy world: chunky bevelled forms, flat-shaded facets, one warm key light, cool sky fill, a thin ink outline. Towers, foes, heroes and the painted terrain share the palette and the light. This follows page 8 of the Bloons TD design study: the battlefield must explain the rules at a glance, in a crowded fight, at phone size, with effects turned down.

## Rules

| Layer | Direction | Check |
|---|---|---|
| Tower family | Every rank keeps the family's footing, body and roof. The roof or crown is the family signature. | Squint: is the family obvious from the silhouette alone? |
| Path (specialisation) | Each path changes the weapon profile: a long braced bow versus a fan of short launchers. Hue is only a second cue: path A uses brass and red cloth, path B uses iron and blue cloth. | In greyscale, can you tell A3 from B3? |
| Rank | Rank 1 adds a side piece. Rank 2 adds a structural piece (mast, brace, turret head). Rank 3 changes the top silhouette (a second stage, a great weapon, a crown). | At phone size, is rank 3 obvious without tapping? |
| Threat | Distinct gait, outline and visible armour state. Walk cycles carry the identity. | Can a runner be tracked through an explosion? |
| Effects | A brief bright impact and a quick fade. Few persistent glows. | With effects reduced, does armour breaking still read? |
| Ground | Broad planes of moss, stone and earth. Small facets stay off the lane. | Squint: are the route and exits obvious? |

## Technical constants

All renders come from [Tools/Blender](../Tools/Blender) through `python Tools/art.py` (Blender 5.2, Cycles with OptiX, then Pillow).

- Camera: orthographic, 32° above the horizon, looking north (+Y). Front faces point to −Y.
- Key light: sun from the left, slightly front, high (`kit.LIGHT`), warm (1, 0.93, 0.82), 7° soft shadow. A cool rim sun from behind right. Sky fill (0.42, 0.47, 0.58) at 0.55.
- Contact shadow: a shadow catcher that receives sky occlusion only, so long key shadows never leave the cell. The game adds its own soft offset shadow.
- Colour: Standard view transform, so palette hexes in `kit.PALETTE` land close to their sRGB values. Emissive accents come from `kit.GLOW`.
- Materials: matte (roughness 0.82), metals 0.55 metallic. Flat shading and a one-segment chamfer on every part.
- Outline: ink `#1B1622`, 3 px at render scale (1.5 px in game), around solid geometry only.
- Towers: 192 × 224 cells, ground point 40 px up, 3.3 world units across. A footprint is about 1.85 units. Keep models under 3.7 units tall so rank 3 stays inside the cell. Sheet order matches `Fort.rankPairs`.
- Foes: square frames, ground at 12% of the height, facing +X (right) and turned 25° towards the camera. The field mirrors them for leftward lanes.
- Render at 2× and downsample in premultiplied space.
- Foe strips: `walk-<name>.png`, square frames left to right, one continuous phase so the last frame loops into the first. Field plays the whole cycle in the time it takes to walk half a body width. The Warden has 8 frames: 0–3 shield intact, 4–7 broken.
- Lands: Tools/Blender/lands/land.py bakes 1086 × 1448 from `.art/maps.json`, with the camera tilted 30° from vertical and ground stretched so map points land on their pixels. Art.py adds portal-coloured entry fog, a per-land vignette and a warm-to-cool grade, then saves JPEG quality 90. Props live in `lands/props.py`: tall ones only where building is already blocked (obstacles, edges, banks, rims), flat decals on open ground.
- Portals: a clean floating oval of light with no border, drawn from `fx-portal` (rim and deep heart) and `fx-swirl` in Field, 84 × 110 points, hovering at the first point of each road where all of it shows. Light pools on the road beneath and a few sparks rise off the rim. A road that enters from a side sees it turned, at 45% width. `python Tools/art.py portals` writes the review composites.

## Combat effects

`python Tools/fx.py` renders the projectiles in Blender (`Tools/Blender/shots/shots.py`) and draws the effect textures. `python Tools/fx.py review` writes a tinted contact sheet and a combat composite to `.art/review`.

- Projectiles (`shot-*.png`) are solid models with the tower light and a 1 px ink line, pointing right: arrow, volley arrow, ballista bolt, lance, molten ember, mortar shell, thorn barb and meteor. Shape carries the tower and path; a short trail in the path colour is the secondary cue.
- Effect textures (`fx-*.png`) are greyscale with alpha. `Field.glow` hard-lights them over the effect colour (mid-grey becomes the colour, light grey goes white-hot, dark grey deepens), so one texture serves every colour. Shapes: mote, ring, frost, rune, pillar, beam, shard, spark and puff.
- Chill ice (`chill.png`, `python Tools/fx.py chill`) is a solid render, not a tinted texture: three frames from `Tools/Blender/foes/chill.py`, outlined like the foes, with a few glints on the brightest facets. Tier 1 is frost plates and needles at the feet, tier 2 adds knee-high crystal clusters, tier 3 adds an ice collar and tall shards splayed at the flanks. Everything sits in front of the feet or out to the sides, so the foe's body and armour stay readable. Field shows the tier of the strongest Frost rank behind the chill (rank 0–1 → 1, 2 → 2, 3 → 3; gear and blizzard chills show tier 1), scaled to the foe's width, with no animation. `.art/review/chill-<land>.png` shows every foe plain and at each tier.
- Impacts are brief: a spark peaks within 0.08 s and is gone by 0.16 s, and rings fade within about 0.3 s. Fire and blight leave two puffs of smoke or spores that rise and thin out over 0.65 s. Lightning is built from beam sprites, not shape nodes. Reduced motion keeps only the flashes.

## Known kit limits

- `stone*`, `slate` and `ember_rock` get masonry courses and `violet` and `plum` a crystal pattern. Creatures use their own tones (`foes/walkrig.tone`, `foes/stride.plain`) so they do not look like brick walls or cracked glass.
- `arc` and `heal` glows at full strength blow out on anything larger than a few pixels; foes use softer local glows.
- Weak cells to revisit: Frost B3's glacier crown reads as a cloud, Ember B1's mortar is small, the Belfry's base bell is dark inside its arch at phone size, and the Golem's near fist hides its legs.

## Palette roles

Stone footings `stone` and `stone_dark`. Timber `timber`, `timber_dark` and `plank`. Metal `iron`, `brass` and `gold`. The family signature colour goes on the roof: Archer green, Ember red, Frost blue with ice, Storm violet, Dawn ivory and gold, Thorn moss, Ballista slate and oak, Belfry slate with a bronze bell.
