# Material icon, Briar Resin: amber drops beading on a thorned briar twig.
import math
from kit import sphere, cone, group
from heroes._parts import limb, tone, collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.45


def piece():
    amber = tone("amber", 0xD98A2C, "crystal")
    limb((-0.42, 0, 0.12), (0.4, 0, 0.3), 0.07, 0.045, "bark", n=6)
    for x, z, a in ((-0.2, 0.2, 30), (0.12, 0.26, -35), (0.32, 0.31, 40)):
        cone(0.035, 0.13, (x, 0, z), "bark", n=4, rot=(0, math.radians(a), 0))
    for x, r in ((-0.24, 0.13), (0.02, 0.17), (0.25, 0.11)):
        sphere(r, (x, -0.05, 0.22 - r * 0.7), amber, sub=1, scale=(1, 1, 1.35))


def build(frame):
    group(collect(piece), (0, 0, 0.26), rot=(0, 0, math.radians(-20)), scale=1.3)
