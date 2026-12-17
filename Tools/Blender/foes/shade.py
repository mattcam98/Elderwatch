# Shade: a veiled wraith in layered, tattered plum robes. A deep hood with two burning eyes, bell
# sleeves ending in claws, a ghost-lantern swinging from one hand and wisps trailing from the hem.
# No legs: it floats with a slow bob while the hem, sleeves and lantern drift behind.
# The game draws shades at 55% alpha, so values stay dark and the eyes stay bright.
import math
from kit import box, cyl, cone, sphere, group, lantern
from foes.walkrig import chain, finish, tone, glow, skirt

FRAME = (128, 128, 1.65, 15)
FRAMES = 4
SHADOW = 0.45

ROBE, MID, TRIM, VOID = 0x2A1F3D, 0x382A55, 0x6B55A3, 0x110D17
# Hem points from the front round the near side, back and far side: longer and more ragged behind.
HEM = [0.04, 0.12, 0.06, 0.18, 0.1, 0.3, 0.16, 0.42, 0.18, 0.32, 0.1, 0.2, 0.05, 0.12]
CAPE = [0.03, 0.1, 0.04, 0.13, 0.06, 0.17, 0.07, 0.15, 0.05, 0.12, 0.04, 0.09]


def colours():
    return (tone("shade_robe", ROBE, "cloth"), tone("shade_mid", MID, "cloth"),
            tone("shade_trim", TRIM, "cloth"), tone("shade_void", VOID, "cloth"))


def hood(nod):
    robe, mid, trim, void = colours()
    slant = math.radians(-15)
    parts = [cyl(0.22, 0.36, (-0.02, 0, 0), mid, n=7, top=0.12, bevel=0.03),
             box(0.08, 0.27, 0.27, (0.15, 0, 0.0), void, rot=(0, slant, 0), bevel=0.02),
             box(0.12, 0.34, 0.05, (0.1, 0, 0.25), trim, rot=(0, math.radians(-18), 0), bevel=0.02),  # brow
             cyl(0.215, 0.05, (-0.03, 0, -0.01), trim, n=7, top=0.2, bevel=0.01),  # hem of the hood
             group([cone(0.12, 0.34, (0, 0, 0), mid, n=7)], (-0.1, 0, 0.3), (0, math.radians(-62), 0))]
    for s in (-1, 1):
        parts.append(box(0.03, 0.075, 0.05, (0.185, s * 0.066, 0.12), "eye", rot=(0, slant, math.radians(s * 12)), bevel=0.008))
    return group(parts, (0.08, 0, 0.84), (0, math.radians(nod), math.radians(-24)))


def sleeve(side, reach, drift, lamp=False):
    robe, mid, trim, void = colours()
    claw = "skin_dark"
    arm = [cyl(0.125, 0.34, (0, 0, -0.34), robe, n=6, top=0.07),
           cyl(0.135, 0.04, (0, 0, -0.35), trim, n=6, top=0.13, bevel=0.01),
           group([cone(0.06, 0.2, (0, 0, 0), robe, n=3, rot=(math.pi, 0, 0))], (-0.07, 0, -0.32), (0, math.radians(-25 + drift), 0))]
    hand = [sphere(0.065, (0, 0, -0.03), claw, sub=1, scale=(1, 1.1, 1.2))]
    for k in (-1, 0, 1):
        hand.append(group([cone(0.022, 0.13, (0, 0, 0), claw, n=3, rot=(math.pi, 0, 0))],
                          (0.03, k * 0.035, -0.06), (0, math.radians(-35 + 10 * abs(k)), 0)))
    if lamp:
        # A ghost-lantern on a short chain, kept hanging and swinging a beat behind the hand.
        lamp_glow = glow("shade_lamp", 0xA88BEA, 1.3)
        links = [box(0.025, 0.025, 0.05, (0, 0, -0.06 * (k + 1)), "iron_dark", bevel=0) for k in range(2)]
        hand.append(group(links + lantern((0, 0, -0.3), lamp_glow, 0.7),
                          (0.02, 0, -0.05), (0, math.radians(reach + 20 + drift * 1.5), 0)))
    return chain((0.06, side * 0.2, 0.76), [(arm, 0.34), (hand, 0)], (reach, 30))


def tail(swing, length, y, z):
    """A long trailing rag of robe, like smoke dragged behind."""
    robe = colours()[0]
    return group([cone(0.11, length, (0, 0, 0), robe, n=4)], (-0.12, y, z), (0, math.radians(-100 + swing), 0))


def build(frame):
    p = 2 * math.pi * frame / FRAMES
    bob, drift = math.sin(p), math.sin(p - 1.2)  # cloth lags the body by about a fifth of a cycle
    robe, mid, trim, void = colours()
    body = [skirt(0.19, 0.8, 0.22, 0.3, HEM, 0.5 + 0.1 * drift, robe, n_top=7),
            skirt(0.16, 0.8, 0.3, 0.56, CAPE, 0.22 + 0.06 * drift, mid, n_top=6, spin=0.25),
            box(0.07, 0.1, 0.09, (0.2, -0.05, 0.76), "brass", bevel=0.015),  # clasp
            box(0.03, 0.05, 0.05, (0.235, -0.05, 0.78), "gold", bevel=0.008),
            # A loop of dark chain across the front of the robe.
            *[box(0.05, 0.03, 0.035, (0.22 - 0.055 * k, -0.26 + 0.02 * k, 0.5 - 0.03 * k * (1 - k / 6)),
                  "iron", rot=(0, 0, 0.4), bevel=0.006) for k in range(6)],
            tail(14 * drift, 0.55, 0.06, 0.2), tail(-10 * drift - 14, 0.4, -0.08, 0.3),
            hood(8 + 4 * bob),
            sleeve(-1, 84 + 6 * drift, 10 * drift, lamp=True),
            sleeve(1, 52 - 8 * drift, -10 * drift)]
    group(body, rot=(0, math.radians(10), 0))
    finish(0.12 + 0.045 * bob, ground=False)
