# Wolf: a long, low grey runner with a spiky dark mane down its back, a pale ruff, scarred snarling
# muzzle and a bushy dark-tipped tail. Rotary gallop: stretch, front landing, gather, hind push.
import math
from kit import box, cyl, cone, sphere, group
from foes.walkrig import chain, finish, tone

FRAME = (128, 128, 2.4, 15)
FRAMES = 4
SHADOW = 0.6

# Per frame: front (upper, lower), hind (thigh, shin, hock), body pitch, spine flex, lift, tail.
POSES = [
    ((52, 14), (-42, -32, 24), 3, -8, 0.13, -4),  # stretched out, all four feet off the ground
    ((14, -4), (28, -86, 58), -7, 2, 0.0, 14),     # front feet land
    ((-50, -14), (70, -80, 48), -1, 16, 0.07, 6),  # gathered, hind feet reach under the belly
    ((50, -100), (-14, -46, 40), 8, 4, 0.0, -12),  # hind feet push, front feet fold forward
]


def paw():
    out = [box(0.17, 0.13, 0.07, (0.03, 0, -0.07), "fur_dark")]
    for dy in (-0.04, 0, 0.04):
        out.append(cone(0.018, 0.05, (0.11, dy, -0.05), "bone", n=3, rot=(0, math.radians(115), 0)))
    return out


def front_leg(y, upper, lower):
    up = [box(0.17, 0.15, 0.32, (0, 0, -0.29), "fur", taper=1.25),
          cone(0.05, 0.13, (-0.06, 0, -0.24), "fur", n=4, rot=(0, math.radians(-120), 0))]  # elbow tuft
    low = [box(0.1, 0.1, 0.26, (0, 0, -0.25), "fur")]
    return chain((0.3, y, -0.3), [(up, 0.26), (low, 0.24), (paw(), 0)], (upper, lower, -(upper + lower)))


def hind_leg(y, thigh, shin, hock):
    th = [box(0.22, 0.17, 0.34, (0, 0, -0.31), "fur", taper=1.3)]
    sh = [box(0.11, 0.1, 0.28, (0, 0, -0.26), "fur"),
          cone(0.04, 0.1, (-0.03, 0, -0.2), "fur_dark", n=4, rot=(0, math.radians(-125), 0))]  # hock tuft
    mt = [box(0.09, 0.09, 0.15, (0, 0, -0.15), "fur")]
    return chain((-0.4, y, -0.2), [(th, 0.28), (sh, 0.26), (mt, 0.15), (paw(), 0)],
                 (thigh, shin, hock, -(thigh + shin + hock)))


def head(open_jaw):
    light = tone("fur_light", 0xA8A4AE)
    mouth = tone("wolf_mouth", 0x5E2A2E)
    jaw = group([box(0.22, 0.12, 0.05, (0.12, 0, -0.05), light),
                 box(0.17, 0.08, 0.03, (0.12, 0, 0.0), mouth, bevel=0.005)]
                + [cone(0.016, 0.045, (0.2, s * 0.04, -0.005), "bone", n=3) for s in (-1, 1)],
                (0.07, 0, -0.1), (0, math.radians(open_jaw), 0))
    parts = [box(0.3, 0.27, 0.22, (0, 0, -0.1), "fur", taper=0.85),
             box(0.24, 0.15, 0.11, (0.24, 0, -0.08), "fur", taper=0.85),
             box(0.14, 0.11, 0.03, (0.26, 0, 0.025), "fur_dark", bevel=0.008),  # dark bridge of the nose
             box(0.06, 0.09, 0.06, (0.36, 0, -0.04), "iron_dark", bevel=0.015),
             box(0.17, 0.1, 0.03, (0.25, 0, -0.1), mouth, bevel=0.005),
             # A pale scar across the near cheek of the muzzle.
             box(0.13, 0.008, 0.014, (0.2, -0.074, -0.04), light, rot=(0, math.radians(-28), 0), bevel=0),
             jaw]
    for s in (-1, 1):
        parts += [box(0.06, 0.03, 0.035, (0.13, s * 0.125, -0.02), "eye", rot=(0, math.radians(-12), 0), bevel=0.006),
                  box(0.09, 0.05, 0.03, (0.12, s * 0.115, 0.015), "fur_dark", rot=(0, math.radians(-15), 0), bevel=0.006),
                  cone(0.085, 0.24, (-0.06, s * 0.085, 0.07), "fur_dark", n=4, rot=(0, math.radians(-30), 0)),
                  cone(0.018, 0.06, (0.31, s * 0.045, -0.06), "bone", n=3, rot=(math.pi, 0, 0)),
                  # Cheek ruff sweeping back.
                  cone(0.07, 0.2, (-0.06, s * 0.12, -0.16), light, n=4, rot=(s * math.radians(20), math.radians(-105), 0))]
    return parts


def mane(spikes):
    """Dark fur ridges along the spine, (x, z, size) each, swept back."""
    return [cone(r, r * 2.8, (x, 0, z), "fur_dark", n=4, rot=(0, math.radians(-50), 0)) for x, z, r in spikes]


def tail(swing):
    base = [cyl(0.13, 0.22, (0, 0, -0.23), "fur", n=6, top=0.065)]
    mid = [cyl(0.12, 0.18, (0, 0, -0.18), "fur", n=6, top=0.13),
           cone(0.05, 0.14, (0, 0.0, -0.12), "fur_dark", n=4, rot=(0, math.radians(-150), 0))]
    tip = [cone(0.12, 0.24, (0, 0, 0.0), "fur_dark", n=6, rot=(math.pi, 0, 0))]
    return chain((-0.58, 0, -0.1), [(base, 0.22), (mid, 0.18), (tip, 0)], (-100 + swing, 12 - swing * 0.6, 10 - swing))


def build(frame):
    (fu, fl), (ht, hs, hh), pitch, flex, lift, tswing = POSES[frame]
    (pu, pl), (pt, ps, ph), *_ = POSES[frame - 1]
    lag = lambda a, b: 0.65 * a + 0.35 * b  # the far legs trail the near ones a little
    light = tone("fur_light", 0xA8A4AE)

    chest = [box(0.46, 0.36, 0.5, (0.22, 0, -0.46), "fur", taper=0.85, bevel=0.08),
             box(0.32, 0.38, 0.2, (0.24, 0, -0.12), "fur", taper=0.75, bevel=0.06),
             box(0.2, 0.3, 0.36, (0.42, 0, -0.44), light, taper=0.7, bevel=0.06),
             box(0.42, 0.26, 0.06, (0.2, 0, 0.04), "fur_dark", taper=0.8, bevel=0.025),
             box(0.28, 0.28, 0.36, (0.42, 0, -0.22), "fur", rot=(0, math.radians(50), 0), bevel=0.07),
             group(head(14 + 6 * (frame % 2)), (0.66, 0, 0.1), (0, math.radians(pitch * 0.7 + 2), math.radians(-14)), 1.32),
             front_leg(-0.13, fu, fl), front_leg(0.13, lag(fu, pu), lag(fl, pl))]
    chest += mane([(0.54, 0.12, 0.12), (0.44, 0.1, 0.15), (0.33, 0.08, 0.16), (0.22, 0.07, 0.14), (0.11, 0.05, 0.11)])
    for side in (-1, 1):  # side tufts of the ruff
        chest.append(cone(0.07, 0.22, (0.4, side * 0.12, -0.1), "fur_dark", n=4,
                          rot=(side * math.radians(35), math.radians(-115), 0)))
    hips = [box(0.32, 0.27, 0.28, (-0.1, 0, -0.27), "fur", taper=1.15, bevel=0.07),
            box(0.38, 0.34, 0.38, (-0.38, 0, -0.34), "fur", taper=0.85, bevel=0.08),
            box(0.6, 0.26, 0.06, (-0.27, 0, -0.01), "fur_dark", taper=0.8, bevel=0.025),
            tail(tswing),
            hind_leg(-0.13, ht, hs, hh), hind_leg(0.13, lag(ht, pt), lag(hs, ps), lag(hh, ph))]
    hips += mane([(-0.04, 0.02, 0.075), (-0.18, 0.02, 0.07), (-0.32, 0.03, 0.065), (-0.46, 0.02, 0.055)])
    body = [group(chest, rot=(0, math.radians(flex / 2), 0)), group(hips, rot=(0, -math.radians(flex / 2), 0))]
    group(body, (0.0, 0, 0.9), (0, -math.radians(pitch), 0))
    finish(lift)
