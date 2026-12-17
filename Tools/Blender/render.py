# blender -b --factory-startup -P Tools/Blender/render.py -- <towers|foes|heroes> <name> <out dir> [cells]
# Renders raw RGBA frames at twice sprite size. Tools/art.py outlines, downsamples and packs them.
import importlib
import os
import sys

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
import kit  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:]
group, name, out = args[0], args[1], args[2]
os.makedirs(out, exist_ok=True)
module = importlib.import_module(f"{group}.{name}")

if group == "towers":
    # Same order as Fort.rankPairs in Core/Arsenal.swift: the sheet's cells from the top left.
    pairs = [(0, 0), (1, 0), (2, 0), (3, 0), (1, 1), (0, 1), (0, 2), (0, 3), (2, 1), (3, 1), (1, 2), (1, 3)]
    cells = [int(c) for c in args[3].split(",")] if len(args) > 3 else range(len(pairs))
    kit.stage(192, 224, 3.3, 40)
    for cell in cells:
        kit.clear(getattr(module, "SHADOW", 1.3))
        module.build(*pairs[cell])
        kit.render(os.path.join(out, f"{name}-{cell:02d}.png"))
else:
    # Foes and heroes: module.FRAMES poses, each rendered by module.build(frame).
    w, h, units, ground = module.FRAME
    kit.stage(w, h, units, ground)
    frames = [int(c) for c in args[3].split(",")] if len(args) > 3 else range(module.FRAMES)
    for f in frames:
        kit.clear(getattr(module, "SHADOW", 0.6))
        module.build(f)
        kit.render(os.path.join(out, f"{name}-{f:02d}.png"))
