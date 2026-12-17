# Orrin, Briarfolk Ranger: green hood and cloak, fair hair, long ears, drawing a longbow to the right.
import math
from kit import box, cyl, sphere, poly, beam, cone, rivets, group, gem
from heroes._parts import lathe, limb, plinth, figure, collect, tone

FRAME = (176, 192, 2.05, 18)
FRAMES = 1
SHADOW = 0.6

SKIN = "hero_skin"
HAIR = "hero_blond"


def head():
    sphere(0.21, (0, -0.02, 1.04), SKIN, sub=2, scale=(1, 0.95, 0.95))
    for sx in (-1, 1):
        box(0.05, 0.03, 0.055, (sx * 0.08, -0.2, 1.02), "iron_dark", bevel=0.008)  # eyes
        box(0.075, 0.02, 0.02, (sx * 0.085, -0.205, 1.08), "timber_dark", rot=(0, sx * 0.35, 0), bevel=0.004)  # brows
        limb((sx * 0.17, -0.02, 1.04), (sx * 0.42, 0.02, 1.2), 0.055, 0.0, SKIN, n=4)  # long Briarfolk ears
    # Fair hair: a fringe and locks falling past the jaw on both sides.
    sphere(0.215, (0, 0.03, 1.1), HAIR, sub=2, scale=(1.02, 1.0, 0.9))
    for sx in (-1, 1):
        limb((sx * 0.16, -0.08, 1.06), (sx * 0.19, -0.04, 0.8), 0.06, 0.025, HAIR, n=5)
    poly([(-0.16, 0), (0.16, 0), (0.12, -0.08), (0.04, -0.04), (-0.05, -0.1), (-0.14, -0.06)], 0.05,
         (0, -0.18, 1.2), HAIR, rot=(0.3, 0, 0), bevel=0.01)
    # Hood with a long point trailing behind.
    # Hood thrown back off the brow, with a long point trailing behind.
    lathe([(0.23, 0), (0.235, 0.08), (0.2, 0.18), (0.1, 0.25), (0, 0.26)], (0, 0.12, 1.1), "cloth_green", n=10)
    limb((0, 0.26, 1.24), (-0.1, 0.5, 1.02), 0.1, 0.01, "cloth_green", n=5)
    cyl(0.24, 0.04, (0, 0.12, 1.09), "leaf", n=10, bevel=0.008)  # hood rim


def body():
    for sx, fx, fy in ((1, 0.24, -0.08), (-1, -0.22, 0.08)):
        limb((sx * 0.09, 0, 0.42), (fx, fy, 0.22), 0.075, 0.065, "cloth_green")
        limb((fx, fy, 0.24), (fx, fy, 0.12), 0.08, 0.075, "leather")
        box(0.14, 0.22, 0.08, (fx, fy - 0.03, 0.11), "leather", bevel=0.025)
        cyl(0.085, 0.03, (fx, fy, 0.24), "timber_dark", n=6, bevel=0.005)  # boot cuff
    # Tunic, belt, hex buckle, pouch and a short knife.
    cyl(0.25, 0.18, (0, 0, 0.36), "cloth_green", n=10, top=0.18)
    lathe([(0.18, 0), (0.205, 0.12), (0.19, 0.3)], (0, 0, 0.52), "leather", n=10)  # jerkin
    rivets([(sx * 0.07, -0.2, z) for sx in (-1, 1) for z in (0.64, 0.72)], r=0.014, material="brass")
    cyl(0.2, 0.05, (0, 0, 0.52), "leather", n=10, bevel=0.01)
    cyl(0.04, 0.03, (0, -0.2, 0.545), "brass", n=6, rot=(math.pi / 2, 0, 0), bevel=0.005)
    box(0.1, 0.07, 0.1, (-0.15, -0.14, 0.44), "leather", rot=(0, 0, -0.5), bevel=0.015)
    limb((0.17, -0.1, 0.52), (0.22, -0.1, 0.36), 0.025, 0.02, "timber_dark", n=5)
    # Chest strap for the quiver.
    beam((-0.16, -0.17, 0.8), (0.16, -0.18, 0.54), 0.045, 0.02, "leather")
    cyl(0.14, 0.05, (0, 0, 0.8), "leaf", n=10, top=0.12)  # collar
    # Cloak hanging behind, its hem lifted by the wind.
    poly([(-0.2, 0.84), (0.2, 0.84), (0.3, 0.3), (0.1, 0.34), (-0.1, 0.22), (-0.42, 0.3)], 0.04,
         (0, 0.2, 0), "cloth_green", rot=(-0.15, 0, 0), bevel=0.01)
    # Quiver over the back, fletched arrows standing up behind the left shoulder.
    limb((0.12, 0.24, 0.42), (-0.16, 0.26, 0.98), 0.075, 0.08, "leather", n=8)
    cyl(0.085, 0.04, (-0.15, 0.26, 0.95), "brass", n=8, rot=(0, -0.46, 0), bevel=0.005)
    for k, (dx, dy) in enumerate(((-0.02, -0.02), (0.03, 0.02), (-0.05, 0.03), (0.01, 0.05))):
        base = (-0.15 + dx, 0.26 + dy, 0.98)
        tip = (-0.27 + dx, 0.26 + dy, 1.2)
        beam(base, tip, 0.02, material="plank")
        gem(0.035, 0.12, (tip[0] + 0.03, tip[1], tip[2] - 0.08), ("bone", "cloth_red")[k % 2], n=3, rot=(0, -0.46, 0))


def arms():
    # Bow arm reaches right; the draw hand pulls the string to the cheek.
    sh, el, grip = (0.24, 0, 0.78), (0.42, -0.04, 0.8), (0.6, -0.06, 0.82)
    limb(sh, el, 0.07, 0.06, "cloth_green")
    limb(el, grip, 0.06, 0.055, "leather")  # bracer
    sphere(0.075, grip, SKIN, sub=1)
    dsh, del_, draw = (-0.24, 0, 0.78), (-0.32, -0.1, 0.84), (-0.06, -0.24, 0.84)
    limb(dsh, del_, 0.07, 0.06, "cloth_green")
    limb(del_, draw, 0.06, 0.055, "leather")
    sphere(0.07, draw, SKIN, sub=1)
    sphere(0.13, (0.24, 0, 0.8), "cloth_green", sub=1, scale=(1, 1, 0.8))
    sphere(0.13, (-0.24, 0, 0.8), "cloth_green", sub=1, scale=(1, 1, 0.8))
    # Longbow in the picture plane, belly toward the target.
    x, y, z = grip
    top = [(x, z), (x + 0.06, z + 0.2), (x + 0.04, z + 0.4), (x - 0.06, z + 0.54)]
    for sign in (1, -1):
        pts = [(px, z + (pz - z) * sign) for px, pz in top]
        for a, b in zip(pts, pts[1:]):
            beam((a[0], y, a[1]), (b[0], y, b[1]), 0.055 if a == pts[0] else 0.045, material="timber")
        cone(0.03, 0.06, (pts[-1][0], y, pts[-1][1]), "brass", n=4, rot=(0, 0, 0) if sign > 0 else (math.pi, 0, 0))
    box(0.07, 0.07, 0.1, (x, y, z - 0.05), "leather", bevel=0.01)  # grip wrap
    for sign in (1, -1):
        beam((x - 0.06, y, z + 0.54 * sign), (draw[0], draw[1], draw[2]), 0.012, material="bone")
    # Nocked arrow.
    beam(draw, (x + 0.26, y - 0.01, z + 0.02), 0.022, material="plank")
    cone(0.035, 0.1, (x + 0.26, y - 0.01, z + 0.02), "iron", n=4, rot=(0, math.pi / 2, 0))
    gem(0.03, 0.1, (draw[0] + 0.02, draw[1], draw[2] + 0.005), "cloth_red", n=3, rot=(0, math.pi / 2, 0))


def build(frame):
    tone(SKIN, 0xE8B48E, "cloth")
    tone(HAIR, 0xE3C36A, "organic")
    plinth()
    figure(collect(lambda: (head(), body(), arms())), turn=12)
