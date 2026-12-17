# Mender: a grey-bearded herbalist in a leaf-trimmed green hood and a bark-brown mantle. A satchel
# stuffed with herbs on a strap, vials on the belt, and a crooked staff topped with a glowing herb
# bundle that marks it as the healer. Steady, upright walk; satchel, hem and bundle swing behind.
import math
from kit import box, cyl, cone, sphere, beam, group
from foes.walkrig import chain, ik, finish, tone, skirt, glow

FRAME = (128, 128, 1.5, 15)
FRAMES = 4
SHADOW = 0.45

L1, L2, ANKLE = 0.25, 0.25, 0.09
STRIDE = 0.15
ROBE_HEM = [0.02, 0.07, 0.03, 0.09, 0.04, 0.1, 0.05, 0.11, 0.05, 0.1, 0.04, 0.08, 0.03, 0.06]
MANTLE_HEM = [0.02, 0.08, 0.03, 0.1, 0.04, 0.12, 0.05, 0.11, 0.04, 0.09]


def skin():
    return tone("skin_human", 0xC4946C)


def robe():
    """Undyed, sun-faded linen: warm against the grass where a green robe would vanish."""
    return tone("mender_robe", 0x8C7048, "cloth")


def leg(y, step, hip_z):
    x = (STRIDE, 0.0, -STRIDE, 0.02)[step]
    lift = (0.0, 0.0, 0.0, 0.1)[step]
    thigh = [box(0.15, 0.15, L1 + 0.04, (0, 0, -L1 - 0.02), "timber_dark")]
    shin = [box(0.12, 0.12, L2, (0, 0, -L2), "timber_dark"),
            box(0.14, 0.14, 0.12, (0, 0, -L2 + 0.0), "leather", taper=1.15, bevel=0.02)]  # boot cuff
    boot = [box(0.24, 0.15, 0.09, (0.04, 0, -ANKLE), "leather"),
            box(0.08, 0.155, 0.03, (-0.06, 0, -ANKLE), "timber_dark", bevel=0.008)]  # heel
    return chain((0, y, hip_z), [(thigh, L1), (shin, L2), (boot, 0)], ik((0, hip_z), (x, ANKLE + lift), L1, L2))


def staff(lean):
    """Crooked staff, built upright from the grip: a fork at the top cradles the glowing bundle."""
    top = 0.2  # everything above the grip is raised so the bundle clears the hood
    parts = [beam((0, 0, -0.62), (0, 0, 0.5 + top), 0.045, material="timber_dark"),
             beam((0, 0, 0.5 + top), (0.07, 0, 0.66 + top), 0.04, material="timber_dark"),
             beam((0, 0, 0.5 + top), (-0.07, 0, 0.64 + top), 0.035, material="timber_dark"),
             box(0.06, 0.06, 0.08, (0, 0, 0.36 + top), "plank", bevel=0.01),  # twine binding
             box(0.055, 0.055, 0.1, (0, 0, -0.06), "leather", bevel=0.01),  # grip wrap
             sphere(0.06, (0.0, 0, 0.62 + top), glow("mender_heal", 0x9CF08A, 2.2), sub=1)]
    for k, (dx, dy, dz, a) in enumerate(((0.06, -0.03, 0.58, 30), (-0.06, 0.02, 0.6, -35), (0.0, -0.05, 0.66, 5),
                                         (0.03, 0.05, 0.64, 15), (-0.03, -0.04, 0.55, -60))):
        parts.append(cone(0.035, 0.15, (dx, dy, dz + top), ("leaf", "leaf_light", "moss")[k % 3], n=3,
                          rot=(0, math.radians(a), 0)))
    # Two dried sprigs hanging from the fork on twine.
    for dx in (-0.06, 0.07):
        parts.append(beam((dx, 0, 0.62 + top), (dx, 0, 0.5 + top), 0.012, material="plank"))
        parts.append(cone(0.03, 0.09, (dx, 0, 0.5 + top), "moss", n=3, rot=(math.pi, 0, 0)))
    return group(parts, (0.0, 0, -0.03), (0, math.radians(lean), 0))


def arm(side, upper, lower, carry=False, lean=0.0):
    up = [cyl(0.075, 0.24, (0, 0, -0.23), robe(), n=6, top=0.07)]
    fore = [cyl(0.095, 0.2, (0, 0, -0.2), robe(), n=6, top=0.06),
            cyl(0.1, 0.035, (0, 0, -0.2), "bark", n=6, bevel=0.008)]  # cuff
    hand = [sphere(0.06, (0, 0, -0.03), skin(), sub=1, scale=(1, 1, 1.15))]
    if carry:
        hand.append(staff(upper + lower - lean + 6))  # undo the arm's swing so the staff stays upright
    return chain((0.0, side * 0.21, 0.36), [(up, 0.2), (fore, 0.18), (hand, 0)], (upper, lower, 0))


def head(nod):
    leaves = []
    for k in range(7):  # leaf trim round the hood's face opening
        a = math.radians(-80 + k * 160 / 6)
        leaves.append(cone(0.04, 0.11, (0.15, math.sin(a) * 0.2, 0.15 + math.cos(a) * 0.17),
                           ("leaf", "leaf_light")[k % 2], n=3, rot=(0, math.radians(90), a)))
    parts = [box(0.3, 0.28, 0.3, (0.04, 0, 0.0), skin(), taper=0.9, bevel=0.05),
             cone(0.04, 0.09, (0.19, 0, 0.12), skin(), n=4, rot=(0, math.radians(100), 0)),
             # Beard spilling out of the hood.
             box(0.18, 0.26, 0.16, (0.13, 0, -0.08), "bone", taper=0.6, bevel=0.03),
             cone(0.09, 0.14, (0.16, 0, -0.08), "bone", n=4, rot=(math.pi, math.radians(-25), 0)),
             box(0.36, 0.4, 0.36, (-0.03, 0, 0.0), "cloth_green", taper=0.72, bevel=0.06),
             box(0.04, 0.42, 0.32, (0.13, 0, 0.0), "leaf", taper=0.78, bevel=0.015),
             group([cone(0.12, 0.28, (0, 0, 0), "cloth_green", n=6)], (-0.1, 0, 0.28), (0, math.radians(-80), 0))]
    for s in (-1, 1):
        parts.append(box(0.025, 0.04, 0.03, (0.19, s * 0.06, 0.16), "iron_dark", bevel=0.006))
        parts.append(box(0.04, 0.07, 0.025, (0.18, s * 0.065, 0.195), "bone", bevel=0.006))  # bushy brows
    return group(parts + leaves, (0.05, 0, 0.38), (0, math.radians(nod), math.radians(-20)))


def belt():
    out = [cyl(0.2, 0.06, (0, 0, 0.0), "leather", n=8, top=0.2, bevel=0.01),
           box(0.04, 0.07, 0.07, (0.2, 0, -0.005), "brass", bevel=0.01)]
    for k, a in enumerate((-60, -95, -125)):  # vials on the near side
        t = math.radians(a)
        x, y = math.cos(t) * 0.21, math.sin(t) * 0.21
        out += [cyl(0.03, 0.09, (x, y, -0.07), ("leaf_light", "ice_deep", "cloth_red")[k], n=6, bevel=0.005),
                cyl(0.018, 0.03, (x, y, 0.02), "plank", n=6, bevel=0)]
    return out


def satchel(swing):
    parts = [box(0.2, 0.1, 0.18, (0, 0, -0.2), "leather", bevel=0.03),
             box(0.21, 0.11, 0.07, (0, 0, -0.08), "timber_dark", bevel=0.015),  # flap
             sphere(0.02, (0.0, -0.06, -0.1), "brass"),
             cone(0.035, 0.14, (-0.05, 0, -0.04), "leaf_light", n=3, rot=(0, math.radians(-20), 0)),
             cone(0.03, 0.12, (0.02, 0.02, -0.04), "leaf", n=3, rot=(0, math.radians(15), 0))]
    return group(parts, (-0.04, -0.2, 0.04), (0, math.radians(swing), 0))


def build(frame):
    p = frame / FRAMES
    s = math.cos(2 * math.pi * p)  # +1 when the near leg reaches forward
    lag = math.sin(2 * math.pi * p)
    hip_z = (0.54, 0.575, 0.54, 0.575)[frame]
    leg(-0.1, frame % 4, hip_z)
    leg(0.1, (frame + 2) % 4, hip_z)
    lean = 6
    torso = [skirt(0.19, 0.1, 0.27, -0.24, ROBE_HEM, 0.12 + 0.05 * lag, robe(), n_top=7),
             box(0.32, 0.32, 0.36, (0.0, 0, 0.02), robe(), taper=1.05, bevel=0.05),
             skirt(0.17, 0.44, 0.27, 0.24, MANTLE_HEM, 0.1 + 0.04 * lag, "cloth_green", n_top=5, spin=0.3),
             # Satchel strap from the far shoulder across the chest to the near hip.
             beam((0.1, 0.15, 0.38), (0.15, -0.17, 0.06), 0.035, d=0.03, material="timber_dark"),
             satchel(10 * lag),
             head(-lean * 0.6 + 3 * s * s),
             arm(-1, 44 - 6 * s, 50, carry=True, lean=lean),
             arm(1, 24 * s, 25)] + belt()
    group(torso, (0, 0, hip_z), (0, math.radians(lean), 0))
    finish()
