# Gear icon: the Warden's hand bell. A bronze bell on a turned oak handle, tilted mid-swing.
import math
from kit import cyl, sphere, group
from heroes._parts import bell, limb, collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.45


def piece():
    parts = bell(0.62, (0, 0, 0), "bronze")
    parts.append(cyl(0.1, 0.05, (0, 0, 0.6), "brass", n=8, bevel=0.01))
    parts.append(limb((0, 0, 0.62), (0, 0, 0.98), 0.05, 0.065, "timber", n=8))
    parts.append(sphere(0.08, (0, 0, 1.0), "timber_dark", sub=1))
    return group(parts)


def build(frame):
    group(collect(piece), (0.05, 0, 0.2), rot=(0, math.radians(-24), math.radians(20)))
