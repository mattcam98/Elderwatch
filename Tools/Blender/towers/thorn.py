# Thorn: a round mossy stone tower grown through by a gnarled trunk, under a shaggy moss roof.
# Blight (path A) grows spore pods, rot toadstools and a withering bloom. Briar (path B) wraps the
# tower in thorn vines, rings the footing with thorns and arches great strangling roots over the roof.
import math
from mathutils import Vector
from kit import box, cyl, cone, sphere, poly, group, rivets, lantern, ivy, moss, rubble, barrel

TOP = 1.64   # top of the stone body
EAVE = 1.7   # underside of the moss eave
APEX = 2.7  # tip of the roof cone
OCT = math.pi / 8  # turn octagons so a flat face points at the camera


def seg(a, b, r0, r1=None, material="bark", n=6):
    """Tapered prism from point a to point b."""
    a, b = Vector(a), Vector(b)
    r1 = r0 if r1 is None else r1
    ob = cyl(r0, (b - a).length, (0, 0, 0), material, n=n, top=r1, bevel=min(0.02, r1 * 0.3))
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
    ob.location = a
    return ob


def limb(points, r0, r1, material="bark", n=6):
    """A gnarled branch through `points`, tapering r0 to r1, with knuckles hiding each joint."""
    k = len(points) - 1
    out = []
    for i in range(k):
        ra, rb = r0 + (r1 - r0) * i / k, r0 + (r1 - r0) * (i + 1) / k
        out.append(seg(points[i], points[i + 1], ra, rb, material, n))
        if i:
            out.append(sphere(ra, points[i], material, sub=1))
    return out


def spike(at, d, length, r, material="bone", n=4):
    """A thorn at `at` pointing along d."""
    ob = cone(r, length, (0, 0, 0), material, n=n)
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(Vector(d).normalized())
    ob.location = at
    return ob


def clump(r, at, material="leaf", flat=0.7):
    return sphere(r, at, material, sub=1, scale=(1, 1, flat))


def wall_r(z):
    """Apothem of the tapered stone body at height z: where the flat wall faces sit."""
    r = 0.66 + (0.56 - 0.66) * (z - 0.18) / (TOP - 0.18)
    return r * math.cos(OCT)


def base(crown=True):
    cyl(0.92, 0.2, (0, 0, 0), "stone_dark", n=8, top=0.86)
    cyl(0.9, 0.06, (0, 0, 0.2), "moss", n=8, top=0.84, bevel=0.01)
    cyl(0.66, TOP - 0.18, (0, 0, 0.18), "stone", n=8, top=0.56, spin=OCT)
    for z in (0.62, 1.12):
        cyl(wall_r(z) / math.cos(OCT) + 0.03, 0.07, (0, 0, z), "stone_dark", n=8, spin=OCT, bevel=0.015)
    # Jutting stones break the wall into courses.
    for ang, z in ((-2.3, 0.35), (-0.9, 0.82), (-1.9, 1.25), (-0.4, 0.3), (2.6, 0.9)):
        r = wall_r(z)
        box(0.22, 0.12, 0.16, (math.cos(ang) * r, math.sin(ang) * r, z), "stone_dark", rot=(0, 0, ang + math.pi / 2), bevel=0.025)
    # Arched oak door, and a round window glowing with blight above it.
    y = -wall_r(0.4)
    box(0.36, 0.06, 0.4, (0, y + 0.01, 0.2), "timber_dark", bevel=0.01)
    cyl(0.18, 0.06, (0, y + 0.04, 0.6), "timber_dark", n=8, rot=(math.pi / 2, 0, 0))
    box(0.26, 0.07, 0.34, (0, y - 0.005, 0.22), "timber", bevel=0.01)
    cyl(0.13, 0.07, (0, y + 0.03, 0.56), "timber", n=8, rot=(math.pi / 2, 0, 0))
    y = -wall_r(1.38)
    cyl(0.13, 0.06, (0, y + 0.03, 1.38), "timber_dark", n=8, rot=(math.pi / 2, 0, 0))
    cyl(0.08, 0.07, (0, y + 0.02, 1.38), "blight", n=8, rot=(math.pi / 2, 0, 0))
    # Lived-in details: iron straps on the door, a blight lantern, ivy, moss, rubble and a sap barrel.
    y = -wall_r(0.4)
    for z in (0.3, 0.46):
        box(0.28, 0.02, 0.035, (0, y - 0.045, z), "iron_dark", bevel=0.005)
    rivets([(x, y - 0.06, z + 0.018) for z in (0.3, 0.46) for x in (-0.1, 0.1)], 0.018)
    box(0.04, 0.2, 0.03, (-0.32, y - 0.06, 0.82), "iron_dark", bevel=0.005)
    lantern((-0.32, y - 0.17, 0.62), glow="blight", scale=0.9)
    seg((-0.32, y - 0.17, 0.82), (-0.32, y - 0.17, 0.78), 0.012, 0.012, "iron_dark", n=4)
    ivy([(-0.42 + 0.02 * k, -wall_r(0.3 + 0.17 * k) + 0.05, 0.3 + 0.17 * k) for k in range(6)])
    ivy([(0.5, -0.24, 1.0), (0.44, -0.32, 1.2), (0.36, -0.4, 1.4)])
    for a in (-2.6, -1.0, 1.9, 2.8):
        moss((math.cos(a) * 0.78, math.sin(a) * 0.78, 0.22), 0.13)
    rubble((0, 0, 0), 0.94, 6, seed=5)
    barrel((0.86, -0.72, 0), 0.12, 0.28, "bark")
    cyl(0.1, 0.03, (0.86, -0.72, 0.28), "timber_dark", n=10, bevel=0.005)
    # Shaggy moss roof: a thick eave, a cone and leaf tufts along the rim.
    cyl(0.68, 0.08, (0, 0, TOP - 0.02), "timber_dark", n=8, spin=OCT, bevel=0.015)
    cyl(1.02, 0.16, (0, 0, EAVE), "roof_moss", n=8, top=0.94, spin=OCT)
    # Two frustums under the cone round it into a haystack dome, unlike the Archer's straight pyramid.
    cyl(0.94, 0.3, (0, 0, EAVE + 0.14), "roof_moss", n=8, top=0.78, spin=OCT)
    cyl(0.78, 0.26, (0, 0, EAVE + 0.44), "roof_moss", n=8, top=0.52, spin=OCT)
    cone(0.52, APEX - EAVE - 0.7, (0, 0, EAVE + 0.7), "roof_moss", n=8, spin=OCT)
    for k, (a, z, r) in enumerate(((-2.2, 0.32, 0.13), (-0.7, 0.48, 0.12), (2.0, 0.6, 0.12), (-1.5, 0.75, 0.1))):
        rr = 0.86 - (z - 0.14) * 0.62
        clump(r, (math.cos(a) * rr, math.sin(a) * rr, EAVE + z), "leaf_light" if k % 2 else "leaf", 0.6)
    for k in range(8):
        a = OCT + k * math.pi / 4 + 0.2
        clump(0.15, (math.cos(a) * 0.95, math.sin(a) * 0.95, EAVE + 0.08), "leaf_light" if k % 2 else "leaf", 0.6)
    # The trunk climbs the right flank, roots flaring over the footing, and breaks out of the roof.
    limb([(0.8, -0.05, 0.02), (0.76, 0.05, 0.6), (0.66, 0.14, 1.2), (0.58, 0.16, 1.76)], 0.19, 0.15)
    for p in ((1.05, -0.32, 0.03), (1.02, 0.3, 0.03)):
        limb([p, (0.82, 0.0, 0.25)], 0.08, 0.13)
    top = [(0.3, 0.12, 2.32), (0.14, 0.06, 2.74)]
    limb(top, 0.13, 0.1)
    if crown:
        limb([(0.14, 0.06, 2.74), (0.44, 0.0, 3.0)], 0.09, 0.06)
        limb([(0.14, 0.06, 2.74), (-0.14, 0.08, 3.04)], 0.09, 0.06)
        clump(0.26, (0.48, 0.0, 3.06), "leaf")
        clump(0.22, (-0.18, 0.08, 3.1), "leaf_light")
        clump(0.17, (0.16, 0.12, 3.2), "leaf")


def blight(rank):
    if rank >= 1:
        # Virulence: a branch off the trunk hung with swollen, faintly glowing spore pods.
        limb([(0.68, 0.12, 1.26), (0.98, -0.1, 1.42), (1.24, -0.2, 1.38)], 0.08, 0.05)
        for x, y, z, s in ((0.96, -0.14, 1.16, 1.0), (1.22, -0.24, 1.14, 0.9)):
            seg((x, y, z + 0.24 * s), (x, y, z + 0.1), 0.025, 0.025, "bark", n=4)
            sphere(0.16 * s, (x, y, z), "violet", sub=1, scale=(1, 1, 1.3))
            sphere(0.065 * s, (x, y - 0.03, z - 0.18 * s), "blight", sub=1)
    if rank >= 2:
        # Rot: a great toadstool shouldering out of the footing, bracket fungus up the wall.
        limb([(-0.78, 0.12, 0.18), (-1.0, 0.08, 1.1), (-1.08, 0.04, 2.06)], 0.12, 0.09, "bone")
        cyl(0.3, 0.05, (-1.08, 0.04, 2.04), "bone", n=8, bevel=0.01)
        cyl(0.42, 0.1, (-1.08, 0.04, 2.08), "roof_red", n=8, top=0.38)
        cone(0.38, 0.28, (-1.08, 0.04, 2.18), "roof_red", n=8)
        for dx, dy, dz in ((-0.16, -0.26, 2.2), (0.14, -0.27, 2.18), (-0.02, -0.15, 2.33), (-0.3, -0.06, 2.21)):
            sphere(0.05, (-1.08 + dx, 0.04 + dy, dz), "ivory", sub=1, scale=(1, 1, 0.5))
        for ang, z, r in ((-2.5, 0.95, 0.2), (-2.2, 0.48, 0.16), (-1.85, 1.38, 0.15)):
            w = wall_r(z) - 0.02
            cyl(r, 0.06, (math.cos(ang) * w, math.sin(ang) * w, z), "roof_red", n=8, top=r * 0.8, bevel=0.015)
    if rank >= 3:
        # Withering: the trunk opens into a great spore bloom with a blight heart.
        c = (0.12, 0.06, 2.84)
        cone(0.24, 0.3, (c[0], c[1], c[2] + 0.04), "leaf", n=6, rot=(math.pi, 0, 0))
        for k in range(6):
            phi = k * math.pi / 3 + 0.3
            petal = [poly([(-0.08, 0), (-0.27, 0.3), (-0.18, 0.6), (0, 0.74), (0.18, 0.6), (0.27, 0.3), (0.08, 0)],
                          0.06, (0, 0, 0), "plum", bevel=0.012),
                     poly([(-0.1, 0.5), (0, 0.72), (0.1, 0.5)], 0.08, (0, 0, 0), "violet")]
            group(petal, (c[0] + math.sin(phi) * 0.12, c[1] - math.cos(phi) * 0.12, c[2] - 0.02), (math.radians(64), 0, phi))
        sphere(0.19, (c[0], c[1], c[2] + 0.06), "blight", sub=1)
        for k in range(5):
            phi = k * 2 * math.pi / 5
            tip = (c[0] + math.sin(phi) * 0.2, c[1] - math.cos(phi) * 0.2, c[2] + 0.36)
            seg((c[0], c[1], c[2] + 0.1), tip, 0.03, 0.025, "leaf_light", n=4)
            sphere(0.06, tip, "blight", sub=1)


def briar(rank):
    if rank >= 1:
        # Snaring Vines: two briars spiral up the tower and a lash uncoils from the footing.
        for phase in (0.0, math.pi):
            pts = []
            for k in range(9):
                t = k / 8
                a = -math.pi / 2 + phase + 0.6 + t * 1.6 * math.pi
                z = 0.3 + t * 1.2
                r = wall_r(z) / math.cos(OCT) * 0.97 + 0.04
                pts.append((math.cos(a) * r, math.sin(a) * r, z))
            limb(pts, 0.075, 0.055, "timber_dark")
            for p in pts[1:-1]:
                out = Vector((p[0], p[1], 0)).normalized()
                spike(p, out + Vector((0, 0, 0.5)), 0.2, 0.05)
            for q in pts[2::3]:
                clump(0.09, q, "leaf_light", 0.5)
        lash = [(-0.6, -0.4, 0.22), (-0.96, -0.62, 0.3), (-1.2, -0.66, 0.56), (-1.18, -0.62, 0.84),
                (-0.98, -0.6, 0.92), (-0.94, -0.62, 0.74)]
        limb(lash, 0.08, 0.045, "timber_dark")
        for p, d in ((lash[1], (0, -1, 0.6)), (lash[2], (-1, -0.3, 0.2)), (lash[3], (-0.4, -0.2, 1)), (lash[4], (0.3, -0.4, 1))):
            spike(p, d, 0.2, 0.05)
    if rank >= 2:
        # Thornfield: great hooked thorns break out of the footing all round.
        for k in range(9):
            a = k * 2 * math.pi / 9 + 0.35
            out = Vector((math.cos(a), math.sin(a), 0))
            p = out * 0.84 + Vector((0, 0, 0.12))
            mid = p + out * 0.2 + Vector((0, 0, 0.3))
            limb([p, mid], 0.11, 0.08, "bark")
            spike(mid, out * 0.3 + Vector((0, 0, 1)), 0.32, 0.08, "bone", n=5)
            clump(0.1, out * 0.9 + Vector((0, 0, 0.16)) + Vector((-out.y, out.x, 0)) * 0.25,
                  "leaf" if k % 2 else "leaf_light", 0.6)
    if rank >= 3:
        # Strangleroot: three great roots heave up from the ground and knot above the roof.
        knot = (0.0, 0.08, 3.02)
        for side in (-1, 1):
            limb([(side * 1.12, 0.26, 0.0), (side * 1.26, 0.3, 0.86), (side * 1.16, 0.3, 1.84),
                  (side * 0.76, 0.2, 2.56), knot], 0.21, 0.13)
            limb([(side * 1.32, -0.08, 0.0), (side * 1.18, 0.18, 0.32)], 0.08, 0.13)
            clump(0.13, (side * 1.27, 0.2, 1.3), "leaf_light", 0.6)
        limb([(0.1, 1.05, 0.0), (0.06, 1.1, 1.3), (0.04, 0.82, 2.36), knot], 0.19, 0.13)
        sphere(0.26, knot, "bark", sub=1, scale=(1.1, 1, 0.9))
        for phi, tilt in ((0.2, 0.6), (2.3, 0.7), (4.3, 0.5)):
            d = Vector((math.cos(phi) * tilt, math.sin(phi) * tilt, 1))
            p = Vector(knot) + d.normalized() * 0.16
            limb([p, p + d * 0.18], 0.09, 0.065)
            spike(p + d * 0.18, d + Vector((0, 0, 0.5)), 0.18, 0.06, "bone", n=5)


def build(a, b):
    base(crown=a < 3 and b < 3)
    blight(a)
    briar(b)
