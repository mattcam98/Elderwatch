# Material icon, Choir Silver: two cast silver ingots, the top one stamped with a small brass bell.
import math
from kit import box, group
from heroes._parts import tone, bell, collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.5


def piece():
    silver = tone("silver", 0xC9CED8, "metal", metal=True)
    box(0.72, 0.36, 0.2, (0, 0.04, 0.1), silver, bevel=0.03, taper=0.82)
    box(0.72, 0.36, 0.2, (0.06, -0.06, 0.3), silver, rot=(0, 0, math.radians(-12)), bevel=0.03, taper=0.82)
    bell(0.22, (0.06, -0.06, 0.48), "brass", n=8, clapper=None)


def build(frame):
    group(collect(piece), (0, 0, 0.2), rot=(0, 0, math.radians(18)), scale=1.15)
