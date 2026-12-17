# Golem: a hunched stone giant split down the middle by a glowing fracture, the warning that it breaks
# into two golemlings. Heavy, slow stomp; long arms swing big fists low like a gorilla's.
# Moss and sprouts on the shoulders, carved runes, embedded crystals, pebbles trickling from the crack.
import math
from kit import box, poly, gem, sphere, cone, moss, group
from foes.stride import TURN, leg, bob, plain, crack

FRAME = (144, 144, 2.7, 17)
FRAMES = 4
SHADOW = 1.0

A, B, ANKLE = 0.36, 0.35, 0.13  # thigh, shin, ankle height
HIP = 0.7
STRIDE, LIFT, BOB = 0.24, 0.17, 0.05
PITCH = 0.32  # the torso leans forward this far


def rock():
    return plain("stone_dark")  # dark enough to stand off the sandy lanes


def dark():
    return plain("slate")


def rune(at, size, rot=(0, 0, 0)):
    """A small carved glyph: a stem with two barbs, glowing faintly."""
    s = size
    pts = [(-0.012, 0), (0.012, 0), (0.012, s * 0.55), (s * 0.3, s * 0.85), (s * 0.27, s * 0.9),
           (0.012, s * 0.68), (0.012, s), (-0.012, s), (-0.012, s * 0.68), (-s * 0.27, s * 0.9),
           (-s * 0.3, s * 0.85), (-0.012, s * 0.55)]
    return poly(pts, 0.02, at, "rune", rot=rot)


def sprouts(at, seed):
    """Moss clumps with a few small upright leaves."""
    x, y, z = at
    out = [moss((x, y, z), 0.16), moss((x - 0.1, y + 0.08 * seed, z + 0.01), 0.11, "leaf")]
    for k, (dx, dy, h) in enumerate(((0.04, -0.05, 0.16), (-0.05, 0.04, 0.12), (0.08, 0.06, 0.1))):
        out.append(cone(0.03, h, (x + dx * seed, y + dy, z + 0.02), "leaf_light", n=3,
                        rot=(0.25 * (k - 1), 0.2 * seed, 0)))
    return out


def thigh():
    return [box(0.34, 0.36, A + 0.08, (0, 0, -A - 0.04), dark(), taper=1.15)]


def shin():
    return [box(0.38, 0.4, B - 0.04, (0, 0, -B + 0.04), rock(), taper=0.8),
            box(0.26, 0.32, 0.16, (0.11, 0, -0.1), dark())]  # knee cap


def sole():
    return [box(0.5, 0.42, 0.16, (0.08, 0, -ANKLE), dark()),
            box(0.28, 0.32, 0.12, (0.0, 0, -0.04), dark(), taper=0.85),  # ankle cuff
            box(0.14, 0.15, 0.1, (0.31, -0.1, -ANKLE), rock()),
            box(0.14, 0.15, 0.1, (0.31, 0.1, -ANKLE), rock())]


def arm(side, swing):
    upper = [box(0.36, 0.36, 0.38, (0, 0, -0.38), dark())]
    fore = [box(0.46, 0.46, 0.3, (0, 0, -0.3), rock(), taper=0.74),
            box(0.6, 0.56, 0.42, (0.02, 0, -0.68), rock()),
            box(0.2, 0.58, 0.14, (0.28, 0, -0.56), dark()),  # knuckles
            box(0.14, 0.18, 0.18, (0.16, -side * 0.31, -0.6), dark())]  # thumb
    if side < 0:  # the fracture runs on down the near forearm, with a rune carved above it
        fore.append(poly(crack(0.36, 0.035, 3), 0.03, (0.02, -0.287, -0.7), "fire", rot=(0, 0.5, 0)))
        fore.append(rune((0.0, -0.27, -0.26), 0.14, rot=(0, 0, 0)))
    elbow = group(fore, (0, 0, -0.34), (0, -0.55, 0))
    return group(upper + [elbow], (0.0, side * 0.56, 0.6), (0.1 * side, -PITCH - 0.75 - swing, 0))


def build(frame):
    p = frame / FRAMES
    rise = bob(p, BOB)
    wave = math.cos(2 * math.pi * p)  # +1 at frame 0: the far (left) leg leads, the near arm leads

    body = [box(0.66, 0.74, 0.3, (0, 0, -0.14), dark())]  # hips
    # Two chest halves with a gap: the split the player is warned about.
    for side in (-1, 1):
        body.append(box(0.8, 0.5, 0.76, (0, side * 0.29, 0.06), rock(), taper=1.2))
    body.append(box(0.56, 0.12, 0.74, (-0.04, 0, 0.08), "fire", bevel=0))  # glow behind the seam
    body += sprouts((-0.12, 0.3, 0.85), 1) + [moss((0.05, -0.3, 0.84), 0.12)]
    # Crystals grown through the back.
    body.append(gem(0.08, 0.3, (-0.36, 0.18, 0.62), "ice_deep", n=5, rot=(0.3, -0.7, 0)))
    body.append(gem(0.06, 0.22, (-0.34, 0.34, 0.5), "ice_deep", n=5, rot=(-0.2, -0.9, 0)))
    # Jagged crack across the near flank, glowing.
    body.append(poly(crack(0.62, 0.04, 7, 7), 0.03, (0.02, -0.556, 0.1), "fire", rot=(0.066, 0.25, 0)))
    # Head jutting from between the shoulders: heavy brow, burning eyes, a split down the crown.
    head = [box(0.44, 0.22, 0.36, (0, -0.125, -0.1), rock()), box(0.44, 0.22, 0.36, (0, 0.125, -0.1), rock()),
            box(0.36, 0.04, 0.3, (-0.02, 0, -0.08), "fire", bevel=0),
            box(0.18, 0.54, 0.12, (0.17, 0, 0.13), dark()),
            box(0.12, 0.36, 0.12, (0.2, 0, -0.12), dark()),  # jaw
            moss((-0.08, 0.1, 0.27), 0.1)]
    for side in (-1, 1):
        head.append(box(0.05, 0.11, 0.07, (0.215, side * 0.12, 0.04), "fire", bevel=0))
    body.append(group(head, (0.38, 0, 0.66), (0, -PITCH + 0.05, 0)))
    for side in (-1, 1):
        body.append(box(0.56, 0.46, 0.46, (0.0, side * 0.56, 0.5), dark(), taper=0.78))
        body += sprouts((-0.02, side * 0.56, 0.96), side)
        body.append(arm(side, -0.22 * side * wave))
    body.append(rune((0.04, -0.775, 0.6), 0.16))  # carved into the near shoulder
    torso = group(body, (-0.05, 0, HIP + rise), (-0.03 * math.sin(2 * math.pi * p), PITCH, 0.06 * wave))

    legs = []
    for side, q in ((1, p), (-1, p + 0.5)):
        legs.append(leg((0, side * 0.26, HIP + rise), q, A, B, ANKLE, STRIDE, LIFT, thigh, shin, sole))
    # Pebbles trickling from the flank crack, a little lower each frame.
    pebbles = []
    for k in range(3):
        t = (p + k / 3) % 1.0
        pebbles.append(sphere(0.045 - 0.008 * k, (0.0 + 0.06 * t, -0.64 - 0.04 * t, HIP + 0.12 - 0.4 * t * t),
                              dark(), sub=1, scale=(1, 0.9, 0.8)))
    group([torso] + legs + pebbles, (-0.12, 0.1, 0), (0, 0, TURN))
