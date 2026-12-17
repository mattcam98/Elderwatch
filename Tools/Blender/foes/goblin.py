# Goblin: a small hunched raider in a patched red hood, big swept ears, bone trinkets and a chipped
# cleaver held low and forward. Quick crouched scurry; pouches, ears and hood tip swing behind.
import math
from kit import box, cyl, cone, sphere, poly, beam, group, rivets
from foes.walkrig import chain, ik, finish

FRAME = (128, 128, 1.5, 15)
FRAMES = 4
SHADOW = 0.42

L1, L2, ANKLE = 0.19, 0.2, 0.09  # thigh, shin, ankle height above the sole
STRIDE = 0.16
LEAN = 16


def leg(y, step, hip_z):
    x = (STRIDE, 0.0, -STRIDE, 0.03)[step]
    lift = (0.0, 0.0, 0.0, 0.12)[step]
    swings = ik((0, hip_z), (x, ANKLE + lift), L1, L2)
    thigh = [box(0.14, 0.14, L1 + 0.05, (0, 0, -L1 - 0.02), "leather"),
             box(0.15, 0.15, 0.04, (0, 0, -L1 + 0.02), "timber_dark", bevel=0.01)]  # ragged hem
    shin = [box(0.1, 0.1, L2, (0, 0, -L2), "skin_goblin"),
            box(0.115, 0.115, 0.035, (0, 0, -L2 * 0.55), "leather", bevel=0.008)]  # shin wrap
    boot = [box(0.25, 0.15, 0.09, (0.04, 0, -ANKLE), "timber_dark"),
            cone(0.06, 0.1, (0.16, 0, -ANKLE + 0.045), "timber_dark", n=4, rot=(0, math.radians(70), 0)),
            cyl(0.085, 0.06, (0, 0, -0.035), "leather", n=6)]
    return chain((0, y, hip_z), [(thigh, L1), (shin, L2), (boot, 0)], swings)


def cleaver():
    """Chipped cleaver in hand space: grip along +X, the blade hanging below the spine (-Z)."""
    edge = [(0.12, -0.16), (0.2, -0.2), (0.23, -0.17), (0.26, -0.21), (0.4, -0.22), (0.43, -0.185),
            (0.46, -0.22), (0.56, -0.2), (0.565, -0.16), (0.13, -0.125)]
    return ([beam((-0.08, 0, 0), (0.15, 0, 0), 0.05, material="timber_dark"),
             box(0.04, 0.065, 0.07, (0.13, 0, -0.035), "iron_dark", bevel=0.01),
             poly([(0.12, 0.035), (0.52, 0.055), (0.585, -0.02), (0.565, -0.16), (0.13, -0.125)], 0.04,
                  (0, 0, 0), "iron"),
             poly(edge, 0.05, (0, 0, 0), "stone_cool"),
             cyl(0.025, 0.06, (0.5, 0.03, -0.01), "iron_dark", n=6, rot=(math.pi / 2, 0, 0), bevel=0)]
            + rivets([(0.2, -0.025, -0.02), (0.3, -0.025, -0.01)], 0.016))


def arm(side, upper, lower, weapon=False, grip=0):
    up = [box(0.1, 0.1, 0.2, (0, 0, -0.18), "skin_goblin")]
    if weapon:
        up += [box(0.17, 0.17, 0.08, (0, 0, -0.04), "iron"),
               cone(0.04, 0.1, (0, -0.06, 0.03), "iron_dark", n=4)]
    fore = [box(0.09, 0.09, 0.15, (0, 0, -0.15), "skin_goblin"),
            box(0.115, 0.115, 0.07, (0, 0, -0.13), "leather")]
    hand = [sphere(0.075, (0, 0, -0.02), "skin_goblin", sub=1),
            box(0.08, 0.13, 0.035, (0.0, 0, -0.03), "plank", bevel=0.006)]  # knuckle wrap
    if weapon:
        hand.append(group(cleaver(), (0, 0, -0.03), (0, -math.radians(grip), 0)))
    return chain((0, side * 0.21, 0.29), [(up, 0.17), (fore, 0.15), (hand, 0)], (upper, lower, 0))


def ear(s, flap):
    """Long leaf ear swept back and out, tip raised. s = -1 near side, +1 far side."""
    yaw = (55 if s < 0 else 10) + flap
    return group([poly([(0, 0.04), (-0.36, 0.2), (-0.3, 0.14), (-0.06, -0.07)], 0.035, (0, 0, 0),
                       "skin_goblin", bevel=0.01),
                  poly([(-0.05, 0.03), (-0.26, 0.14), (-0.08, -0.02)], 0.045, (0, 0, 0), "moss")],
                 (-0.02, s * 0.17, 0.14), (math.radians(-s * flap * 0.5), 0, math.radians(yaw)))


def hood(tip):
    """A deep hood around the skull: the face pokes out of its front rim, the ears through its sides."""
    return [box(0.4, 0.44, 0.34, (-0.045, 0, 0.05), "cloth_red", taper=0.78, bevel=0.06),
            box(0.05, 0.46, 0.3, (0.14, 0, 0.05), "roof_red", taper=0.8, bevel=0.02),
            group([cone(0.13, 0.36, (0, 0, 0), "cloth_red", n=6)], (-0.13, 0, 0.27), (0, -math.radians(58 + tip), 0)),
            # Patches stitched over the near side: a leather square and a faded red one.
            box(0.11, 0.012, 0.09, (-0.02, -0.215, 0.14), "leather", rot=(math.radians(-8), 0, 0), bevel=0.003),
            box(0.07, 0.012, 0.06, (-0.14, -0.2, 0.25), "roof_red", rot=(math.radians(-12), 0, 0.25), bevel=0.003)]


def head(nod, flap, tip):
    parts = [box(0.4, 0.38, 0.32, (0.04, 0, 0.0), "skin_goblin", taper=0.88, bevel=0.06),
             box(0.32, 0.36, 0.08, (0.07, 0, -0.04), "skin_goblin", bevel=0.03),
             cone(0.06, 0.19, (0.22, 0, 0.12), "skin_goblin", n=4, rot=(0, math.radians(104), 0)),
             box(0.055, 0.34, 0.045, (0.215, 0, 0.2), "moss", rot=(0, math.radians(-12), 0)),
             box(0.03, 0.26, 0.04, (0.235, 0, 0.035), "iron_dark", bevel=0.008),
             ear(-1, flap), ear(1, -flap)] + hood(tip)
    for s in (-1, 1):
        parts += [box(0.04, 0.07, 0.055, (0.225, s * 0.09, 0.13), "eye", bevel=0.01),
                  cone(0.024, 0.06, (0.245, s * 0.075, 0.03), "bone", n=3)]
    parts.append(cone(0.02, 0.045, (0.25, 0.0, 0.075), "bone", n=3, rot=(math.pi, 0, 0)))
    return group(parts, (0.07, 0, 0.32), (0, -math.radians(nod), math.radians(-18)))


def trinkets():
    """A cord of teeth and a little skull at the collar."""
    out = [cyl(0.19, 0.03, (0.02, 0, 0.255), "timber_dark", n=6, top=0.19, bevel=0.005)]
    for k, a in enumerate((-40, -15, 10, 35)):
        r = math.radians(a)
        out.append(cone(0.025, 0.07, (0.02 + math.cos(r) * 0.19, math.sin(r) * 0.19, 0.27), "bone", n=3,
                        rot=(math.pi, 0, 0)))
    out.append(sphere(0.04, (0.2, -0.04, 0.2), "bone", sub=1, scale=(0.9, 1, 1.1)))
    return out


def pouch(at, swing, size=0.1):
    return group([box(size, size * 0.8, size * 1.05, (0, 0, -size * 1.1), "leather"),
                  box(size * 1.06, size * 0.86, size * 0.35, (0, 0, -size * 0.4), "timber_dark", bevel=0.01),
                  sphere(0.016, (size * 0.5, 0, -size * 0.35), "brass")],
                 at, (0, -math.radians(swing), 0))


def build(frame):
    p = frame / FRAMES
    s = math.cos(2 * math.pi * p)  # +1 when the near leg reaches forward
    lag = math.sin(2 * math.pi * p)  # trailing parts lag a quarter cycle behind the body
    hip_z = (0.335, 0.375, 0.335, 0.375)[frame]
    leg(-0.1, frame % 4, hip_z)
    leg(0.1, (frame + 2) % 4, hip_z)
    torso = [box(0.3, 0.28, 0.12, (0, 0, -0.05), "leather"),
             box(0.32, 0.3, 0.27, (0.01, 0, 0.04), "leather", taper=1.15),
             box(0.35, 0.33, 0.06, (0.0, 0, 0.05), "timber_dark"),
             box(0.04, 0.08, 0.07, (0.185, 0, 0.045), "brass", bevel=0.01),
             cyl(0.25, 0.1, (0.0, 0, 0.27), "cloth_red", n=6, top=0.16),
             pouch((0.02, -0.18, 0.08), 12 * lag - 4 * s, 0.1),
             pouch((-0.13, -0.12, 0.07), 14 * lag, 0.085),
             head(LEAN * 0.6 - 3 * s * s, 8 * lag, 10 * s * s - 5),
             arm(-1, 42 - 8 * s, 70, weapon=True, grip=-68),
             arm(1, 30 * s + 28, 45)] + trinkets()
    group(torso, (0, 0, hip_z), (0, math.radians(LEAN + 3 * (1 - s * s)), 0))
    finish().location.x = -0.12  # the hunched mass leans forward: centre it over the feet
