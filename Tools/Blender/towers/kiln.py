# Kiln (Ember): a squat round stone furnace with a glowing fire-mouth under a red tiled bottle-kiln cap.
# Pyre (path A) grows a brazier, flame flues and an open cauldron. Siege (path B) grows iron mortars.
import math
import bpy
from kit import box, cyl, beam, sphere, group, mirror_x, mat, rgb, GLOW, rivets, lantern, crate, moss, ivy

EAVE = 1.28  # top of the furnace body, where the red cap starts


def ember():
    """kit's fire hue at a lower strength: big flame tongues stay orange instead of blooming white."""
    m = bpy.data.materials.get("kiln_ember")
    if m:
        return m
    m = mat("fire").copy()
    m.name = "kiln_ember"
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Emission Strength"].default_value = 1.0
    p.inputs["Base Color"].default_value = rgb(GLOW["fire"][0])
    return m


def flame(h, at, r=None, lean=0.0):
    """A low-poly flame: three orange tongues around a small yellow core."""
    r = h * 0.4 if r is None else r
    x, y, z = at
    cyl(r, h, (x, y, z), ember(), n=5, top=0, bevel=0, rot=(0, lean, 0))
    for s in (-1, 1):
        cyl(r * 0.6, h * 0.62, (x + s * r * 0.55, y + 0.02, z), ember(), n=5, top=0, bevel=0,
            rot=(0, s * 0.35 + lean, 0))
    cyl(r * 0.45, h * 0.5, (x, y - r * 0.35, z), "fire_core", n=5, top=0, bevel=0)


def cap_skirt():
    """The lower red tile course. It stays on every rank, so the family reads when the top changes."""
    cyl(0.94, 0.09, (0, 0, EAVE), "timber_dark", n=10, top=0.92)
    cyl(0.9, 0.44, (0, 0, EAVE + 0.09), "roof_red", n=10, top=0.58)
    cyl(0.62, 0.07, (0, 0, EAVE + 0.5), "timber_dark", n=10, top=0.6, bevel=0.012)


def base(cap=True):
    cyl(0.92, 0.2, (0, 0, 0), "stone_dark", n=8, top=0.86)
    cyl(0.9, 0.06, (0, 0, 0.2), "moss", n=8, top=0.84, bevel=0.01)
    # Battered round furnace on a dark plinth course, with a corbelled lip.
    cyl(0.8, EAVE - 0.24, (0, 0, 0.2), "stone", n=10, top=0.66)
    cyl(0.84, 0.16, (0, 0, 0.21), "stone_dark", n=10, top=0.8)
    cyl(0.68, 0.14, (0, 0, EAVE - 0.1), "stone_dark", n=10, top=0.8)
    # Four buttresses on the diagonals.
    for k in range(4):
        a = math.radians(45 + 90 * k)
        box(0.26, 0.34, 0.82, (math.cos(a) * 0.74, math.sin(a) * 0.74, 0.22), "stone_dark",
            rot=(0, 0, a + math.pi / 2), taper=0.72)
    # Fire-mouth: a dark stone arch, an iron grate and a bed of embers.
    box(0.56, 0.2, 0.42, (0, -0.72, 0.22), "stone_dark")
    cyl(0.28, 0.2, (0, -0.62, 0.64), "stone_dark", n=10, rot=(math.pi / 2, 0, 0))
    box(0.36, 0.04, 0.36, (0, -0.83, 0.26), "iron_dark", bevel=0.01)
    cyl(0.18, 0.04, (0, -0.81, 0.62), "iron_dark", n=10, rot=(math.pi / 2, 0, 0), bevel=0.01)
    box(0.3, 0.03, 0.14, (0, -0.855, 0.28), "fire", bevel=0)
    flame(0.26, (0, -0.84, 0.36), r=0.1)
    for x in (-0.12, 0, 0.12):
        box(0.035, 0.035, 0.52, (x, -0.88, 0.24), "iron", bevel=0.008)
    rivets([(sx * 0.23, -0.83, z) for sx in (-1, 1) for z in (0.32, 0.54)], r=0.025)
    # Stoker's corner: a coal heap, a leaning shovel, a crate, and a lantern on a bracket.
    for k, (x, y, r) in enumerate(((0.42, -0.98, 0.09), (0.52, -0.92, 0.07), (0.34, -1.06, 0.06), (0.46, -0.98, 0.07))):
        sphere(r, (x, y, 0.03 + (0.05 if k == 3 else 0)), "ember_rock", sub=1, scale=(1, 1, 0.8))
    beam((-0.44, -1.02, 0.04), (-0.36, -0.72, 0.8), 0.04, material="timber")
    box(0.14, 0.03, 0.17, (-0.45, -1.04, 0.0), "iron", rot=(math.radians(-18), 0, 0), bevel=0.01)
    crate((-0.68, -0.86, 0), size=0.2, rot=0.4)
    box(0.05, 0.16, 0.05, (0.44, -0.64, 0.86), "iron_dark", bevel=0.005)
    beam((0.44, -0.71, 0.78), (0.44, -0.71, 0.87), 0.02, material="iron_dark", bevel=0)
    lantern((0.44, -0.71, 0.58), glow="fire", scale=0.9)
    # Moss on the footing and ivy creeping up the front-left buttress.
    for a, r in ((115, 0.12), (160, 0.1), (20, 0.11), (300, 0.09)):
        t = math.radians(a)
        moss((math.cos(t) * 0.84, math.sin(t) * 0.84, 0.24), r)
    ivy([(-0.6, -0.62, z) for z in (0.32, 0.46, 0.6)])
    if cap:
        cap_skirt()
        # Bottle-kiln top: a second red course narrowing into a wide stack that vents fire.
        cyl(0.58, 0.46, (0, 0, EAVE + 0.57), "roof_red", n=10, top=0.28)
        cyl(0.27, 0.34, (0, 0, EAVE + 0.9), "stone_dark", n=8, top=0.25)
        cyl(0.3, 0.08, (0, 0, EAVE + 1.22), "stone_dark", n=8, top=0.31)
        cyl(0.21, 0.02, (0, 0, EAVE + 1.29), "fire", n=8, bevel=0)
        flame(0.34, (0, 0, EAVE + 1.25), r=0.15)


def pyre(rank):
    if rank >= 1:
        # Pitch: a brass brazier on an iron tripod and a pitch barrel on the left.
        x, y = -1.02, -0.3
        for k in range(3):
            a = math.radians(90 + 120 * k)
            beam((x + math.cos(a) * 0.22, y + math.sin(a) * 0.22, 0), (x, y, 0.58), 0.06, material="iron")
        cyl(0.13, 0.22, (x, y, 0.52), "brass", n=8, top=0.26)
        cyl(0.22, 0.03, (x, y, 0.72), "ember_rock", n=8, bevel=0.005)
        flame(0.4, (x, y, 0.72), r=0.16)
        cyl(0.19, 0.4, (-1.02, 0.24, 0), "timber", n=8)
        for z in (0.06, 0.3):
            cyl(0.2, 0.04, (-1.02, 0.24, z), "iron", n=8, bevel=0.005)
        cyl(0.16, 0.02, (-1.02, 0.24, 0.4), "iron_dark", n=8, bevel=0.005)
    if rank >= 2:
        # Wildfire: a brass collar and two flared brass flues venting flame either side of the cap.
        cyl(0.79, 0.1, (0, 0, 0.86), "brass", n=10, top=0.77, bevel=0.015)

        def flue(side):
            x = side * 0.78
            rivets([(x - side * 0.08, 0.06, 0.98), (x - side * 0.08, 0.06, 0.94)], r=0.02)
            parts = [box(0.2, 0.18, 0.16, (x - side * 0.08, 0.16, 0.9), "iron_dark"),
                     cyl(0.13, 1.35, (x, 0.16, 0.8), "brass", n=8),
                     cyl(0.15, 0.07, (x, 0.16, 1.32), "iron_dark", n=8, bevel=0.01),
                     cyl(0.13, 0.26, (x, 0.16, 2.1), "brass", n=8, top=0.24),
                     cyl(0.25, 0.05, (x, 0.16, 2.33), "iron_dark", n=8, bevel=0.01)]
            flame(0.42, (x, 0.16, 2.36), r=0.17)
            return parts
        mirror_x(flue)
    if rank >= 3:
        # Cinderfield: the cap opens into a great brass cauldron of molten fire that spills down the tiles.
        z = EAVE + 0.57
        cyl(0.5, 0.2, (0, 0, z - 0.02), "iron_dark", n=10, top=0.44)
        cyl(0.44, 0.56, (0, 0, z + 0.16), "brass", n=10, top=0.78)
        cyl(0.82, 0.09, (0, 0, z + 0.7), "iron_dark", n=10, top=0.8, bevel=0.015)
        cyl(0.7, 0.03, (0, 0, z + 0.7), "fire", n=10, bevel=0)
        for k in range(4):
            a = math.radians(30 + 90 * k)
            box(0.12, 0.2, 0.5, (math.cos(a) * 0.62, math.sin(a) * 0.62, z + 0.25), "iron_dark",
                rot=(0, 0, a + math.pi / 2), taper=0.8)
        flame(0.85, (0, 0.06, z + 0.72), r=0.32)
        flame(0.55, (-0.38, 0.14, z + 0.72), r=0.2, lean=-0.25)
        flame(0.58, (0.38, 0.12, z + 0.72), r=0.21, lean=0.25)


def siege(rank):
    if rank >= 1:
        # Heavy Shot: a squat iron mortar on an oak bed and a pile of shot, front right.
        tilt = (0, math.radians(38), 0)
        bed = [box(0.5, 0.44, 0.16, (0, 0, 0), "timber_dark"),
               cyl(0.22, 0.44, (0, 0, 0.12), "iron", n=8, top=0.18, rot=tilt),
               cyl(0.24, 0.07, (0, 0, 0.12), "iron_dark", n=8, rot=tilt, bevel=0.01),
               cyl(0.15, 0.03, (0.27, 0, 0.47), "iron_dark", n=8, rot=tilt, bevel=0)]
        group(bed, (1.0, -0.34, 0), (0, 0, math.radians(-25)))
        for x, y, z in ((1.12, 0.16, 0.1), (0.92, 0.2, 0.1), (1.04, 0.34, 0.1), (1.03, 0.24, 0.26)):
            sphere(0.1, (x, y, z), "iron_dark")
    if rank >= 2:
        # Concussion: iron hoops round the furnace and a braced gantry holding a heavier mortar.
        for z in (0.5, 0.92):
            cyl(0.79 - (z - 0.2) * 0.13, 0.07, (0, 0, z), "iron", n=10, bevel=0.01)
        x, y = 1.02, 0.4
        for sy in (-1, 1):
            beam((x + 0.2, y + sy * 0.17, 0), (x + 0.15, y + sy * 0.17, 0.98), 0.1, material="timber_dark")
            beam((0.66, y + sy * 0.17, 0.3), (x + 0.12, y + sy * 0.17, 0.92), 0.07, material="iron")
        box(0.6, 0.52, 0.1, (x + 0.02, y, 0.94), "plank")
        m = [cyl(0.22, 0.56, (0, 0, 0), "iron", n=8, top=0.19),
             cyl(0.24, 0.08, (0, 0, 0.5), "iron_dark", n=8, bevel=0.01),
             cyl(0.16, 0.03, (0, 0, 0.57), "iron_dark", n=8, bevel=0),
             cyl(0.23, 0.07, (0, 0, 0.14), "cloth_blue", n=8, bevel=0.01)]
        group(m, (x + 0.02, y, 1.02), (math.radians(10), math.radians(30), 0))
    if rank >= 3:
        # Meteor: the cap carries a great iron mortar on a turntable, loaded with a burning boulder.
        z = EAVE + 0.57
        cyl(0.62, 0.12, (0, 0, z - 0.02), "iron_dark", n=10, bevel=0.015)
        for side in (-1, 1):
            box(0.13, 0.56, 0.52, (side * 0.46, 0.05, z + 0.08), "timber_dark", taper=0.8)
        m = [cyl(0.44, 0.9, (0, 0, -0.3), "iron", n=10, top=0.37),
             cyl(0.47, 0.11, (0, 0, 0.5), "iron_dark", n=10, bevel=0.015),
             cyl(0.46, 0.09, (0, 0, 0.02), "cloth_blue", n=10, bevel=0.01),
             cyl(0.09, 1.04, (0, 0.52, 0.0), "iron_dark", n=8, rot=(math.pi / 2, 0, 0)),
             sphere(0.36, (0, 0, 0.76), "ember_rock", scale=(1, 1, 0.92))]
        # Molten seams: two flattened glowing shells poke through the rock as crossing cracks.
        m.append(sphere(0.375, (0, 0, 0.76), ember(), scale=(1, 0.2, 0.9)))
        m.append(sphere(0.375, (0, 0, 0.76), ember(), scale=(0.2, 1, 0.9)))
        group(m, (0, 0.05, z + 0.55), (math.radians(8), math.radians(38), 0))
        flame(0.42, (0.46, -0.06, z + 1.38), r=0.2, lean=-0.3)  # the boulder burns


def build(a, b):
    base(cap=a < 3 and b < 3)
    if a >= 3 or b >= 3:
        cap_skirt()
    pyre(a)
    siege(b)
