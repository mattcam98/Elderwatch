# blender -b -P Tools/Blender/ram.py -- <out dir>
# Renders the Siege Ram foe, intact and cracked, to match the painted foe sprites.
# Crop both with one box (see Tools/Blender/README.md) so the texture swap doesn't shift.
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *

out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."


def ram(cracked):
    wood = mat("wood", (0.42, 0.24, 0.12), rough=0.85)
    plank = mat("plank", (0.55, 0.33, 0.16), rough=0.85)
    iron = mat("iron", (0.30, 0.30, 0.34), rough=0.45, metal=0.8)
    roof = mat("hide", (0.50, 0.17, 0.12), rough=0.9)
    ember = mat("ember", (1.0, 0.62, 0.2), glow=12)
    tilt = 0.12 if cracked else 0
    # Chassis and four solid wheels.
    box("bed", (2.6, 1.3, 0.28), (0, 0, 0.72), wood, bevel=0.04)
    for x in (-0.85, 0.85):
        for y in (-0.72, 0.72):
            w = cyl("wheel", 0.42, 0.18, (x, y, 0.48), plank, verts=10, rot=(math.pi / 2, 0, 0))
            cyl("hub", 0.13, 0.24, (x, y, 0.48), iron, verts=6, rot=(math.pi / 2, 0, 0))
    # A-frame shed with a hide roof.
    for x in (-1.0, 0.9):
        for y in (-0.55, 0.55):
            box("post", (0.14, 0.14, 1.1), (x, y, 1.35), wood)
    for side in (-1, 1):
        # A cracked shell slumps on its near side.
        drop = tilt * 2 if side < 0 else 0
        box("roof", (2.4, 0.95, 0.1), (-0.05, side * 0.36, 2.05 - drop),
            roof, rot=(-side * 0.72 + (0.25 if drop else 0), 0, 0), bevel=0.02, jitter=0.02, seed=side + 5)
        for k in range(3):
            box("lath", (0.08, 0.9, 0.04), (-0.9 + k * 0.85, side * 0.38, 2.1 - drop),
                wood, rot=(-side * 0.72 + (0.25 if drop else 0), 0, 0), outline=0.015)
    box("ridge", (2.5, 0.14, 0.14), (-0.05, 0, 2.38 - tilt), wood)
    # The ram: a hanging log capped with an iron head.
    box("chainA", (0.05, 0.05, 0.6), (-0.4, 0, 1.85), iron, outline=0.015)
    box("chainB", (0.05, 0.05, 0.6), (0.6, 0, 1.85), iron, outline=0.015)
    cyl("log", 0.26, 2.6, (0.35, 0, 1.45), plank, verts=8, rot=(0, math.pi / 2, 0))
    cyl("bandA", 0.29, 0.12, (-0.3, 0, 1.45), iron, verts=8, rot=(0, math.pi / 2, 0), outline=0.02)
    cyl("bandB", 0.29, 0.12, (0.8, 0, 1.45), iron, verts=8, rot=(0, math.pi / 2, 0), outline=0.02)
    cyl("head", 0.38, 0.55, (1.85, 0, 1.45), iron, verts=8, rot=(0, math.pi / 2, 0), r2=0.3)
    for side in (-1, 1):
        # Curled horns make the silhouette read as a ram at sprite size.
        bpy.ops.mesh.primitive_torus_add(major_segments=9, minor_segments=4, major_radius=0.17,
                                         minor_radius=0.1, location=(1.62, side * 0.4, 1.75),
                                         rotation=(math.pi / 2, 0, 0))
        finish(bpy.context.object, mat("horn", (0.74, 0.64, 0.46), rough=0.6), outline=0.02)
    for side in (-1, 1):
        ico("eye", 0.06, (2.1, side * 0.18, 1.55), ember, outline=0.01)
    if cracked:
        # Split planks and glowing seams warn that the shell is about to break.
        rnd = random.Random(11)
        # A zigzag fracture across the near side of the bed.
        x, z = -1.2, 0.8
        while x < 1.2:
            nx, nz = x + rnd.uniform(0.25, 0.45), 0.66 + rnd.uniform(0, 0.16)
            mid = ((x + nx) / 2, -0.67, (z + nz) / 2)
            length = math.hypot(nx - x, nz - z)
            box("crack", (length, 0.04, 0.06), mid, ember, rot=(0, -math.atan2(nz - z, nx - x), 0), outline=0)
            x, z = nx, nz
        # And a second one across the slumped near roof.
        for k in range(5):
            box("rift", (0.42, 0.05, 0.05), (-1.0 + k * 0.45, -0.52, 1.92 + (0.08 if k % 2 else -0.06)),
                ember, rot=(0.72, 0.35 if k % 2 else -0.35, 0), outline=0)
        for k in range(5):
            box(f"seam{k}", (0.03, rnd.uniform(0.2, 0.5), 0.03),
                (rnd.uniform(-0.9, 0.8), rnd.uniform(-0.3, 0.3), 2.2 + rnd.uniform(-0.1, 0.1)),
                ember, rot=(rnd.uniform(-0.4, 0.4), 0, rnd.uniform(-0.5, 0.5)), outline=0)
        for k in range(5):
            box(f"splinter{k}", (0.35, 0.08, 0.06),
                (rnd.uniform(-1.6, 1.6), rnd.uniform(-1.2, 1.2), 0.12), plank,
                rot=(0, 0, rnd.uniform(0, math.pi)), outline=0.02)


for cracked, name in ((False, "ram"), (True, "ram-cracked")):
    reset(620, 560)
    disc(seed=7)
    for k, (x, y) in enumerate([(-1.4, -0.9), (1.2, 1.1)]):
        ico(f"pebble{k}", 0.16, (x, y, 0.07), mat("rimstone", (0.36, 0.34, 0.33)), scale=(1.3, 1, 0.6), outline=0.02)
    ram(cracked)
    lights()
    # Three-quarter view from the front right, slightly above, like the painted foes.
    camera((5.5, -9.0, 6.2), (0.15, 0, 0.95), 5.3)
    render(f"{out}/{name}.png")
