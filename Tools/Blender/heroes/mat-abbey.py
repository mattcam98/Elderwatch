# Material icon, Cinder Ash: a heap of pale ash with dark cinders and two embers still alight.
import math
from kit import sphere, gem, group
from heroes._parts import tone, collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.5


def piece():
    ash = tone("ash", 0x9A948C, "organic")
    sphere(0.46, (0, 0, 0), ash, sub=2, scale=(1, 0.85, 0.5))
    for x, y, z, r, a in ((-0.2, -0.22, 0.16, 0.12, 20), (0.16, -0.18, 0.2, 0.14, -30), (0.02, 0.05, 0.26, 0.11, 60)):
        gem(r, r * 1.6, (x, y, z), "ember_rock", n=5, rot=(math.radians(a), math.radians(70), 0))
    sphere(0.07, (-0.06, -0.33, 0.13), "fire", sub=1)
    sphere(0.06, (0.27, -0.26, 0.11), "fire_core", sub=1)


def build(frame):
    group(collect(piece), (0, 0, 0.2), rot=(0, 0, math.radians(15)), scale=1.2)
