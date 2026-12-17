# Nima, Riverborn Seer: a blue robe trimmed in ivory, silver hair, a pointed hood, an ice-crystal staff
# and a frost-lit open hand.
import math
from kit import box, cyl, sphere, poly, beam, cone, rivets, group, gem
from heroes._parts import lathe, limb, plinth, figure, collect, tone

FRAME = (176, 192, 1.9, 18)
FRAMES = 1
SHADOW = 0.6

SKIN = "hero_skin"
HAIR = "hero_silver"


def snowflake(at, size, material="ivory", rot=(0, 0, 0)):
    """Three crossed bars and six tips in the picture plane."""
    parts = []
    for k in range(3):
        a = k * math.pi / 3
        h = size / 2
        parts.append(beam((-h * math.sin(a), 0, -h * math.cos(a)), (h * math.sin(a), 0, h * math.cos(a)),
                          0.024, 0.02, material, bevel=0.0))
    return group(parts, at, rot)


def head():
    sphere(0.21, (0, -0.02, 1.04), SKIN, sub=2, scale=(1, 0.95, 0.95))
    for sx in (-1, 1):
        box(0.05, 0.03, 0.06, (sx * 0.08, -0.2, 1.02), "iron_dark", bevel=0.008)
        box(0.02, 0.02, 0.02, (sx * 0.08 + 0.01, -0.215, 1.035), "ice", bevel=0.0)  # glint
        box(0.075, 0.02, 0.02, (sx * 0.085, -0.205, 1.085), HAIR, rot=(0, sx * 0.3, 0), bevel=0.004)
        # Long silver hair to the shoulders.
        limb((sx * 0.17, -0.04, 1.08), (sx * 0.22, 0.02, 0.74), 0.08, 0.04, HAIR, n=5)
    sphere(0.22, (0, 0.04, 1.08), HAIR, sub=2, scale=(1.02, 1.0, 0.92))
    poly([(-0.17, 0), (0.17, 0), (0.15, -0.07), (0.06, -0.03), (-0.03, -0.1), (-0.15, -0.07)], 0.05,
         (0, -0.17, 1.2), HAIR, rot=(0.35, 0, 0), bevel=0.01)
    # Pointed hood, tipped back, with a gold band and its point drooping behind.
    hood = [lathe([(0.24, 0), (0.23, 0.1), (0.16, 0.22), (0.08, 0.32), (0, 0.36)], (0, 0, 0), "cloth_blue", n=10),
            cyl(0.25, 0.055, (0, 0, -0.01), "gold", n=10, bevel=0.01),
            gem(0.035, 0.07, (0, -0.245, 0.005), "ice_deep", n=4, rot=(math.pi / 2, 0, 0))]
    group(hood, (0, 0.08, 1.17), rot=(-0.6, 0, 0))
    limb((0, 0.33, 1.42), (-0.08, 0.52, 1.24), 0.07, 0.0, "cloth_blue", n=5)  # the point droops behind


def body():
    for sx in (-1, 1):
        box(0.12, 0.2, 0.08, (sx * 0.12, -0.12, 0.11), "iron_dark", bevel=0.025)  # boots under the hem
    # Robe skirt, ivory hem and a front panel with a snowflake.
    lathe([(0.3, 0), (0.29, 0.08), (0.22, 0.32), (0.18, 0.46)], (0, 0, 0.11), "cloth_blue", n=12)
    cyl(0.305, 0.05, (0, 0, 0.11), "ivory", n=12, top=0.295, bevel=0.008)
    poly([(-0.1, 0.0), (0.1, 0.0), (0.075, 0.42), (-0.075, 0.42)], 0.03, (0, -0.255, 0.13), "ivory",
         rot=(-0.12, 0, 0), bevel=0.006)
    snowflake((0, -0.27, 0.34), 0.13, "cloth_blue", rot=(-0.12, 0, 0))
    # Bodice, gold belt with a buckle, a scroll and two vials at the hip.
    lathe([(0.18, 0), (0.195, 0.12), (0.17, 0.28)], (0, 0, 0.56), "cloth_blue", n=10)
    cyl(0.195, 0.05, (0, 0, 0.56), "gold", n=10, bevel=0.01)
    box(0.07, 0.03, 0.07, (0, -0.2, 0.55), "gold", bevel=0.01)
    cyl(0.035, 0.22, (-0.2, -0.1, 0.48), "ivory", n=6, rot=(0, 0.3, 0.2), bevel=0.005)
    for k, (x, glow) in enumerate(((0.17, "ice_deep"), (0.23, "heal"))):
        cyl(0.035, 0.08, (x, -0.13 + k * 0.05, 0.42), glow, n=6, top=0.03, bevel=0.0)
        cyl(0.015, 0.04, (x, -0.13 + k * 0.05, 0.5), "plank", n=5, bevel=0.0)
    # Mantle over the shoulders with an ivory edge and a gold brooch.
    lathe([(0.31, 0), (0.25, 0.1), (0.15, 0.16)], (0, 0, 0.7), "cloth_blue", n=12)
    cyl(0.315, 0.035, (0, 0, 0.69), "ivory", n=12, top=0.31, bevel=0.006)
    sphere(0.05, (0, -0.2, 0.79), "gold", sub=1, scale=(1, 0.5, 1))
    gem(0.03, 0.06, (0, -0.225, 0.785), "ice", n=4, rot=(math.pi / 2, 0, 0))


def arms():
    # Staff hand at the left of the frame, frost hand thrust to the right.
    sh, el, hand = (-0.25, 0, 0.76), (-0.36, -0.06, 0.62), (-0.38, -0.14, 0.72)
    limb(sh, el, 0.08, 0.075, "cloth_blue")
    cyl(0.085, 0.04, el, "ivory", n=8, bevel=0.005)
    limb(el, hand, 0.06, 0.05, "cloth_blue")
    sphere(0.07, hand, SKIN, sub=1)
    sx, ex, fh = (0.25, 0, 0.76), (0.42, -0.08, 0.76), (0.56, -0.16, 0.84)
    limb(sx, ex, 0.08, 0.075, "cloth_blue")
    limb(ex, fh, 0.07, 0.05, "cloth_blue")
    cyl(0.08, 0.04, (0.5, -0.13, 0.8), "ivory", n=8, rot=(0, math.pi / 2 - 0.4, -0.4), bevel=0.005)  # cuff
    sphere(0.072, fh, SKIN, sub=1, scale=(0.8, 1, 1.1))
    for k in range(3):  # splayed fingers
        a = -0.5 + k * 0.5
        limb(fh, (fh[0] + 0.1 * math.cos(a), fh[1] - 0.04, fh[2] + 0.1 * math.sin(a) + 0.06), 0.022, 0.016, SKIN, n=4)
    # A small frost light cupped in the palm and three ice motes.
    sphere(0.075, (fh[0] + 0.11, fh[1] - 0.07, fh[2] + 0.07), "frost", sub=1)
    for dx, dz, r in ((0.24, 0.14, 0.035), (0.14, 0.24, 0.03), (0.27, -0.01, 0.03)):
        gem(r, r * 3, (fh[0] + dx, fh[1] - 0.07, fh[2] + dz), "ice", n=4, rot=(0.3, 0.6, 0))
    # Staff: driftwood shaft, brass collar, a cluster of ice crystals.
    x, y = hand[0], hand[1]
    limb((x + 0.02, y, 0.12), (x - 0.02, y, 1.32), 0.035, 0.03, "timber", n=6)
    cyl(0.05, 0.06, (x - 0.02, y, 1.28), "brass", n=6, bevel=0.008)
    gem(0.1, 0.42, (x - 0.02, y, 1.3), "ice", n=6)
    for a in (-1.0, 1.0, -0.5, 0.5, math.pi):
        gem(0.055, 0.22, (x - 0.02, y, 1.42), "ice_deep" if abs(a) > 0.7 else "ice", n=4, rot=(0, a, 0))


def build(frame):
    tone(SKIN, 0xE8B48E, "cloth")
    tone(HAIR, 0xD9DCE6, "organic")
    plinth()
    figure(collect(lambda: (head(), body(), arms())), turn=18)
