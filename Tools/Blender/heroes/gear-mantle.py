# Gear icon: a shoulder mantle. A blue cloth cape with a gold hem, an ivory fur collar and a jewelled clasp.
import math
from kit import box, gem, sphere, group, ring_of
from heroes._parts import lathe, collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.5

CAPE = [(0.46, 0.0), (0.44, 0.08), (0.38, 0.3), (0.29, 0.48), (0.2, 0.58), (0.17, 0.62)]


def piece():
    lathe(CAPE, (0, 0, 0), "cloth_blue", n=12, bevel=0.02)
    lathe([(0.47, 0.0), (0.47, 0.05)], (0, 0, 0.0), "gold", n=12, bevel=0.01)  # hem
    ring_of(10, 0.2, lambda x, y, a: sphere(0.075, (x, y, 0.64), "ivory", sub=1, scale=(1, 1, 0.8)))  # fur
    box(0.14, 0.05, 0.14, (0, -0.31, 0.46), "gold", rot=(0.55, 0, 0), bevel=0.015)  # clasp
    gem(0.05, 0.08, (0, -0.35, 0.48), "cloth_red", n=4, rot=(math.pi / 2 - 0.5, 0, 0))


def build(frame):
    group(collect(piece), (0, 0, 0.14), rot=(0, 0, math.radians(-20)))
