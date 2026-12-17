# Battlefield props for the land bakes. Every builder takes a world base point p = (x, y, z) on
# the ground (see land.G) and sizes in world units (1 unit = 100 map points). Fronts face -Y,
# towards the camera. Uses the kit's primitives and procedural surfaces.
import math
import random

import bpy

import kit
from kit import box, cyl, cone, sphere, gem, beam, poly, rgb

rnd = random.Random(5)


def colour(name, hexv, texture="organic", rough=0.85, glow=None, strength=0.0):
    """A land material through the kit's procedural surfaces, cached by name."""
    m = bpy.data.materials.get("k_" + name)
    if m:
        return m
    kit.PALETTE[name] = hexv
    m = bpy.data.materials.new("k_" + name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Roughness"].default_value = rough
    if glow is not None:
        p.inputs["Emission Color"].default_value = rgb(glow)
        p.inputs["Emission Strength"].default_value = strength
    kit.surface(m, hexv, texture)
    return m


def light(p, hexv, power, radius=0.15):
    d = bpy.data.lights.new("p", "POINT")
    d.energy = power
    d.color = rgb(hexv)[:3]
    d.shadow_soft_size = radius
    o = bpy.data.objects.new("p", d)
    o.location = p
    bpy.context.collection.objects.link(o)
    return o


def off(p, dx=0.0, dy=0.0, dz=0.0):
    return (p[0] + dx, p[1] + dy, p[2] + dz)


def lumpy(o, amount=0.12, r=None):
    r = r or rnd
    for v in o.data.vertices:
        v.co *= r.uniform(1 - amount, 1 + amount)
    return o


# MARK: Trees and greenery

def canopy(p, s, tones, z, spread=0.3, count=7, top=None):
    """A faceted crown of clumps with lighter clumps on top, where the sun lands."""
    for k in range(count):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(0.0, spread) * s
        lift = rnd.uniform(-0.12, 0.16) * s
        o = sphere(rnd.uniform(0.22, 0.32) * s, (p[0] + math.cos(a) * d, p[1] + math.sin(a) * d * 0.8, z + lift),
                   tones[k % len(tones)], sub=1, scale=(1, 1, 0.86))
        lumpy(o, 0.1)
    for k in range(2):
        sphere(rnd.uniform(0.13, 0.18) * s, (p[0] - 0.08 * s + k * 0.1 * s, p[1] - 0.04 * s, z + 0.2 * s),
               top or tones[-1], sub=1, scale=(1, 1, 0.8))


def oak(p, s, tones, trunk, top=None):
    cyl(0.08 * s, 0.5 * s, p, trunk, n=6, top=0.055 * s)
    for side in (-1, 1):
        beam(off(p, 0, 0, 0.3 * s), off(p, side * 0.16 * s, 0.02, 0.5 * s), 0.035 * s, material=trunk)
    canopy(p, s, tones, p[2] + 0.68 * s, top=top)


def conifer(p, s, tones, trunk):
    cyl(0.06 * s, 0.3 * s, p, trunk, n=6)
    for k, (rad, z) in enumerate(((0.42, 0.18), (0.34, 0.46), (0.24, 0.74), (0.14, 0.98))):
        cone(rad * s, 0.42 * s, off(p, 0, 0, z * s), tones[k % len(tones)], n=7, spin=rnd.uniform(0, 1))


def dead_tree(p, s, bark):
    """A burnt, leafless tree: a forked trunk and a few bare limbs."""
    cyl(0.07 * s, 0.55 * s, p, bark, n=6, top=0.04 * s)
    for k in range(5):
        a = k * 1.3 + rnd.uniform(-0.3, 0.3)
        z = rnd.uniform(0.3, 0.55) * s
        L = rnd.uniform(0.22, 0.38) * s
        beam(off(p, 0, 0, z), off(p, math.cos(a) * L, math.sin(a) * L * 0.6, z + L * 0.8), 0.025 * s, material=bark)


def fruit_tree(p, s, leaf, leaf2, trunk, fruit):
    cyl(0.05 * s, 0.32 * s, p, trunk, n=6, top=0.04 * s)
    cyl(0.056 * s, 0.1 * s, p, "ivory", n=6, bevel=0.0)  # whitewashed against pests
    z = p[2] + 0.46 * s
    for k in range(5):
        a = k * 1.25
        sphere(0.17 * s, (p[0] + math.cos(a) * 0.1 * s, p[1] + math.sin(a) * 0.08 * s, z + rnd.uniform(-0.04, 0.06) * s),
               leaf if k % 2 else leaf2, sub=1, scale=(1, 1, 0.8))
    for k in range(7):
        a = rnd.uniform(0, 2 * math.pi)
        sphere(0.028 * s, (p[0] + math.cos(a) * 0.2 * s, p[1] + math.sin(a) * 0.15 * s - 0.04 * s,
                           z + rnd.uniform(-0.06, 0.1) * s), fruit, sub=1)


def bush(p, s, tones, blossom=None):
    for k in range(3):
        sphere(rnd.uniform(0.09, 0.14) * s, off(p, rnd.uniform(-0.1, 0.1) * s, rnd.uniform(-0.05, 0.05) * s, 0.05 * s),
               tones[k % len(tones)], sub=1, scale=(1, 0.9, 0.72))
    if blossom:
        for k in range(4):
            sphere(0.018 * s, off(p, rnd.uniform(-0.12, 0.12) * s, rnd.uniform(-0.1, 0.0) * s, rnd.uniform(0.08, 0.14) * s),
                   blossom, sub=1)


def hedge(points, tones, h=0.16, blossom=None, step=0.09):
    """A hedgerow along a polyline of world points: overlapping clipped clumps."""
    for (a, b) in zip(points, points[1:]):
        n = max(1, int(math.dist(a[:2], b[:2]) / step))
        for k in range(n):
            t = (k + rnd.random() * 0.4) / n
            q = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
            o = sphere(h * rnd.uniform(0.8, 1.0), off(q, 0, 0, h * 0.55), tones[k % len(tones)], sub=1,
                       scale=(1.0, 0.85, 0.9))
            lumpy(o, 0.08)
            if blossom and rnd.random() < 0.5:
                sphere(0.016, off(q, rnd.uniform(-0.05, 0.05), -h * 0.6, h * rnd.uniform(0.6, 1.3)), blossom, sub=1)


def tuft(p, s, blade, blade2):
    for k in range(5):
        cone(0.014 * s, rnd.uniform(0.07, 0.12) * s, off(p, (k - 2) * 0.014 * s, rnd.uniform(-0.01, 0.01)),
             blade if k % 2 else blade2, n=3, rot=(rnd.uniform(-0.35, 0.35), rnd.uniform(-0.5, 0.5), 0), bevel=0)


def reeds(p, s, stalk, head):
    for k in range(rnd.randint(4, 7)):
        q = off(p, rnd.uniform(-0.05, 0.05) * s, rnd.uniform(-0.03, 0.03) * s)
        h = rnd.uniform(0.12, 0.2) * s
        lean = (rnd.uniform(-0.2, 0.2), rnd.uniform(-0.25, 0.25), 0)
        cone(0.008 * s, h, q, stalk, n=3, rot=lean, bevel=0)
        if rnd.random() < 0.45:
            cyl(0.011 * s, 0.035 * s, off(q, lean[1] * h * 0.85, -lean[0] * h * 0.85, h * 0.78), head, n=5, bevel=0)


def flowers(p, s, tones, stem, count=5):
    for k in range(count):
        q = off(p, rnd.uniform(-0.06, 0.06) * s, rnd.uniform(-0.04, 0.04) * s)
        h = rnd.uniform(0.04, 0.08) * s
        cyl(0.004, h, q, stem, n=3, bevel=0)
        sphere(0.013 * s, off(q, 0, 0, h), tones[k % len(tones)], sub=1, scale=(1, 1, 0.6))


def lily(p, pad, bloom=None):
    o = cyl(rnd.uniform(0.035, 0.055), 0.006, p, pad, n=9, bevel=0, spin=rnd.uniform(0, 6))
    if bloom and rnd.random() < 0.4:
        sphere(0.014, off(p, 0, 0, 0.01), bloom, sub=1, scale=(1, 1, 0.7))
    return o


# MARK: Stone

def boulder(p, r, stone, moss_mat=None, flat=0.7):
    o = sphere(r, off(p, 0, 0, r * 0.2), stone, sub=1, scale=(1, 0.9, flat))
    lumpy(o, 0.14)
    if moss_mat:
        sphere(r * 0.55, off(p, -r * 0.2, r * 0.1, r * (0.2 + flat * 0.75)), moss_mat, sub=1, scale=(1, 0.9, 0.3))
    return o


def slab(p, r, stone, rot=0.0, h=0.025):
    """A stone lying nearly flush with the ground: safe on buildable land."""
    o = cyl(r, h, off(p, 0, 0, -h * 0.4), stone, n=rnd.choice((5, 6, 7)), rot=(0, 0, rot), bevel=0.006,
            top=r * 0.86)
    return lumpy(o, 0.12)


def drystone(a, b, stone, h=0.12, moss_mat=None):
    """A low dry-stone wall from a to b."""
    ang = math.atan2(b[1] - a[1], b[0] - a[0])
    length = math.dist(a[:2], b[:2])
    n = max(1, int(length / 0.075))
    for k in range(n):
        t = (k + 0.5) / n
        q = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
        for row in range(2):
            w = rnd.uniform(0.06, 0.09)
            box(w, 0.07, h * 0.5, off(q, rnd.uniform(-0.01, 0.01), 0, row * h * 0.48), stone,
                rot=(rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08), ang + rnd.uniform(-0.15, 0.15)), bevel=0.012)
        if moss_mat and rnd.random() < 0.25:
            sphere(0.035, off(q, 0, 0, h), moss_mat, sub=1, scale=(1.2, 0.8, 0.4))


def stalagmite(p, h, stone, tip=None):
    cone(h * 0.24, h, p, stone, n=6, spin=rnd.uniform(0, 1))
    cone(h * 0.11, h * 0.5, off(p, h * 0.16, -h * 0.05), stone, n=5, spin=rnd.uniform(0, 1))
    if tip:
        sphere(h * 0.05, off(p, 0, 0, h * 0.92), tip, sub=1)


# MARK: Timber and farm

def fence(a, b, wood, h=0.13, gap=0.28):
    """Post-and-rail fence between two ground points."""
    length = math.dist(a[:2], b[:2])
    n = max(1, round(length / gap))
    posts = []
    for k in range(n + 1):
        t = k / n
        q = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
        lean = (rnd.uniform(-0.08, 0.08), rnd.uniform(-0.08, 0.08), rnd.uniform(0, 1))
        box(0.028, 0.028, h, off(q, 0, 0, -0.01), wood, rot=lean, bevel=0.006)
        posts.append(q)
    for z in (h * 0.42, h * 0.82):
        for q0, q1 in zip(posts, posts[1:]):
            if rnd.random() < 0.08:
                continue  # a broken rail here and there
            beam(off(q0, 0, 0, z + rnd.uniform(-0.01, 0.01)), off(q1, 0, 0, z + rnd.uniform(-0.01, 0.01)),
                 0.016, material=wood, bevel=0.004)


def haystack(p, s, hay):
    cyl(0.17 * s, 0.14 * s, p, hay, n=9, top=0.16 * s, bevel=0.01)
    o = sphere(0.17 * s, off(p, 0, 0, 0.13 * s), hay, sub=2, scale=(1, 1, 1.25))
    lumpy(o, 0.05)
    cone(0.05 * s, 0.08 * s, off(p, 0, 0, 0.32 * s), hay, n=6)


def bale(p, rot, hay):
    box(0.16, 0.1, 0.09, p, hay, rot=(0, 0, rot), bevel=0.012)


def skep(p, straw):
    """A straw beehive."""
    cyl(0.05, 0.03, p, "timber_dark", n=6, bevel=0.005)
    o = sphere(0.055, off(p, 0, 0, 0.06), straw, sub=2, scale=(1, 1, 1.15))
    box(0.02, 0.01, 0.012, off(p, 0, -0.052, 0.035), "iron_dark", bevel=0)
    return o


def cart(p, rot, wood, load=None):
    c, s = math.cos(rot), math.sin(rot)

    def at(dx, dy, dz):
        return (p[0] + dx * c - dy * s, p[1] + dx * s + dy * c, p[2] + dz)
    box(0.36, 0.2, 0.05, at(0, 0, 0.09), wood, rot=(0, 0, rot), bevel=0.01)
    for sx in (-1, 1):
        box(0.36, 0.02, 0.07, at(0, sx * 0.1, 0.13), wood, rot=(0, 0, rot), bevel=0.005)
        cyl(0.075, 0.025, at(0.02, sx * 0.12, 0.075), "timber_dark", n=10, rot=(math.pi / 2, 0, rot), bevel=0.004)
    beam(at(0.18, 0.04, 0.1), at(0.42, 0.06, 0.04), 0.018, material=wood)
    beam(at(0.18, -0.04, 0.1), at(0.42, -0.06, 0.04), 0.018, material=wood)
    if load:
        o = sphere(0.15, at(-0.02, 0, 0.17), load, sub=2, scale=(1.25, 0.8, 0.6))
        lumpy(o, 0.06)


def cottage(p, s, wall, roof, wood, glow="fire_core", rot=0.0, chimney=True):
    """A small farmhouse: whitewashed walls on a stone plinth, thatch, timber frame, lit windows."""
    w, d, h = 0.62 * s, 0.4 * s, 0.32 * s
    box(w + 0.04, d + 0.04, 0.05 * s, p, "stone_dark", rot=(0, 0, rot), bevel=0.01)
    box(w, d, h, off(p, 0, 0, 0.05 * s), wall, rot=(0, 0, rot), bevel=0.012)
    # Timber frame on the front.
    for k in range(4):
        x = -w / 2 + 0.02 + k * (w - 0.04) / 3
        box(0.025 * s, 0.01, h, off(p, x, -d / 2 - 0.005, 0.05 * s), wood, bevel=0)
    box(w, 0.012, 0.022 * s, off(p, 0, -d / 2 - 0.006, 0.05 * s + h * 0.55), wood, bevel=0)
    # Thatch: a gable roof as a prism, eaves overhanging, a ridge on top.
    ridge = h + 0.05 * s
    rf =poly([(-(d / 2 + 0.06), 0), (d / 2 + 0.06, 0), (0, 0.3 * s)], w + 0.1, off(p, 0, 0, ridge), roof,
              rot=(0, 0, math.pi / 2 + rot), bevel=0.012)
    beam(off(p, -w / 2 - 0.05, 0, ridge + 0.29 * s), off(p, w / 2 + 0.05, 0, ridge + 0.29 * s), 0.035 * s,
         material="timber_dark")
    # Door, windows and flower boxes.
    box(0.09 * s, 0.015, 0.17 * s, off(p, -0.1 * s, -d / 2 - 0.008, 0.05 * s), "timber_dark", bevel=0.004)
    for x in (0.08 * s, 0.22 * s):
        box(0.075 * s, 0.012, 0.07 * s, off(p, x, -d / 2 - 0.008, 0.17 * s), glow, bevel=0)
        box(0.09 * s, 0.03, 0.025 * s, off(p, x, -d / 2 - 0.02, 0.15 * s), wood, bevel=0.003)
        for k in range(3):
            sphere(0.014 * s, off(p, x - 0.025 * s + k * 0.025 * s, -d / 2 - 0.03, 0.18 * s),
                   ("cloth_red", "ivory", "gold")[k], sub=1)
    if chimney:
        box(0.08 * s, 0.08 * s, 0.32 * s, off(p, w * 0.32, d * 0.1, ridge + 0.05 * s), "stone", bevel=0.01)
    return rf


def millwheel(p, r, wood):
    """An undershot waterwheel facing the camera, its axle running north into the mill."""
    rim = cyl(r, 0.05, off(p, 0, 0.03, 0), wood, n=14, rot=(math.pi / 2, 0, 0), bevel=0.006)
    cyl(r * 0.84, 0.06, off(p, 0, 0.035, 0), "timber_dark", n=14, rot=(math.pi / 2, 0, 0), bevel=0)
    for k in range(10):
        a = k * math.pi / 5
        box(0.045, 0.09, r * 0.28, (p[0] + math.cos(a) * r * 0.86, p[1], p[2] + math.sin(a) * r * 0.86), wood,
            rot=(0, -a + math.pi / 2, 0), bevel=0.004)
    for k in range(4):
        a = k * math.pi / 4
        beam((p[0] - math.cos(a) * r * 0.85, p[1] - 0.01, p[2] - math.sin(a) * r * 0.85),
             (p[0] + math.cos(a) * r * 0.85, p[1] - 0.01, p[2] + math.sin(a) * r * 0.85), 0.022, material=wood)
    cyl(0.03, 0.3, off(p, 0, -0.03, 0), "iron_dark", n=8, rot=(-math.pi / 2, 0, 0), bevel=0)
    return rim


def signpost(p, wood, arms):
    cyl(0.02, 0.36, p, wood, n=6, bevel=0.004)
    for k, a in enumerate(arms):
        q = off(p, math.cos(a) * 0.08, math.sin(a) * 0.05, 0.3 - k * 0.07)
        box(0.16, 0.012, 0.045, q, "plank", rot=(0, 0, a), bevel=0.004)


def well(p, stone, roof, wood):
    cyl(0.12, 0.11, p, stone, n=10, bevel=0.01)
    cyl(0.09, 0.115, p, "iron_dark", n=10, bevel=0)
    for sx in (-1, 1):
        box(0.025, 0.025, 0.3, off(p, sx * 0.11, 0, 0.08), wood, bevel=0.004)
    cone(0.18, 0.12, off(p, 0, 0, 0.36), roof, n=4)
    cyl(0.012, 0.24, off(p, -0.12, 0, 0.3), wood, n=6, rot=(0, math.pi / 2, 0), bevel=0)


def scarecrow(p, cloth, hat, straw):
    cyl(0.014, 0.34, p, "timber", n=5, bevel=0)
    beam(off(p, -0.11, 0, 0.25), off(p, 0.11, 0, 0.25), 0.015, material="timber")
    box(0.11, 0.06, 0.12, off(p, 0, 0, 0.16), cloth, bevel=0.01, taper=0.8)
    sphere(0.045, off(p, 0, 0, 0.33), straw, sub=1)
    cone(0.06, 0.08, off(p, 0, 0, 0.36), hat, n=8)
    cyl(0.07, 0.008, off(p, 0, 0, 0.355), hat, n=10, bevel=0)
    for sx in (-1, 1):
        cone(0.02, 0.05, off(p, sx * 0.12, 0, 0.23), straw, n=4, rot=(0, sx * 2.2, 0))


def woodpile(p, wood):
    for row in range(3):
        for k in range(4 - row):
            cyl(0.025, 0.22, off(p, -0.11, (k - (3 - row) / 2) * 0.05, 0.025 + row * 0.042), wood, n=6,
                rot=(0, math.pi / 2, 0), bevel=0.003)


# MARK: Abbey

def headstone(p, stone, kind=0, rot=0.0):
    lean = (rnd.uniform(-0.12, 0.12), rnd.uniform(-0.08, 0.08), rot)
    if kind == 0:
        o = poly([(-0.045, 0), (0.045, 0), (0.045, 0.09), (0.03, 0.115), (0, 0.122), (-0.03, 0.115), (-0.045, 0.09)],
                 0.025, p, stone, rot=lean, bevel=0.006)
    elif kind == 1:
        o = poly([(-0.012, 0), (0.012, 0), (0.012, 0.1), (0.04, 0.1), (0.04, 0.122), (0.012, 0.122), (0.012, 0.15),
                  (-0.012, 0.15), (-0.012, 0.122), (-0.04, 0.122), (-0.04, 0.1), (-0.012, 0.1)], 0.022, p, stone,
                 rot=lean, bevel=0.004)
    else:
        o = box(0.1, 0.05, 0.06, p, stone, rot=lean, bevel=0.008)
    return o


def grave(p, stone, earth, kind=0, rot=0.0):
    box(0.09, 0.17, 0.018, off(p, 0, -0.1, -0.006), earth, rot=(0, 0, rot), bevel=0.008)
    return headstone(p, stone, kind, rot)


def brazier(p, iron, coal):
    for k in range(3):
        a = k * 2 * math.pi / 3 + 0.3
        beam(off(p, math.cos(a) * 0.07, math.sin(a) * 0.07, 0), off(p, math.cos(a) * 0.025, math.sin(a) * 0.025, 0.2),
             0.014, material=iron, bevel=0)
    cyl(0.05, 0.06, off(p, 0, 0, 0.18), iron, n=8, top=0.085, bevel=0.006)
    sphere(0.06, off(p, 0, 0, 0.24), coal, sub=1, scale=(1, 1, 0.4))
    for k in range(3):
        cone(0.035 - k * 0.008, 0.07 + k * 0.03, off(p, (k - 1) * 0.015, 0, 0.24), "fire" if k else "fire_core", n=5,
             spin=k * 0.7)
    light(off(p, 0, -0.05, 0.38), 0xFF9A40, 9, 0.08)


def arch_wall(p, w, h, stone, rot=0.0, window=True, broken=0.0):
    """A ruined wall panel with a pointed window, its top broken off on one side."""
    pts = [(-w / 2, 0), (w / 2, 0), (w / 2, h * (1 - broken)), (w * 0.2, h * (1 - broken * 0.4)),
           (-w * 0.1, h), (-w / 2, h * 0.92)]
    o = poly(pts, 0.12, p, stone, rot=(0, 0, rot), bevel=0.01)
    if window:
        win = poly([(-0.07, 0), (0.07, 0), (0.07, 0.16), (0, 0.26), (-0.07, 0.16)], 0.14,
                   off(p, -math.sin(rot) * 0.0, 0, h * 0.28), "iron_dark", rot=(0, 0, rot))
        mod = o.modifiers.new("cut", "BOOLEAN")
        mod.object = win
        mod.operation = "DIFFERENCE"
        win.hide_render = True
    return o


def bell(p, r, bronze):
    o = cyl(r * 0.55, r * 1.1, p, bronze, n=12, top=r * 0.3, bevel=0.01)
    cyl(r, r * 0.15, p, bronze, n=12, top=r * 0.55, bevel=0.006)
    sphere(r * 0.2, off(p, 0, 0, r * 1.15), bronze, sub=1)
    return o


# MARK: Cavern

def crystal_cluster(p, r, shard, count=7, tall=1.0):
    for k in range(count):
        a = k * 2.399 + rnd.uniform(-0.2, 0.2)
        d = 0 if k == 0 else r * rnd.uniform(0.25, 0.55)
        h = r * (2.6 if k == 0 else rnd.uniform(1.0, 2.0)) * tall
        gem(r * rnd.uniform(0.16, 0.26), h, off(p, math.cos(a) * d, math.sin(a) * d * 0.8, -0.03), shard, n=5,
            rot=(math.sin(a) * 0.45 * (k > 0), -math.cos(a) * 0.45 * (k > 0), rnd.uniform(0, 1)))


def fungus(p, s, cap, stem, glow):
    """Bioluminescent toadstools: pale stems, broad caps freckled with glowing spots."""
    for k, (dx, dy, sc) in enumerate(((0, 0, 1.0), (0.11, -0.05, 0.62), (-0.1, -0.03, 0.5), (0.04, 0.07, 0.4))):
        q = off(p, dx * s, dy * s)
        h = 0.2 * s * sc
        cyl(0.03 * s * sc, h, q, stem, n=7, top=0.022 * s * sc, bevel=0.004)
        sphere(0.1 * s * sc, off(q, 0, 0, h), cap, sub=2, scale=(1, 1, 0.42))
        cyl(0.085 * s * sc, 0.008, off(q, 0, 0, h - 0.01), glow, n=10, bevel=0)  # glowing gills
        for j in range(5):
            a = j * 1.3 + k
            sphere(0.012 * s * sc, off(q, math.cos(a) * 0.055 * s * sc, math.sin(a) * 0.05 * s * sc, h + 0.035 * s * sc),
                   glow, sub=1)


def pipes(p, s, metal, mouth, rot=0.0, count=7):
    """Choir pipes: a rank of tall stone-and-brass pipes rising from a plinth, tallest in the middle."""
    c, sn = math.cos(rot), math.sin(rot)
    box(0.12 * count * s + 0.06, 0.16 * s, 0.06 * s, p, "stone_dark", rot=(0, 0, rot), bevel=0.01)
    for k in range(count):
        t = (k - (count - 1) / 2)
        x = t * 0.115 * s
        h = (0.95 - abs(t) * 0.12) * s
        q = (p[0] + x * c, p[1] + x * sn, p[2] + 0.06 * s)
        cyl(0.045 * s, h, q, metal, n=8, bevel=0.004)
        cone(0.045 * s, 0.07 * s, off(q, 0, 0, h), metal, n=8, spin=0)
        box(0.05 * s, 0.012, 0.05 * s, off(q, 0, -0.045 * s, h * 0.22), mouth, rot=(0, 0, rot), bevel=0)
        cyl(0.05 * s, 0.02 * s, off(q, 0, 0, h * 0.5), "brass", n=8, bevel=0)


def sheep(p, rot, wool, face):
    c, s = math.cos(rot), math.sin(rot)
    o = sphere(0.055, off(p, 0, 0, 0.065), wool, sub=2, scale=(1.35, 1.0, 0.9))
    lumpy(o, 0.06)
    sphere(0.026, off(p, c * 0.075, s * 0.075, 0.075), face, sub=1, scale=(1.3, 0.9, 1.0))
    for dx in (-0.035, 0.035):
        for dy in (-0.022, 0.022):
            cyl(0.008, 0.04, off(p, c * dx - s * dy, s * dx + c * dy), face, n=4, bevel=0)


def duck(p, rot, body, head):
    c, s = math.cos(rot), math.sin(rot)
    sphere(0.028, off(p, 0, 0, 0.012), body, sub=1, scale=(1.5, 1.0, 0.7))
    sphere(0.014, off(p, c * 0.03, s * 0.03, 0.035), head, sub=1)
    cone(0.006, 0.014, off(p, c * 0.043, s * 0.043, 0.033), "gold", n=4, rot=(0, math.pi / 2, rot))


def washing(a, b, cloths):
    for q in (a, b):
        cyl(0.012, 0.22, q, "timber", n=5, bevel=0)
    beam(off(a, 0, 0, 0.21), off(b, 0, 0, 0.21), 0.004, material="ivory", bevel=0)
    for k, col in enumerate(cloths):
        t = (k + 0.6) / (len(cloths) + 0.4)
        q = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t)
        ang = math.atan2(b[1] - a[1], b[0] - a[0])
        box(0.05, 0.006, 0.07, off(q, 0, 0, 0.14), col, rot=(0, 0, ang), bevel=0)


def leaves(points, tones, size=0.05):
    """Clusters of leaves following points up a wall (ivy, creeper)."""
    for p in points:
        for _ in range(3):
            sphere(size * rnd.uniform(0.7, 1.2), off(p, rnd.uniform(-0.05, 0.05), rnd.uniform(-0.02, 0.02),
                                                     rnd.uniform(-0.05, 0.05)),
                   rnd.choice(tones), sub=1, scale=(1, 0.55, 0.8))


def abbey_wall(p, length, height, stone, soot, rot=0.0, windows=1, broken=0.4, seed=0):
    """A burnt abbey wall along local X: a plinth, a wall with a jagged broken top, pointed
    lancet windows cut through, buttresses at the ends and soot above the windows."""
    r = random.Random(seed)
    c, s = math.cos(rot), math.sin(rot)

    def at(dx, dz=0.0, dy=0.0):
        return (p[0] + dx * c - dy * s, p[1] + dx * s + dy * c, p[2] + dz)
    box(length + 0.06, 0.18, 0.08, at(0), "stone_dark", rot=(0, 0, rot), bevel=0.012)
    top = []
    n = 7
    for k in range(n + 1):
        x = -length / 2 + length * k / n
        fall = broken * (k / n) ** 1.3  # one end has collapsed
        top.append((x, height * (1 - fall) - r.uniform(0, 0.08) * (k not in (0, n))))
    pts = [(-length / 2, 0), (length / 2, 0)] + list(reversed(top))
    wall = poly(pts, 0.12, at(0, 0.08), stone, rot=(0, 0, rot), bevel=0.008)
    for k in range(windows):
        x = -length / 2 + length * (k + 0.5) / windows - length * 0.08
        if height * (1 - broken * ((x + length / 2) / length) ** 1.3) < 0.5:
            continue
        cut = poly([(-0.06, 0), (0.06, 0), (0.06, 0.18), (0, 0.3), (-0.06, 0.18)], 0.3, at(x, 0.2), "iron_dark",
                   rot=(0, 0, rot))
        cut.hide_render = True
        mod = wall.modifiers.new("window", "BOOLEAN")
        mod.object = cut
        mod.operation = "DIFFERENCE"
        # A dressed-stone surround and a scorch mark above it.
        poly([(-0.085, 0), (0.085, 0), (0.085, 0.19), (0, 0.33), (-0.085, 0.19), (-0.06, 0.18), (0, 0.29),
              (0.06, 0.18), (0.06, 0.0), (-0.06, 0.0), (-0.06, 0.18), (-0.085, 0.19)], 0.135, at(x, 0.2), "stone",
             rot=(0, 0, rot))
        box(0.16, 0.125, 0.14, at(x, 0.48, 0.0), soot, rot=(0, 0, rot), bevel=0.0, taper=0.6)
    for end in (-1, 1):
        h = top[0][1] if end < 0 else top[-1][1]
        box(0.1, 0.2, max(0.12, h * 0.85), at(end * length / 2, 0.0, -0.04), stone, rot=(0, 0, rot), bevel=0.012,
            taper=0.75)
    return wall
