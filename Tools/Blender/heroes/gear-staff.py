# Gear icon: the frost staff. A driftwood shaft with a brass collar and a cluster of ice crystals.
import math
from kit import cyl, gem, group
from heroes._parts import limb, collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.45


def piece():
    limb((0.02, 0, -0.6), (-0.02, 0, 0.42), 0.065, 0.055, "timber", n=6)
    cyl(0.09, 0.09, (-0.02, 0, 0.38), "brass", n=6, bevel=0.008)
    gem(0.17, 0.52, (-0.02, 0, 0.42), "ice", n=6)
    for a in (-1.0, 1.0, -0.5, 0.5, math.pi):
        gem(0.09, 0.3, (-0.02, 0, 0.52), "ice_deep" if abs(a) > 0.7 else "ice", n=4, rot=(0, a, 0))


def build(frame):
    group(collect(piece), (0, 0, 0.7), rot=(0, math.radians(34), math.radians(-14)))
