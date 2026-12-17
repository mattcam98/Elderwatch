# Rime (Frost): a hexagonal cold-stone tower on an ice floe, an open lantern holding a frost heart,
# under a blue roof. It can stand on water, so the footing is a frozen floe that reads on grass or water.
# Rime (path A) grows sharp, jagged shards to a shatter crown. Glacier (path B) grows broad, rounded
# ice masses, a ring of frost pillars and a wide glacier dome.
import math
import bpy
from kit import box, cyl, cone, gem, sphere, beam, mat, rgb, GLOW, rivets, lantern, crate, moss, rubble

DECK = 1.12   # floor of the open lantern
EAVE = 2.0    # underside of the roof


def frost():
    """kit's frost hue at a lower strength, so the heart glows cyan rather than blooming white."""
    m = bpy.data.materials.get("rime_frost")
    if m:
        return m
    m = mat("frost").copy()
    m.name = "rime_frost"
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Emission Strength"].default_value = 1.2
    p.inputs["Base Color"].default_value = rgb(GLOW["frost"][0])
    return m


def shard(at, h, r, lean=(0.0, 0.0), material="ice", n=4):
    """A sharp ice shard standing at `at`, leaning by (x, y) radians."""
    return gem(r, h, at, material, n=n, rot=(lean[1], lean[0], 0))


def ridges(r, h, top=0.0):
    """Stone ridge caps down the six hips of the roof."""
    for k in range(6):
        a = math.radians(60 * k)
        beam((math.cos(a) * r, math.sin(a) * r, EAVE + 0.1), (math.cos(a) * top, math.sin(a) * top, EAVE + 0.08 + h),
             0.07, material="stone_dark", bevel=0.01)


def base(roof=True):
    # Frozen floe: an uneven ice slab with loose plates at its rim.
    cyl(1.02, 0.08, (0, 0, 0), "ice", n=9, top=0.98, bevel=0.02, spin=0.2)
    for k, (a, s) in enumerate(((200, 0.3), (250, 0.24), (330, 0.28), (20, 0.22))):
        r = math.radians(a)
        box(s, s * 0.8, 0.06, (math.cos(r) * 1.0, math.sin(r) * 1.0, 0), "ice_deep", rot=(0, 0, r + k), bevel=0.015)
    # Cold stone plinth dusted with snow.
    cyl(0.88, 0.22, (0, 0, 0.04), "stone_dark", n=6, top=0.84)
    for k, (a, r) in enumerate(((115, 0.16), (160, 0.12), (300, 0.13), (35, 0.15), (250, 0.1))):
        t = math.radians(a)
        moss((math.cos(t) * 0.7, math.sin(t) * 0.7, 0.25), r, "ivory")  # snow drifts on the plinth
    rubble((0, 0, 0.06), 0.96, count=6, seed=4, material="stone_cool")
    # Tapered hexagonal tower.
    cyl(0.64, DECK - 0.26, (0, 0, 0.26), "stone_cool", n=6, top=0.54)
    cyl(0.67, 0.12, (0, 0, 0.27), "stone_dark", n=6, top=0.65)
    cyl(0.55, 0.12, (0, 0, DECK - 0.12), "stone_dark", n=6, top=0.7)
    for k in range(6):  # quoins on the corners
        a = math.radians(60 * k)
        for j, z in enumerate((0.42, 0.7)):
            r = 0.63 - (z - 0.26) * 0.1
            w = 0.16 if j % 2 == 0 else 0.11
            box(w, w, 0.16, (math.cos(a) * r, math.sin(a) * r, z), "stone_dark", rot=(0, 0, a), bevel=0.02)
    # Arched oak door in a dark frame.
    box(0.36, 0.06, 0.42, (0, -0.565, 0.3), "timber_dark", bevel=0.01)
    cyl(0.18, 0.06, (0, -0.535, 0.72), "timber_dark", n=8, rot=(math.pi / 2, 0, 0))
    box(0.26, 0.07, 0.38, (0, -0.58, 0.31), "timber", bevel=0.01)
    cyl(0.13, 0.07, (0, -0.55, 0.69), "timber", n=8, rot=(math.pi / 2, 0, 0))
    for z in (0.42, 0.62):
        box(0.28, 0.02, 0.04, (0, -0.62, z), "iron_dark", bevel=0.004)
        rivets([(x, -0.632, z + 0.02) for x in (-0.09, 0.09)], r=0.018)
    # A carved rune stone over the door with an ice inlay.
    box(0.22, 0.06, 0.14, (0, -0.53, 0.9), "stone_dark", bevel=0.015)
    gem(0.04, 0.1, (0, -0.565, 0.92), "ice_deep", n=4, rot=(0, 0, 0))
    # A warm lantern on an iron bracket beside the door, a crate of supplies on the plinth.
    box(0.05, 0.16, 0.04, (0.3, -0.56, 0.82), "iron_dark", bevel=0.005)
    lantern((0.3, -0.64, 0.62), glow="fire", scale=0.9)
    beam((0.3, -0.64, 0.79), (0.3, -0.64, 0.84), 0.02, material="iron_dark", bevel=0)
    crate((-0.4, -0.62, 0.26), size=0.17, rot=0.3)
    # Open lantern: six posts round a frost heart on a pedestal.
    cyl(0.76, 0.09, (0, 0, DECK), "stone_dark", n=6)
    for k in range(6):
        a = math.radians(60 * k)
        box(0.12, 0.12, EAVE - DECK - 0.09, (math.cos(a) * 0.6, math.sin(a) * 0.6, DECK + 0.09), "stone_cool",
            rot=(0, 0, a), bevel=0.02)
    cyl(0.22, 0.14, (0, 0, DECK + 0.09), "stone_dark", n=6, top=0.16)
    gem(0.22, 0.5, (0, 0, DECK + 0.17), frost(), n=6)
    cyl(0.84, 0.08, (0, 0, EAVE), "stone_dark", n=6)
    if roof:
        cone(0.86, 0.8, (0, 0, EAVE + 0.08), "roof_blue", n=6, spin=0)
        ridges(0.86, 0.8)
        cyl(0.05, 0.16, (0, 0, EAVE + 0.8), "iron", n=6)
        gem(0.1, 0.32, (0, 0, EAVE + 0.92), "ice", n=4)
    else:
        # Rank 3 keeps the lower roof course and seats its crown on the flat top.
        cyl(0.86, 0.46, (0, 0, EAVE + 0.08), "roof_blue", n=6, top=0.36)
        ridges(0.86, 0.46, 0.36)


def rime(rank):
    if rank >= 1:
        # Deep Chill: a cluster of jagged shards breaking out of the floe on the left.
        shard((-0.98, -0.12, 0.02), 0.78, 0.13, (-0.32, -0.1), "ice")
        shard((-1.08, 0.18, 0.02), 0.55, 0.1, (-0.5, 0.2), "ice_deep")
        shard((-0.86, -0.38, 0.02), 0.45, 0.09, (-0.2, -0.45), "ice")
        shard((-0.82, 0.3, 0.02), 0.36, 0.08, (0.1, 0.3), "ice")
    if rank >= 2:
        # Brittle: two long splitting shards brace the flanks and icicles hang from the eave.
        for side in (-1, 1):
            shard((side * 0.58, 0.24, 0.34), 1.55, 0.14, (side * 0.32, 0.0), "ice")
            shard((side * 0.6, 0.0, 0.5), 0.8, 0.09, (side * 0.62, -0.25), "ice_deep")
            box(0.18, 0.2, 0.1, (side * 0.62, 0.24, 0.3), "brass", rot=(0, 0, 0), bevel=0.02)
        for k in range(6):
            a = math.radians(60 * k + 30)
            cone(0.06, 0.32, (math.cos(a) * 0.72, math.sin(a) * 0.72, EAVE + 0.02), "ice", n=4,
                 rot=(math.pi, 0, 0))
    if rank >= 3:
        # Shatter: a crown of outward-splitting shards round a great central spike, on a brass collar.
        z = EAVE + 0.54
        cyl(0.4, 0.12, (0, 0, z - 0.02), "brass", n=6)
        cyl(0.42, 0.04, (0, 0, z + 0.02), "cloth_red", n=6, bevel=0.005)
        gem(0.22, 1.05, (0, 0, z), "ice", n=4)
        for k in range(6):
            a = math.radians(60 * k + 30)
            x, y = math.cos(a) * 0.28, math.sin(a) * 0.28
            # Lean outward: rotate about the axis perpendicular to the radius.
            gem(0.1, 0.62 if k % 2 else 0.5, (x, y, z + 0.04), "ice_deep" if k % 2 else "ice", n=4,
                rot=(-math.sin(a) * 0.62, math.cos(a) * 0.62, 0))


def glacier(rank):
    if rank >= 1:
        # Wide Pulse: a rounded glacier boulder settled on the right of the floe.
        sphere(0.36, (1.02, -0.14, 0.16), "ice", sub=1, scale=(1, 0.9, 0.85))
        sphere(0.24, (1.1, 0.26, 0.08), "ice_deep", sub=1, scale=(1, 1, 0.8))
        sphere(0.16, (0.84, -0.48, 0.05), "ice_deep", sub=1, scale=(1, 1, 0.7))
        # An iron frost-bell hung on a post sounds the pulse.
        beam((1.28, 0.1, 0), (1.28, 0.1, 0.78), 0.07, material="timber_dark")
        beam((1.28, 0.1, 0.74), (1.06, 0.1, 0.74), 0.05, material="timber_dark")
        cone(0.12, 0.18, (1.1, 0.1, 0.52), "iron", n=8, bevel=0.01)
        beam((1.1, 0.1, 0.68), (1.1, 0.1, 0.75), 0.02, material="iron_dark", bevel=0)
    if rank >= 2:
        # Permafrost: a ring of four rounded frost pillars bound in iron at the floe's corners.
        for k in range(4):
            a = math.radians(45 + 90 * k)
            x, y = math.cos(a) * 0.98, math.sin(a) * 0.98
            cyl(0.2, 0.14, (x, y, 0), "stone_dark", n=6)
            cyl(0.16, 0.62, (x, y, 0.12), "ice_deep", n=6, top=0.14)
            cyl(0.17, 0.06, (x, y, 0.4), "iron", n=6, bevel=0.01)
            sphere(0.19, (x, y, 0.78), "ice", sub=1, scale=(1, 1, 0.8))
            cyl(0.18, 0.04, (x, y, 0.62), "cloth_blue", n=6, bevel=0.005)
    if rank >= 3:
        # Hoarfrost: a broad rounded glacier dome bound by an iron ring, with ice lumps at its rim.
        z = EAVE + 0.54
        cyl(0.46, 0.1, (0, 0, z - 0.02), "iron", n=6)
        cyl(0.62, 0.1, (0, 0, z + 0.06), "iron", n=12, top=0.6, bevel=0.012)
        for k in range(6):
            a = math.radians(60 * k + 30)
            rr = 0.3 if k % 2 else 0.25
            sphere(rr, (math.cos(a) * 0.62, math.sin(a) * 0.62, z + 0.2), "ice_deep" if k % 2 else "ice",
                   sub=1, scale=(1, 1, 0.8))
        sphere(0.56, (0, 0.04, z + 0.42), "ice", sub=1, scale=(1, 1, 0.66))
        sphere(0.15, (0, -0.47, z + 0.42), frost(), sub=1, scale=(1, 0.6, 1))


def build(a, b):
    base(roof=a < 3 and b < 3)
    rime(a)
    glacier(b)
