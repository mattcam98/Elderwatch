# Gear icon: an iron helm with a brass brow band, a nasal guard, rivets and a short red crest.
import math
from kit import box, poly, rivets, group
from heroes._parts import lathe, collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.5

DOME = [(0.36, 0.0), (0.37, 0.12), (0.35, 0.26), (0.29, 0.4), (0.18, 0.5), (0.0, 0.54)]


def piece():
    lathe(DOME, (0, 0, 0), "iron", n=12, bevel=0.02)
    lathe([(0.385, 0.0), (0.385, 0.09)], (0, 0, 0.02), "brass", n=12, bevel=0.01)
    box(0.07, 0.06, 0.3, (0, -0.37, -0.08), "iron_dark", bevel=0.012)  # nasal
    rivets([(math.cos(a) * 0.39, math.sin(a) * 0.39, 0.065) for a in (math.radians(d) for d in range(-150, -20, 26))],
           r=0.02, material="gold")
    poly([(-0.3, 0.0), (0.26, 0.0), (0.2, 0.12), (0.0, 0.2), (-0.22, 0.16)], 0.08, (0, 0.02, 0.5), "cloth_red",
         rot=(math.pi / 2, 0, math.pi / 2), bevel=0.01)


def build(frame):
    group(collect(piece), (0, 0, 0.36), rot=(0, 0, math.radians(-28)))
