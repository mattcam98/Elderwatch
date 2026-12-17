# Chill: the ice Field lays over a foe while a Frost tower's chill holds, one frame per tier.
# 1 a light rime of frost plates and needles, 2 adds crystal clusters climbing the legs,
# 3 adds a lumpy ice crust round the feet and tall shards at the flanks.
# Field draws it just over the foe's body, so everything here sits at or in front of the feet (-Y)
# or out at the sides: nothing behind the foe, nothing across its chest. Scaled to the foe's width.
# Tools/fx.py chill outlines it, adds frost glints and packs Game/Art/chill.png.
import math
import random

from kit import cyl, gem, sphere

FRAME = (160, 112, 1.5, 26)  # goblin framing (1.5 units across); Field.chillGround mirrors 26 / 112
FRAMES = 3
SHADOW = 0


def arc(a, rx=0.34, ry=0.2):
    """A point on the front half-ellipse round the feet: a=0 right, 90 front, 180 left (degrees)."""
    t = math.radians(a)
    return math.cos(t) * rx, -math.sin(t) * ry


def needle(x, y, z, r, h, a, lean, material="ice"):
    """A crystal standing at (x, y, z), leaning `lean` radians outward along screen angle `a`."""
    t = math.radians(a)
    ox, oy = math.cos(t), -math.sin(t)
    gem(r, h, (x, y, z), material, n=4, rot=(-oy * lean, ox * lean, 0))


def rime():
    # Thin frost plates on the ground in front of the feet, snow-white and pale ice.
    random.seed(2)
    for k, a in enumerate((8, 38, 70, 104, 136, 170)):
        x, y = arc(a, 0.3, 0.16)
        cyl(random.uniform(0.07, 0.1), 0.022, (x, y, 0), "ivory" if k % 2 else "ice", n=5,
            spin=random.uniform(0, 1), bevel=0.008)
    # Fine needles of hoarfrost leaning out of the plates.
    for a, h in ((12, 0.17), (56, 0.12), (124, 0.13), (168, 0.18), (90, 0.1)):
        x, y = arc(a, 0.31, 0.17)
        needle(x, y, 0.01, 0.032, h, a, 0.5)


def crystals():
    # Knee-high clusters at the front corners and the toes, deep ice at their hearts.
    for a, s in ((10, 1.0), (170, 1.05), (60, 0.75), (120, 0.7)):
        x, y = arc(a, 0.36, 0.2)
        needle(x, y, 0.0, 0.07 * s, 0.42 * s, a, 0.3, "ice_deep")
        needle(x + 0.06, y + 0.02, 0.0, 0.05 * s, 0.28 * s, a - 35, 0.7)
        needle(x - 0.06, y + 0.01, 0.0, 0.05 * s, 0.26 * s, a + 35, 0.65)


def crust():
    # A lumpy collar of ice over the feet, low in front so the foe still reads above it.
    random.seed(7)
    for k, a in enumerate((0, 26, 52, 78, 102, 128, 154, 180)):
        x, y = arc(a, 0.3, 0.13)
        r = random.uniform(0.09, 0.12)
        lump = sphere(r, (x, y, r * 0.35), "ice_deep" if k % 3 == 1 else "ice", sub=1,
                      scale=(1.15, 0.9, 0.85))
        lump.rotation_euler = (random.uniform(0, 1), random.uniform(0, 1), random.uniform(0, 3))
    # Tall shards at both flanks, splayed outward like the Rime tower's shatter crown.
    for side in (-1, 1):
        a = 90 - side * 90
        x = side * 0.44
        needle(x, 0.02, 0.0, 0.09, 0.62, a, 0.34)
        needle(x - side * 0.05, -0.08, 0.0, 0.07, 0.44, a + side * 25, 0.55, "ice_deep")
        needle(x + side * 0.04, 0.06, 0.0, 0.06, 0.34, a - side * 20, 0.8, "ice")


def build(f):
    rime()
    if f >= 1:
        crystals()
    if f >= 2:
        crust()
