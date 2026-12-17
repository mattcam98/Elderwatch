# Boss: the horned warlord. A hulking red demon in dark iron plates, molten seams across a scarred
# hide, burning eyes, a great cleaver over the far shoulder. A slow, swaying, menacing stride; the
# tattered cape and the chain on the near gauntlet trail the motion.
import math
from kit import box, cyl, cone, poly, sphere, beam, group, rivets
from foes.stride import TURN, leg, bob, plain, crack, solve

FRAME = (192, 192, 3.0, 23)
FRAMES = 4
SHADOW = 1.2

A, B, ANKLE = 0.42, 0.4, 0.14
HIP = 0.84
STRIDE, LIFT, BOB = 0.26, 0.16, 0.06
PITCH = 0.28
SKIN = "cloth_red"


def rock():
    return plain("ember_rock")


def barrel(r, h, z, top, squash, x=0.0):
    """An eight-sided torso section with flat faces toward the camera side, squashed front to back."""
    ob = cyl(r, h, (x, 0, z), SKIN, n=8, top=top, spin=math.pi / 8)
    ob.scale = (squash, 1, 1)
    return ob


def decal(points, at, spin, material, depth=0.03):
    """A flat crack or scar laid on the near flank: spun in its own plane, then leaned onto the
    chest's sloping face."""
    return group([poly(points, depth, (0, 0, 0), material, rot=(0, spin, 0))], at, (0.173, 0, 0))


def skull(at):
    """A trophy skull facing the camera side, hung from the belt."""
    x, y, z = at
    return [sphere(0.1, (x, y, z), "bone", sub=1, scale=(0.9, 0.85, 1.0)),
            box(0.12, 0.1, 0.06, (x, y + 0.01, z - 0.12), "bone", bevel=0.01),  # jaw
            box(0.04, 0.03, 0.035, (x - 0.035, y - 0.075, z), "iron_dark", bevel=0),
            box(0.04, 0.03, 0.035, (x + 0.035, y - 0.075, z), "iron_dark", bevel=0),
            box(0.02, 0.02, 0.1, (x, y, z + 0.08), "leather", bevel=0)]


def spikes(points, r=0.06, h=0.2, rot=(0, 0, 0)):
    return [cone(r, h, p, "iron_dark", n=4, rot=rot) for p in points]


def thigh():
    return [box(0.4, 0.42, A + 0.06, (0, 0, -A - 0.03), SKIN, taper=1.2)]


def shin():
    return [box(0.36, 0.38, B - 0.04, (0, 0, -B + 0.04), SKIN, taper=0.85),
            box(0.2, 0.42, B - 0.1, (0.11, 0, -B + 0.06), "iron_dark", taper=0.9),  # greave
            box(0.22, 0.3, 0.18, (0.14, 0, -0.12), "iron_dark")] + \
        spikes([(0.25, 0, -0.04)], 0.05, 0.16, rot=(0, math.pi / 2, 0))  # knee spike


def sole():
    out = [box(0.5, 0.4, 0.15, (0.08, 0, -ANKLE), rock()),
           box(0.28, 0.32, 0.12, (0.0, 0, -0.04), "iron_dark", taper=0.85)]
    for y in (-0.12, 0.0, 0.12):  # claws
        out.append(cone(0.05, 0.16, (0.32, y, -ANKLE + 0.05), "bone", n=4, rot=(0, math.pi / 2 + 0.3, 0)))
    return out


def gauntlet(side):
    """Iron cuff with a spiked ring over a clawed red fist."""
    out = [cyl(0.2, 0.26, (0, 0, -0.26), "iron_dark", n=8, top=0.18),
           cyl(0.215, 0.06, (0, 0, -0.2), rock(), n=8),
           box(0.34, 0.34, 0.3, (0.02, 0, -0.55), SKIN)]
    out += spikes([(math.cos(a) * 0.18, math.sin(a) * 0.18, -0.17) for a in (0.4, 2.0, 3.6, 5.2)], 0.045, 0.16,
                  rot=(0, math.pi / 2, 0))
    for k in range(3):
        out.append(cone(0.04, 0.12, (0.2, -0.1 + k * 0.1, -0.5), "bone", n=4, rot=(0, math.pi / 2 + 0.6, 0)))
    return out


def chain(links, swing):
    """Hanging chain of alternating flat links; swing tilts it so it trails the arm."""
    out = []
    for k in range(links):
        out.append(box(0.07 if k % 2 else 0.025, 0.025 if k % 2 else 0.07, 0.1, (0, 0, -0.09 * (k + 1)), "iron",
                       bevel=0.008))
    out.append(sphere(0.07, (0, 0, -0.09 * links - 0.08), "iron_dark", sub=1))
    for a in range(4):
        out.append(cone(0.025, 0.08, (math.cos(a * 1.57) * 0.06, math.sin(a * 1.57) * 0.06, -0.09 * links - 0.08),
                        "iron_dark", n=4, rot=(0, math.pi / 2, a * 1.57)))
    return group(out, (0, 0, -0.3), (0, swing, 0))


def cleaver():
    """A great cleaver: long haft, broad notched blade with a molten edge."""
    parts = [beam((0, 0, -0.3), (0, 0, 0.6), 0.07, material="timber_dark"),
             box(0.1, 0.1, 0.06, (0, 0, -0.34), "iron_dark")]
    blade = [(0, 0), (0.5, -0.05), (0.62, 0.3), (0.55, 0.75), (0.42, 0.7), (0.4, 0.9), (0.1, 1.05), (0, 1.0)]
    parts.append(poly(blade, 0.05, (0.03, 0, 0.5), "iron"))
    edge = [(0.5, -0.05), (0.62, 0.3), (0.55, 0.75), (0.5, 0.74), (0.56, 0.3), (0.46, -0.02)]
    parts.append(poly(edge, 0.06, (0.03, 0, 0.5), "fire"))
    parts += rivets([(0.12, -0.03, 0.6), (0.12, -0.03, 0.9), (0.12, -0.03, 1.2)], 0.035)
    return parts


def head():
    out = [box(0.4, 0.42, 0.34, (0, 0, 0), SKIN, taper=0.9),
           box(0.24, 0.46, 0.1, (0.1, 0, 0.24), rock()),  # brow ridge
           box(0.26, 0.36, 0.16, (0.18, 0, -0.06), SKIN)]  # snout and jaw
    for side in (-1, 1):
        out.append(box(0.05, 0.1, 0.05, (0.205, side * 0.12, 0.19), "fire_core", bevel=0))
        out.append(cone(0.03, 0.09, (0.3, side * 0.12, 0.06), "bone", n=4, rot=(math.pi, 0, 0)))  # fangs
        # Horns sweep out, up and back in three tapering segments.
        seg2 = group([cyl(0.065, 0.3, (0, 0, 0), "bone", n=6, top=0.015)], (0, 0, 0.3), (side * 0.75, -0.2, 0))
        seg1 = group([cyl(0.1, 0.32, (0, 0, 0), "bone", n=6, top=0.065), seg2], (0, 0, 0.3), (side * 0.75, -0.2, 0))
        out.append(group([cyl(0.12, 0.32, (0, 0, 0), rock(), n=6, top=0.1), seg1], (-0.02, side * 0.18, 0.28),
                         (side * -1.35, -0.25, 0)))
    return out


def build(frame):
    p = frame / FRAMES
    rise = bob(p, BOB)
    wave = math.cos(2 * math.pi * p)
    sway = math.sin(2 * math.pi * p)

    body = [box(0.7, 0.82, 0.3, (0, 0, -0.16), rock()),  # belt
            barrel(0.4, 0.42, 0.06, 0.48, 0.86),  # belly
            barrel(0.48, 0.74, 0.34, 0.62, 0.84),  # chest
            barrel(0.54, 0.3, 1.06, 0.24, 0.8, x=-0.08),  # hunched trapezius
            box(0.2, 0.36, 0.22, (0.4, -0.15, 0.62), SKIN, rot=(0, 0.17, 0)),  # pectoral plates
            box(0.2, 0.36, 0.22, (0.4, 0.15, 0.62), SKIN, rot=(0, 0.17, 0)),
            box(0.3, 0.6, 0.26, (0.34, 0, 0.62), rock(), rot=(0, 0.3, 0))]  # gorget
    body += rivets([(0.47, y, 0.74) for y in (-0.2, 0, 0.2)], 0.03)
    # Molten seams through the scarred hide on the near flank and chest.
    body.append(decal(crack(0.6, 0.04, 11, 6), (0.06, -0.452, 0.36), 0.45, "fire"))
    body.append(decal(crack(0.45, 0.03, 4, 5), (-0.16, -0.455, 0.42), -0.35, "fire"))
    for k in range(3):  # old claw scars across the near ribs
        z = 0.62 + 0.09 * k
        body.append(decal(crack(0.24, 0.014, 20 + k, 4), (-0.1 + 0.03 * k, -0.452 - 0.175 * (z - 0.34), z), -1.2,
                          rock()))
    # Skull trophies on the belt and a tattered loincloth.
    for x in (0.18, -0.12):
        body += skull((x, -0.46, -0.12))
    body.append(poly([(-0.25, 0), (0.25, 0), (0.22, -0.4), (0.1, -0.3), (0.02, -0.46), (-0.08, -0.32), (-0.24, -0.42)],
                     0.03, (0.37, 0, -0.12), "leather", rot=(0, 0, math.pi / 2)))
    body.append(group(head(), (0.5, 0, 0.84), (0, -PITCH + 0.1, 0.05 * sway)))

    # Pauldrons: stacked iron plates with spikes and rivets.
    for side in (-1, 1):
        pl = [box(0.5, 0.36, 0.18, (0, 0, 0), "iron", taper=0.78),
              box(0.46, 0.34, 0.1, (0, side * 0.04, -0.09), rock())]
        pl += spikes([(-0.13, side * 0.03, 0.14), (0.11, side * 0.03, 0.14), (0.0, side * 0.08, 0.14)], 0.065, 0.32,
                     rot=(side * -0.1, -0.6, 0))
        body.append(group(pl, (-0.02, side * 0.52, 1.04), (side * -0.3, 0, 0)))

    # Near arm swings free with a spiked flail chain; far arm carries the cleaver over its shoulder.
    swing = 0.25 * wave
    fore = gauntlet(-1) + [chain(5, 0.3 + 0.35 * sway)]
    near_fore = group(fore, (0, 0, -0.46), (0, -0.45, 0))
    body.append(group([box(0.34, 0.34, 0.48, (0, 0, -0.48), SKIN, taper=0.85), near_fore],
                      (0.0, -0.66, 0.84), (-0.12, -PITCH - 0.25 - swing, 0)))
    hand = (0.42 + 0.04 * wave, 0.42 + 0.03 * sway)
    t, s = solve((0.0, 0.84), (-hand[0], hand[1]), 0.48, 0.84)  # mirrored so the elbow points back
    far_fore = group(gauntlet(1), (0, 0, -0.46), (0, -s, 0))
    body.append(group([box(0.34, 0.34, 0.48, (0, 0, -0.48), SKIN, taper=0.85), far_fore],
                      (0.0, 0.66, 0.84), (0, -t, 0)))
    body.append(group(cleaver(), (hand[0], 0.62, hand[1]), (0, -1.25, 0)))

    # Tattered cape from the shoulders, trailing the stride.
    # Seen from the side: one panel across the back and one draped down the near flank.
    hem = [(0.0, -1.2), (0.16, -0.98), (0.28, -1.25), (0.44, -1.0), (0.58, -1.18), (0.72, -0.96), (0.86, -1.12)]
    cape = [poly([(-0.02, 0)] + hem + [(1.0, 0)], 0.04, (0, 0, 0), "skin_dark", rot=(0, 0, math.pi / 2)),
            poly([(0.0, 0)] + [(-0.12 - x * 0.5, z * 0.95) for x, z in hem[:5]] + [(-0.5, -0.1)], 0.04,
                 (0.02, -0.02, 0), "skin_dark")]
    body.append(group(cape, (-0.4, -0.5, 1.0), (0, 0.3 + 0.16 * (1 + sway) / 2, 0)))

    torso = group(body, (0, 0, HIP + rise), (-0.08 * sway, PITCH, 0.08 * wave))
    legs = [leg((0, side * 0.3, HIP + rise), q, A, B, ANKLE, STRIDE, LIFT, thigh, shin, sole)
            for side, q in ((1, p), (-1, p + 0.5))]
    group([torso] + legs, (-0.15, 0.1, 0), (0, 0, TURN))
