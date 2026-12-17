# The loot chest: an oak chest bound in gold, its lid ajar over a heap of coins and a warm glow.
import math
from kit import box, cyl, sphere, poly, rivets, group, gem
from heroes._parts import plinth, collect, figure

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.6

W, D, H = 0.8, 0.5, 0.36  # chest body
LID = [(0, 0), (-0.5, 0), (-0.5, 0.1), (-0.44, 0.19), (-0.33, 0.24), (-0.17, 0.24), (-0.06, 0.19), (0, 0.1)]


def chest():
    z0 = 0.11
    box(W, D, H, (0, 0, z0), "timber", bevel=0.02)
    for z in (0.13, 0.26):  # plank seams
        box(W + 0.01, D + 0.01, 0.012, (0, 0, z0 + z), "timber_dark", bevel=0.0)
    for sx in (-1, 1):
        box(0.07, D + 0.03, H + 0.02, (sx * (W / 2 - 0.08), 0, z0 - 0.01), "gold", bevel=0.012)  # bands
        for sy in (-1, 1):
            box(0.09, 0.09, 0.1, (sx * (W / 2 - 0.02), sy * (D / 2 - 0.02), z0 - 0.01), "gold", bevel=0.015)
        rivets([(sx * (W / 2 - 0.08), -D / 2 - 0.02, z0 + z) for z in (0.08, 0.2, 0.32)], r=0.016, material="brass")
    # Lock plate with a keyhole.
    box(0.16, 0.03, 0.17, (0, -D / 2 - 0.01, z0 + 0.15), "gold", bevel=0.015)
    cyl(0.025, 0.02, (0, -D / 2 - 0.02, z0 + 0.25), "iron_dark", n=8, rot=(math.pi / 2, 0, 0), bevel=0.0)
    box(0.024, 0.02, 0.06, (0, -D / 2 - 0.03, z0 + 0.18), "iron_dark", bevel=0.0)
    # Hoard: a mound of gold, loose coins, a gem and a small warm glow.
    sphere(0.3, (0, 0.02, z0 + H - 0.08), "gold", sub=2, scale=(1.15, 0.72, 0.45))
    for x, y, a in ((-0.2, -0.12, 0.3), (0.05, -0.15, -0.4), (0.22, -0.06, 0.6), (-0.05, 0.05, 0.1), (0.16, 0.1, -0.2)):
        cyl(0.065, 0.02, (x, y, z0 + H + 0.03), "gold", n=10, rot=(a, 0.3, 0), bevel=0.005)
    gem(0.05, 0.1, (-0.12, 0.0, z0 + H + 0.04), "cloth_red", n=4, rot=(0.3, 0.4, 0))
    sphere(0.06, (0.08, 0.06, z0 + H + 0.02), "sun", sub=1)
    # Lid hinged at the back, opened and leaning back.
    lid = [poly(LID, W - 0.01, (0, 0, 0), "timber", rot=(0, 0, math.pi / 2), bevel=0.015)]
    for sx in (-1, 1):
        lid.append(poly([(x * 1.03 + 0.008, z * 1.08) for x, z in LID], 0.07, (sx * (W / 2 - 0.08), 0, -0.01),
                        "gold", rot=(0, 0, math.pi / 2), bevel=0.01))
    lid.append(box(0.14, 0.04, 0.08, (0, -0.52, 0.04), "gold", bevel=0.012))  # hasp
    group(lid, (0, D / 2, z0 + H), rot=(-1.05, 0, 0))


def build(frame):
    plinth(0.56)
    figure(collect(chest), turn=-22)
