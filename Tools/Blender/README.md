# Blender sprites

Every tower, foe, hero, projectile and battlefield is a low-poly model built in code and rendered with Cycles (Blender 5.2; OptiX when a GPU is present, otherwise the CPU). [Docs/ArtDirection.md](../../Docs/ArtDirection.md) holds the rules and constants.

- `kit.py`: the shared palette, procedural surfaces, chamfered primitives, detail helpers, camera and light.
- `render.py`: the driver. `towers/`, `foes/`, `heroes/` and `shots/` hold one module per subject; `lands/` bakes the three battlefields.
- `Tools/art.py` renders, outlines, downsamples and packs everything into `Game/Art` (`towers`, `foes`, `heroes`, `lands`, `review`). `Tools/fx.py` does the projectiles and effect textures.

The Siege Ram is `foes/ram.py`: an 8-frame strip whose last four frames are the cracked shell, swapped in at half health like the Warden's broken shield.
