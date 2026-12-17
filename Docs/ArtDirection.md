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

## Palette roles

Stone footings `stone` and `stone_dark`. Timber `timber`, `timber_dark` and `plank`. Metal `iron`, `brass` and `gold`. The family signature colour goes on the roof: Archer green, Ember red, Frost blue with ice, Storm violet, Dawn ivory and gold, Thorn moss, Ballista slate and oak, Belfry slate with a bronze bell.
