# The gold coin: a thick, slightly tilted coin with a raised rim, a ring of beads and a tower crest.
import math
from kit import box, cyl, poly, rivets, group, ring_of
from heroes._parts import plinth, collect

FRAME = (160, 160, 1.5, 14)
FRAMES = 1
SHADOW = 0.55

TOWER = [(-0.16, -0.24), (0.16, -0.24), (0.13, 0.08), (0.2, 0.1), (0.2, 0.22), (0.12, 0.22), (0.12, 0.16),
         (0.04, 0.16), (0.04, 0.22), (-0.04, 0.22), (-0.04, 0.16), (-0.12, 0.16), (-0.12, 0.22),
         (-0.2, 0.22), (-0.2, 0.1), (-0.13, 0.08)]


def coin():
    parts = [cyl(0.5, 0.12, (0, 0, -0.06), "gold", n=20, bevel=0.025),
             cyl(0.4, 0.01, (0, 0, 0.055), "brass", n=20, bevel=0.0)]  # the worn field inside the rim
    parts += ring_of(28, 0.455, lambda x, y, a: box(0.1, 0.16, 0.04, (x, y, 0.05), "gold", rot=(0, 0, a), bevel=0.008))
    parts += rivets([(math.cos(a) * 0.36, math.sin(a) * 0.36, 0.065) for a in (2 * math.pi * k / 16 for k in range(16))],
                    r=0.018, material="gold")
    # Raised crest: a crenellated tower with a dark door, standing in the picture plane of the face.
    crest = [poly(TOWER, 0.06, (0, 0, 0), "gold", bevel=0.012),
             poly([(-0.05, -0.24), (0.05, -0.24), (0.05, -0.1), (0, -0.06), (-0.05, -0.1)], 0.02, (0, -0.035, 0),
                  "brass", bevel=0.0)]
    parts.append(group(crest, (0, 0, 0.09), rot=(-math.pi / 2, 0, 0)))
    return group(parts)


def build(frame):
    plinth(0.42)
    c = coin()
    c.location = (0, 0.02, 0.62)
    c.rotation_euler = (math.pi / 2 - 0.42, 0, 0.32)
