# Walk-cycle helpers for the big foes (golem, boss, warden): a foot path and a two-bone leg solver.
# Local frame: the foe walks toward +X, +Y is its left, Z is up. Limbs hang down from their joint.
import math
from kit import group

TURN = -math.radians(25)  # every foe turns this far toward the camera


def foot(q, stride, lift):
    """Ankle offset (x, z) at phase q: stance from +stride to -stride over the first half, swing after.
    Four frames give contact, mid-stance, push-off and passing."""
    q %= 1.0
    if q < 0.5:
        return stride * (1 - 4 * q), 0.0
    s = (q - 0.5) * 2
    return -stride + 2 * stride * s, lift * math.sin(math.pi * s)


def bob(q, height):
    """Body rise: lowest at contact, highest when the legs pass."""
    return height * math.sin(2 * math.pi * q) ** 2


def solve(hip, ankle, a, b):
    """Thigh and shin Y rotations (radians) so a thigh of length a and shin of length b reach the ankle
    from the hip with the knee forward. hip and ankle are (x, z)."""
    dx, dz = ankle[0] - hip[0], ankle[1] - hip[1]
    d = min(math.hypot(dx, dz), (a + b) * 0.999)
    phi = math.atan2(dx, -dz)  # angle from straight down, toward +X
    alpha = math.acos(max(-1, min(1, (a * a + d * d - b * b) / (2 * a * d))))
    beta = math.acos(max(-1, min(1, (b * b + d * d - a * a) / (2 * b * d))))
    thigh, shin = phi + alpha, phi - beta
    return -thigh, -(shin - thigh)


def leg(hip, q, a, b, ankle_h, stride, lift, thigh, shin, sole):
    """Build one posed leg. thigh/shin/sole are callables returning parts in joint space:
    thigh() hangs from (0,0,0) to (0,0,-a), shin() from 0 to -b, sole() has the ankle at 0 and
    the sole at -ankle_h. hip is (x, y, z) in the root frame."""
    fx, fz = foot(q, stride, lift)
    ankle = (hip[0] + fx, fz + ankle_h)
    t, s = solve((hip[0], hip[2]), ankle, a, b)
    f = group(sole(), (0, 0, -b), (0, -(t + s), 0))
    sh = group(shin() + [f], (0, 0, -a), (0, s, 0))
    return group(thigh() + [sh], hip, (0, t, 0))


def selftest():
    t, s = solve((0, 1), (0.3, 0.2), 0.45, 0.45)
    # Forward kinematics with the same convention: direction of a rot r about Y is (-sin r, -cos r).
    kx, kz = -math.sin(t) * 0.45, 1 - math.cos(t) * 0.45
    fx, fz = kx - math.sin(t + s) * 0.45, kz - math.cos(t + s) * 0.45
    assert abs(fx - 0.3) < 1e-6 and abs(fz - 0.2) < 1e-6, (fx, fz)
    assert kx > 0.15  # knee ahead of the hip-ankle line


def plain(name):
    """The kit material without its masonry courses: a creature is rough rock, not a wall."""
    import bpy
    import kit
    m = bpy.data.materials.get("p_" + name)
    if m:
        return m
    m = kit.mat(name).copy()
    m.name = "p_" + name
    for n in m.node_tree.nodes:
        if n.type == "TEX_BRICK":
            n.inputs["Mortar Size"].default_value = 0.0
            n.inputs["Color2"].default_value = (1, 1, 1, 1)
    return m


def crack(length, width, seed, kinks=6):
    """An irregular crack outline (x, z pairs) running up from (0, 0): a jagged band that tapers at
    both ends, for kit.poly."""
    import random
    rnd = random.Random(seed)
    spine = [(0.0, 0.0)]
    for k in range(1, kinks + 1):
        spine.append((rnd.uniform(-0.35, 0.35) * length / kinks * 2, length * k / kinks))
    left, right = [], []
    for k, (x, z) in enumerate(spine):
        w = width * math.sin(math.pi * k / kinks) * rnd.uniform(0.6, 1.2) + 0.004
        left.append((x - w, z))
        right.append((x + w, z))
    return left + right[::-1]
