# Gear icon: a leather gauntlet with an iron back plate, brass rivets and a flared cuff, fingers up.
import math
from kit import box, rivets, group
from heroes._parts import lathe, limb, collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.45


def piece():
    lathe([(0.2, 0.0), (0.2, 0.05), (0.15, 0.24), (0.14, 0.3)], (0, 0, 0), "leather", n=10, bevel=0.015)  # cuff
    lathe([(0.215, 0.0), (0.215, 0.05)], (0, 0, 0.0), "brass", n=10, bevel=0.008)
    box(0.32, 0.14, 0.3, (0, 0, 0.3), "leather", bevel=0.04)  # palm
    box(0.28, 0.05, 0.22, (0, -0.07, 0.34), "iron", bevel=0.02)  # back plate
    rivets([(x, -0.1, 0.36) for x in (-0.09, 0.09)] + [(0, -0.1, 0.48)], r=0.02, material="gold")
    for k, x in enumerate((-0.11, -0.04, 0.04, 0.11)):
        tip = 0.82 - abs(x) * 0.9 - (0.03 if k == 0 else 0)
        limb((x, 0, 0.56), (x * 1.1, -0.02, tip), 0.038, 0.032, "leather", n=6)
    limb((0.15, 0, 0.36), (0.27, -0.03, 0.56), 0.04, 0.034, "leather", n=6)  # thumb


def build(frame):
    group(collect(piece), (0, 0, 0.12), rot=(0, math.radians(-14), math.radians(22)))
