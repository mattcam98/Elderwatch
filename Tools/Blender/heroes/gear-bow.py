# Gear icon: a recurve bow of yew with brass tips, a bone string and a wrapped grip, held on the diagonal.
import math
from kit import box, beam, cone, group
from heroes._parts import collect

FRAME = (160, 160, 1.45, 14)
FRAMES = 1
SHADOW = 0.45

TOP = [(0.0, 0.0), (0.09, 0.18), (0.08, 0.38), (-0.03, 0.56)]  # grip to tip, mirrored for the lower limb


def piece():
    for sign in (1, -1):
        pts = [(x, z * sign) for x, z in TOP]
        for a, b in zip(pts, pts[1:]):
            beam((a[0], 0, a[1]), (b[0], 0, b[1]), 0.11 if a == pts[0] else 0.09, material="timber")
        cone(0.06, 0.1, (pts[-1][0], 0, pts[-1][1]), "brass", n=4, rot=(0, 0, 0) if sign > 0 else (math.pi, 0, 0))
        beam((-0.03, 0, 0.56 * sign), (-0.06, 0, 0), 0.024, material="bone")
    box(0.14, 0.14, 0.18, (0.01, 0, -0.07), "leather", bevel=0.012)


def build(frame):
    group(collect(piece), (0, 0, 0.72), rot=(0, math.radians(-38), math.radians(12)))
