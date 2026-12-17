# Siege Ram: a wheeled shed with a hide roof and a horned ram swinging underneath. It carries wolves.
# Frames 0-3 roll whole; frames 4-7 show it cracked at half health: glowing splits along the bed and
# roof, a slumped near roof panel, lost splinters and wolf eyes glinting through the gap.
# The wheels have four spokes, so a quarter turn per cycle loops cleanly.
import math
import random

from kit import box, cyl, cone, poly, beam, sphere, group, rivets, lantern
from foes.stride import TURN, crack

FRAME = (192, 192, 4.0, 23)
FRAMES = 8
SHADOW = 1.5

R = 0.36  # wheel radius
BED = 0.5  # underside of the bed


def wheel(angle, near):
    parts = [cyl(R, 0.14, (0, 0.07, 0), "timber_dark", n=10, rot=(math.pi / 2, 0, 0), bevel=0.01),
             cyl(R + 0.03, 0.1, (0, 0.05, 0), "iron", n=10, rot=(math.pi / 2, 0, 0), bevel=0.0),
             cyl(0.09, 0.22, (0, 0.11, 0), "iron_dark", n=6, rot=(math.pi / 2, 0, 0), bevel=0.0)]
    face = -0.08 if near else 0.08
    for a in (0, math.pi / 2):
        parts.append(beam((math.cos(a) * R * 0.9, face, math.sin(a) * R * 0.9),
                          (-math.cos(a) * R * 0.9, face, -math.sin(a) * R * 0.9), 0.07, 0.03, "plank", bevel=0.005))
    parts += rivets([(math.cos(k * math.pi / 3) * (R + 0.03), face * 1.2, math.sin(k * math.pi / 3) * (R + 0.03))
                     for k in range(6)], 0.018)
    return parts


def horn(side):
    """A curled ram's horn from three tapering bone segments."""
    segs, at, a = [], (0.0, 0.0, 0.0), 0.3
    for k, (r, h) in enumerate(((0.09, 0.2), (0.07, 0.17), (0.05, 0.14))):
        segs.append(group([cone(r, h, (0, 0, 0), "bone", n=6, spin=0)], at, (0, a, 0)))
        at = (at[0] + math.sin(a) * h * 0.8, at[1], at[2] + math.cos(a) * h * 0.8)
        a += 1.3
    return group(segs, (1.35, side * 0.22, 0.16), (side * 0.3, 0, 0))


def ram_log(swing, cracked):
    parts = [beam((-1.05, 0, 0), (1.55, 0, 0), 0.34, 0.34, "timber", bevel=0.03)]
    for x in (-0.6, 0.35, 1.3):
        parts.append(beam((x, 0, 0), (x + 0.1, 0, 0), 0.4, 0.4, "iron", bevel=0.01))
    # The iron ram's head: a blunt snout, a brow and curled horns well clear of the shed.
    parts.append(box(0.5, 0.48, 0.46, (1.8, 0, -0.23), "iron_dark", bevel=0.04, taper=0.85))
    parts.append(cone(0.24, 0.24, (2.05, 0, 0), "iron", n=6, rot=(0, math.pi / 2, 0), bevel=0.01))
    parts.append(box(0.16, 0.52, 0.1, (1.72, 0, 0.2), "iron", bevel=0.02))
    parts += [group([horn(1)], (0.5, 0, 0)), group([horn(-1)], (0.5, 0, 0))]
    parts += [sphere(0.05, (1.98, s * 0.15, 0.1), "eye_red" if cracked else "fire", sub=1) for s in (-1, 1)]
    parts += rivets([(1.62, -0.25, z) for z in (-0.12, 0.1)], 0.024, "brass")
    for x in (-0.55, 0.75):  # chains up to the ridge
        parts.append(beam((x, 0, 0.17), (x, 0, 0.95), 0.04, material="iron_dark", bevel=0.0))
    return group(parts, (0, 0, 0.0), (0, swing, 0))


def build(frame):
    cracked = frame >= 4
    p = (frame % 4) / 4
    spin = -p * math.pi / 2  # roll forward a quarter turn per cycle
    swing = 0.07 * math.sin(2 * math.pi * p)
    jolt = 0.015 * abs(math.sin(2 * math.pi * p))
    rnd = random.Random(5)
    out = []

    for x in (-0.8, 0.8):
        for y, near in ((-0.66, True), (0.66, False)):
            out.append(group(wheel(spin + (0.4 if x > 0 else 0), near), (x, y, R), (0, 0, 0)))

    body = []
    body.append(box(2.4, 1.1, 0.22, (0, 0, BED), "timber"))
    body += [box(0.1, 1.16, 0.26, (x, 0, BED - 0.02), "iron", bevel=0.01) for x in (-1.15, 1.15)]
    body += rivets([(x, -0.56, BED + 0.11) for x in (-1.0, -0.5, 0.0, 0.5, 1.0)], 0.022)
    body.append(box(0.16, 1.0, 0.3, (1.27, 0, BED + 0.05), "timber_dark"))  # front bumper
    body += [cone(0.05, 0.22, (1.33, y, BED + 0.2), "iron", n=4, rot=(0, math.pi / 2, 0)) for y in (-0.35, 0, 0.35)]
    # Shed: corner posts, a ridge and a two-panel hide roof with laths.
    roof_z = BED + 1.2
    for x in (-1.0, 0.95):
        for y in (-0.5, 0.5):
            body.append(box(0.12, 0.12, 1.0, (x, y, BED + 0.22), "timber_dark"))
    body.append(beam((-1.15, 0, roof_z + 0.32), (1.1, 0, roof_z + 0.32), 0.14, material="timber_dark"))
    for side in (-1, 1):
        slump = 0.22 if cracked and side < 0 else 0.0
        panel = [box(2.3, 0.9, 0.08, (0, 0, -0.04), "cloth_red", bevel=0.01)]
        panel += [box(0.07, 0.94, 0.05, (x, 0, 0.03), "timber", bevel=0.005) for x in (-0.9, -0.3, 0.3, 0.9)]
        panel += rivets([(x, side * 0.0, 0.07) for x in (-0.6, 0.0, 0.6)], 0.02, "brass")
        if cracked and side < 0:
            for k, x in enumerate((-0.7, 0.2)):  # glowing rifts through the slumped hide
                panel.append(group([poly(crack(0.85, 0.035, 20 + k), 0.1, (0, 0, 0), "fire")],
                                   (x, 0.0, 0.0), (math.pi / 2, 0, 1.3 + 0.4 * k)))
        body.append(group(panel, (-0.02, side * 0.34, roof_z + 0.06 - slump * 0.5), (-side * (0.72 + slump), 0, 0)))
    # Gear: trophy shields on the near side, a lantern, a rear banner pole with a wolf-black flag.
    shields = [(-0.55, 0.0)] if cracked else [(-0.55, 0.0), (0.15, 0.0)]
    for x, _ in shields:
        body.append(group([cyl(0.2, 0.05, (0, 0, 0), "plank", n=8, rot=(math.pi / 2, 0, 0)),
                           cyl(0.21, 0.03, (0, 0.01, 0), "iron", n=8, rot=(math.pi / 2, 0, 0)),
                           sphere(0.06, (0, -0.06, 0), "bronze", sub=1)], (x, -0.6, BED + 0.55)))
    body.append(lantern((1.05, -0.56, BED + 0.95), scale=0.9))
    body.append(beam((-1.1, 0.3, BED + 0.2), (-1.1, 0.3, roof_z + 0.9), 0.05, material="timber_dark"))
    body.append(poly([(0, 0), (-0.42, -0.04), (-0.34, -0.14), (-0.44, -0.26), (0, -0.3)], 0.02,
                     (-1.1, 0.3, roof_z + 0.88), "fur_dark"))
    body.append(group([ram_log(swing, cracked)], (-0.2, 0, BED + 0.6)))
    if cracked:
        # A fracture across the near side of the bed, splinters breaking off, eyes in the dark gap.
        body.append(group([poly(crack(2.0, 0.05, 31, kinks=8), 0.04, (0, 0, 0), "fire")],
                          (-1.0, -0.56, BED + 0.1), (0, math.pi / 2 - 0.05, 0)))
        for k in range(4):
            x = rnd.uniform(-1.0, 0.9)
            drop = (p + k * 0.25) % 1  # splinters fall a little further each frame
            body.append(box(0.24, 0.05, 0.05, (x, -0.62 - 0.1 * drop, BED + 0.1 - 0.45 * drop), "plank",
                            rot=(rnd.uniform(0, 1), 0, rnd.uniform(0, 3)), bevel=0.005))
        for x in (-0.35, 0.45):
            body += [sphere(0.035, (x + s * 0.07, -0.38, BED + 0.55), "eye", sub=1) for s in (-1, 1)]
    out.append(group(body, (0, 0, jolt), (0.02 * math.sin(2 * math.pi * p) if not cracked else 0.05, 0, 0)))
    group(out, (-0.1, 0.2, 0), (0, 0, TURN))
