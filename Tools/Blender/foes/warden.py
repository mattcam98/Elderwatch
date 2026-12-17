# Warden: an armoured footman behind a great tower shield. Storm breaks the shield first, so frames
# 0-3 march with the shield whole and frames 4-7 march with only a splintered stub left.
# A steady, upright march; the helmet plume and the spear pennant trail the stride.
import math
from kit import box, cyl, cone, poly, beam, sphere, group, rivets
from foes.stride import TURN, leg, bob, crack, solve

FRAME = (144, 144, 2.4, 17)
FRAMES = 8
SHADOW = 0.8

A, B, ANKLE = 0.36, 0.34, 0.11
HIP = 0.76
STRIDE, LIFT, BOB = 0.22, 0.14, 0.035

# Shield outline in its own XZ plane, bottom at z = 0.
WHOLE = [(-0.3, 0.0), (0.3, 0.0), (0.38, 0.14), (0.4, 1.06), (0.0, 1.16), (-0.4, 1.06), (-0.38, 0.14)]
BREAK = [(0.39, 0.5), (0.3, 0.6), (0.24, 0.47), (0.12, 0.66), (0.0, 0.5), (-0.12, 0.62), (-0.22, 0.44),
         (-0.31, 0.56), (-0.39, 0.46)]  # the jagged top edge after Storm, right to left
STUB = [(-0.3, 0.0), (0.3, 0.0), (0.38, 0.14)] + BREAK + [(-0.38, 0.14)]


def thigh():
    return [box(0.22, 0.24, A + 0.04, (0, 0, -A - 0.02), "iron_dark", taper=1.1)]


def shin():
    return [box(0.2, 0.22, B - 0.02, (0, 0, -B + 0.02), "iron", taper=0.85),
            box(0.16, 0.2, 0.12, (0.06, 0, -0.08), "bronze")]  # knee cop


def sole():
    return [box(0.32, 0.22, 0.1, (0.06, 0, -ANKLE), "iron"),
            box(0.18, 0.2, 0.08, (0.0, 0, -0.03), "iron_dark")]


def shield(broken, p):
    """The tower shield: oak core, blue face, iron rim with rivets, a bronze boss and a heraldic sun.
    Broken: a jagged stub with splintered oak above the paint, a cracked face and falling shards."""
    out = []
    face = [(x * 0.94, z * 0.97 + 0.02) for x, z in (STUB if broken else WHOLE)]
    if broken:
        # Splinters: the oak core runs past the paint in thin spikes along the break.
        core = [(-0.3, 0.0), (0.3, 0.0), (0.38, 0.14)]
        for k, (x, z) in enumerate(BREAK):
            core.append((x, z))
            if k < len(BREAK) - 1:
                nx, nz = BREAK[k + 1]
                core.append(((x * 0.6 + nx * 0.4), max(z, nz) + 0.1 + 0.05 * (k % 2)))
        core.append((-0.38, 0.14))
        out.append(poly(core, 0.08, (0, 0, 0), "plank"))
    else:
        out.append(poly(WHOLE, 0.08, (0, 0, 0), "timber"))
    out.append(poly(face, 0.02, (0, -0.045, 0), "cloth_blue"))
    # Iron rim along the outline: whole all round, broken only below the break.
    rim = WHOLE + [WHOLE[0]] if not broken else [(0.39, 0.5), (0.38, 0.14), (0.3, 0.0), (-0.3, 0.0),
                                                 (-0.38, 0.14), (-0.39, 0.46)]
    for (x0, z0), (x1, z1) in zip(rim, rim[1:]):
        out.append(beam((x0, -0.05, z0), (x1, -0.05, z1), 0.05, 0.03, material="iron", bevel=0.008))
    out += rivets([(x * 0.86, -0.07, z * 0.92 + 0.04) for x, z in (STUB if broken else WHOLE)[:7]], 0.022)
    if not broken:
        out.append(cyl(0.13, 0.07, (0, -0.05, 0.62), "bronze", n=8, rot=(math.pi / 2, 0, 0)))
        out.append(cone(0.08, 0.08, (0, -0.11, 0.62), "brass", n=8, rot=(math.pi / 2, 0, 0)))
        for k in range(8):  # sun rays around the boss
            a = k * math.pi / 4
            out.append(poly([(-0.03, 0.0), (0.03, 0.0), (0.0, 0.12)], 0.015, (0, -0.062, 0.62), "gold",
                            rot=(0, a, 0)))
            out[-1].location = (math.sin(a) * 0.16, -0.062, 0.62 + math.cos(a) * 0.16)
        out.append(box(0.62, 0.015, 0.04, (0, -0.062, 0.95), "gold", bevel=0))  # chief band
    else:
        out.append(poly(crack(0.36, 0.014, 2, 5), 0.02, (0.06, -0.06, 0.08), "iron_dark", rot=(0, 0.3, 0)))
        out.append(poly(crack(0.26, 0.012, 8, 4), 0.02, (-0.2, -0.06, 0.1), "iron_dark", rot=(0, -0.4, 0)))
        out.append(poly([(-0.06, 0.0), (0.06, 0.0), (0.04, 0.1), (0.0, 0.16), (-0.05, 0.08)], 0.015,
                        (0.12, -0.062, 0.3), "gold"))  # what is left of the sun
        # Loose shards falling away from the break, lower each frame.
        for k, (x, size, mat) in enumerate(((0.28, 0.11, "cloth_blue"), (-0.05, 0.08, "plank"), (-0.3, 0.1, "plank"))):
            t = (p + k / 3) % 1.0
            shard = poly([(0, 0), (size, size * 0.3), (size * 0.4, size * 1.2)], 0.03, (0, 0, 0), mat)
            out.append(group([shard], (x + 0.12 * t * (1 if k % 2 else -1), -0.1 - 0.1 * t, 0.62 - 0.7 * t * t),
                             (0.6 * k + 2.4 * t, 1.6 * t + k, 0)))
    return out


def helm(sway):
    out = [cyl(0.17, 0.26, (0, 0, 0), "iron", n=8, top=0.16, spin=math.pi / 8),
           cone(0.165, 0.12, (0, 0, 0.26), "iron", n=8, spin=math.pi / 8),
           cyl(0.178, 0.05, (0, 0, 0.17), "bronze", n=8, spin=math.pi / 8),  # brow band
           box(0.04, 0.22, 0.03, (0.16, 0, 0.12), "iron_dark", bevel=0),  # visor slit
           box(0.04, 0.03, 0.14, (0.165, 0, 0.0), "bronze", bevel=0)]  # nasal
    out += rivets([(0.17 * math.cos(a), 0.17 * math.sin(a), 0.195) for a in (-1.2, -0.4, 0.4)], 0.016, "brass")
    # Red crest plume: a fan of feathers trailing back, lagging behind the stride.
    plume = []
    for k in range(5):
        a = -0.3 + k * 0.34
        plume.append(group([box(0.09, 0.05, 0.22, (0, 0, 0), "cloth_red", taper=0.5, bevel=0.015)],
                           (0, 0, 0), (0, -0.2 - a, 0)))
    out.append(group(plume, (-0.02, 0, 0.36), (0, -1.0 - 0.12 * sway, 0)))
    out.append(cyl(0.035, 0.08, (0, 0, 0.32), "brass", n=6))
    return out


def build(frame):
    broken = frame >= 4
    p = (frame % 4) / 4
    rise = bob(p, BOB)
    wave = math.cos(2 * math.pi * p)
    sway = math.sin(2 * math.pi * p)

    body = [box(0.42, 0.5, 0.12, (0, 0, -0.06), "leather"),  # belt
            box(0.06, 0.12, 0.1, (0.21, 0, -0.05), "bronze", bevel=0.01),  # buckle
            box(0.12, 0.08, 0.14, (-0.05, -0.27, -0.12), "leather"),  # pouches
            box(0.12, 0.08, 0.12, (-0.2, -0.22, -0.11), "leather"),
            box(0.46, 0.54, 0.3, (0, 0, -0.34), "cloth_blue", taper=0.86),  # tabard skirt
            box(0.5, 0.58, 0.04, (0, 0, -0.36), "bronze", bevel=0.01),  # hem trim
            box(0.44, 0.52, 0.5, (0, 0, 0.04), "cloth_blue", taper=1.12),  # tabard over the mail
            box(0.12, 0.5, 0.5, (0.18, 0, 0.04), "iron", taper=1.1),  # breastplate front
            box(0.03, 0.54, 0.04, (0.245, 0, 0.3), "bronze", bevel=0),
            cyl(0.15, 0.1, (0, 0, 0.54), "iron_dark", n=8)]  # gorget
    body += rivets([(0.25, y, 0.22) for y in (-0.16, 0.16)], 0.02, "brass")
    for side in (-1, 1):  # pauldrons
        body.append(group([cyl(0.17, 0.16, (0, 0, 0), "iron", n=8, top=0.1),
                           cyl(0.19, 0.04, (0, 0, 0), "bronze", n=8)], (0, side * 0.33, 0.44), (side * -0.5, 0, 0)))
    body.append(group(helm(sway), (0.02, 0, 0.6), (0, 0, 0)))

    # Far arm carries the spear couched forward over the shield; its pennant trails.
    spear = [beam((0, 0, -0.4), (0, 0, 1.0), 0.045, material="timber_dark"),
             cone(0.06, 0.24, (0, 0, 1.0), "iron", n=4),
             box(0.04, 0.12, 0.04, (0, 0, 0.97), "bronze", bevel=0),
             group([poly([(0, 0), (0.3, 0.05), (0.22, 0.11), (0.3, 0.2), (0, 0.17)], 0.02, (0, 0, 0),
                         "cloth_blue")], (0, 0, 0.9), (0, math.pi / 2 - 0.2 - 0.2 * sway, 0))]
    hand = (0.24, 0.14 + 0.02 * wave)
    t, s = solve((0.0, 0.4), (-hand[0], hand[1]), 0.3, 0.34)  # mirrored so the elbow points back
    far = [box(0.13, 0.13, 0.3, (0, 0, -0.3), "iron_dark"),
           group([box(0.12, 0.12, 0.28, (0, 0, -0.28), "iron"), box(0.13, 0.13, 0.1, (0, 0, -0.36), "leather")],
                 (0, 0, -0.3), (0, -s, 0))]
    body.append(group(far, (0, 0.33, 0.4), (0.1, -t, 0)))
    body.append(group(spear, (hand[0], 0.3, hand[1]), (0, 1.0 + 0.04 * wave, 0)))
    near = [box(0.13, 0.13, 0.3, (0, 0, -0.3), "iron_dark"),
            group([box(0.12, 0.12, 0.28, (0, 0, -0.28), "iron")], (0, 0, -0.3), (0, -1.3, 0))]
    body.append(group(near, (0, -0.33, 0.4), (-0.1, -0.4, 0)))
    # Shield braced in front of the near side, turned toward the camera.
    body.append(group(shield(broken, p), (0.42, -0.34, -0.5), (0, 0.04 * wave, math.radians(48))))

    torso = group(body, (0, 0, HIP + rise), (-0.03 * sway, 0.08, 0.04 * wave))
    legs = [leg((0, side * 0.14, HIP + rise), q, A, B, ANKLE, STRIDE, LIFT, thigh, shin, sole)
            for side, q in ((1, p), (-1, p + 0.5))]
    group([torso] + legs, (-0.3, 0.1, 0), (0, 0, TURN))
