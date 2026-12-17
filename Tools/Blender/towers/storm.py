# Storm: an octagonal cool-stone tower with a plum drum under a violet spire, crowned by a brass
# lightning rod and a small charged orb. Tempest (path A) multiplies brass rods into a thunderhead.
# Conduit (path B) grows copper coils and tesla pylons, then a ringed broadcasting mast.
import math
import bpy
from kit import (box, cyl, cone, beam, poly, crenels, sphere, rgb, _finish, rivets, lantern, barrel,
                 crate, ivy, moss, rubble, banner)

O = math.pi / 8  # turn an octagon so a flat face looks down the lane
EAVE = 2.08      # foot of the violet spire
SPIRE = 0.8
APEX = EAVE + SPIRE


def glow(name, hexv, strength):
    """kit's glows clip to white in the sprite. A softer emission keeps the hue as a small accent."""
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = rgb(hexv)
    p.inputs["Emission Color"].default_value = rgb(hexv)
    p.inputs["Emission Strength"].default_value = strength
    return m


def spark():
    return glow("storm_spark", 0xB48CFF, 1.6)


def halo(major, minor, at, material="bronze"):
    """A chunky low-poly torus: tesla toroids and broadcast rings."""
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, major_segments=12,
                                     minor_segments=6, location=at)
    return _finish(bpy.context.active_object, material, 0)


def bolt(points, w=0.045):
    """A zigzag of glowing arc between points: small, deliberate magic."""
    return [beam(points[k], points[k + 1], w, material=spark(), bevel=0) for k in range(len(points) - 1)]


def base(spire=SPIRE, rod=True):
    cyl(0.92, 0.2, (0, 0, 0), "stone_dark", n=8, top=0.86)
    cyl(0.9, 0.06, (0, 0, 0), "moss", n=8, top=0.84, bevel=0.01)
    # Battered lower body, a plum string course, then a narrower upper body.
    cyl(0.7, 0.82, (0, 0, 0.18), "stone_cool", n=8, top=0.62, spin=O)
    cyl(0.68, 0.11, (0, 0, 0.98), "plum", n=8, spin=O)
    cyl(0.6, 0.46, (0, 0, 1.08), "stone_cool", n=8, top=0.57, spin=O)
    for k in range(8):  # buttresses on the corners of the batter
        a = O + math.pi / 4 * k
        box(0.17, 0.15, 0.55, (math.cos(a) * 0.68, math.sin(a) * 0.68, 0.18), "stone_dark",
            rot=(0, 0, a), taper=0.7)
    # Arched door.
    box(0.36, 0.06, 0.4, (0, -0.62, 0.2), "timber_dark", bevel=0.01)
    cyl(0.18, 0.06, (0, -0.59, 0.6), "timber_dark", n=8, rot=(math.pi / 2, 0, 0))
    box(0.26, 0.07, 0.36, (0, -0.635, 0.22), "plank", bevel=0.01)
    cyl(0.13, 0.07, (0, -0.605, 0.58), "plank", n=8, rot=(math.pi / 2, 0, 0))
    for z in (0.3, 0.5):  # iron straps and studs on the door
        box(0.28, 0.02, 0.035, (0, -0.675, z), "iron_dark", bevel=0.0)
        rivets([(-0.09, -0.69, z + 0.018), (0.09, -0.69, z + 0.018)], 0.018)
    # A brass bolt carved over the door: the house sign.
    poly([(-0.06, 0.14), (0.04, 0.14), (-0.005, 0.05), (0.06, 0.05), (-0.06, -0.12), (-0.02, 0.0), (-0.07, 0.0)],
         0.03, (0, -0.63, 0.88), "brass")
    lantern((0.28, -0.66, 0.6), glow("storm_lamp", 0xFFB45A, 1.4), scale=0.8)
    beam((0.28, -0.6, 0.66), (0.28, -0.66, 0.66), 0.025, material="iron_dark")
    # Copper lightning conductor stapled down the front-right corner to an earth spike.
    a = -3 * math.pi / 8
    c, d = math.cos(a), math.sin(a)
    beam((c * 0.74, d * 0.74, 0.2), (c * 0.65, d * 0.65, 0.98), 0.04, d=0.02, material="bronze", bevel=0.005)
    beam((c * 0.66, d * 0.66, 1.08), (c * 0.6, d * 0.6, 1.54), 0.04, d=0.02, material="bronze", bevel=0.005)
    rivets([(c * (0.73 - t * 0.08), d * (0.73 - t * 0.08), 0.3 + t * 0.6) for t in (0, 0.5, 1)], 0.02)
    cyl(0.04, 0.12, (c * 0.78, d * 0.78, 0.16), "iron_dark", n=6)
    # Weathering: moss on the footing, ivy up the left flank, loose stones and a supply crate.
    for x, y in ((-0.62, -0.5), (0.7, 0.35), (-0.2, -0.82), (0.45, -0.7)):
        moss((x, y, 0.2), 0.1)
    ivy([(-0.68, -0.2, z) for z in (0.3, 0.45, 0.6)] + [(-0.64, -0.08, 0.75)], size=0.055)
    rubble((0, 0, 0), 0.98, count=8, seed=7)
    crate((-0.42, -0.86, 0.0), 0.2, rot=0.4)
    barrel((-0.7, -0.68, 0.0), r=0.11, h=0.24)
    # Protruding blocks break up the upper body.
    for a, z in ((-math.pi / 2 - 0.5, 1.22), (-math.pi / 2 + 0.6, 1.36), (math.pi, 1.3)):
        box(0.14, 0.1, 0.08, (math.cos(a) * 0.6, math.sin(a) * 0.6, z), "stone_dark", rot=(0, 0, a + math.pi / 2), bevel=0.012)
    # Corbelled gallery with plum merlons.
    cyl(0.58, 0.14, (0, 0, 1.52), "stone_dark", n=8, top=0.82, spin=O)
    cyl(0.84, 0.1, (0, 0, 1.64), "slate", n=8, spin=O)
    crenels(0.76, 1.74, n=8, size=0.22, h=0.17, material="plum", phase=O + math.pi / 8)
    # Plum drum with three charged slits, a dark eave and the violet spire.
    cyl(0.52, 0.36, (0, 0, 1.72), "plum", n=8, spin=O)
    for k in (-1, 0, 1):
        a = -math.pi / 2 + k * math.pi / 4
        box(0.07, 0.05, 0.16, (math.cos(a) * 0.49, math.sin(a) * 0.49, 1.8), spark(), rot=(0, 0, a + math.pi / 2), bevel=0)
    cyl(0.84, 0.06, (0, 0, EAVE - 0.02), "iron_dark", n=8, spin=O, bevel=0.015)
    cone(0.88, spire, (0, 0, EAVE), "roof_violet", n=8, spin=O)
    for k in range(8):  # plum ridge caps down each hip
        a = O + k * math.pi / 4
        beam((math.cos(a) * 0.88, math.sin(a) * 0.88, EAVE), (0, 0, EAVE + spire), 0.05, material="plum", bevel=0.01)
    cyl(0.14, 0.08, (0, 0, EAVE + spire - 0.1), "brass", n=8, bevel=0.015)
    if rod:
        apex = EAVE + spire
        cyl(0.04, 0.36, (0, 0, apex - 0.1), "brass", n=6)
        cyl(0.08, 0.05, (0, 0, apex + 0.06), "brass", n=8)
        sphere(0.085, (0, 0, apex + 0.32), spark())


def tempest(rank):
    if rank >= 1:
        # Forked: a brass trident rod clamped to the left side, flying a red pennant.
        x, y = -1.0, -0.12
        beam((-0.57, y, 1.12), (x, y, 1.22), 0.07, material="iron")
        beam((-0.54, y, 1.45), (x, y, 1.42), 0.07, material="iron")
        cyl(0.05, 1.1, (x, y, 1.0), "brass", n=6)
        for z in (1.22, 1.42):
            cyl(0.075, 0.07, (x, y, z - 0.035), "iron_dark", n=6, bevel=0.01)
        cone(0.05, 0.16, (x, y, 2.1), "brass", n=4)
        for s in (-1, 1):
            beam((x, y, 1.95), (x + s * 0.2, y, 2.02), 0.05, material="brass")
            beam((x + s * 0.2, y, 2.02), (x + s * 0.2, y, 2.18), 0.05, material="brass")
            cone(0.045, 0.12, (x + s * 0.2, y, 2.18), "brass", n=4)
        poly([(0, 0), (0.3, -0.04), (0.24, -0.14), (0.3, -0.24), (0, -0.22)], 0.03, (x, y - 0.03, 1.85), "cloth_red")
    if rank >= 2:
        # Arc: a crown of four brass rods leaning out from the gallery, each tipped with a spark.
        cyl(0.86, 0.05, (0, 0, 1.69), "brass", n=8, spin=O, bevel=0.01)
        for k in range(4):
            a = math.pi / 4 + k * math.pi / 2
            lo = (math.cos(a) * 0.78, math.sin(a) * 0.78, 1.74)
            hi = (math.cos(a) * 1.06, math.sin(a) * 1.06, 2.72)
            beam(lo, hi, 0.08, material="brass")
            cyl(0.06, 0.05, hi, "brass", n=6)
            sphere(0.06, (hi[0], hi[1], hi[2] + 0.08), spark())
    if rank >= 3:
        # Thunderhead: a storm cloud skewered on the brass mast, bolts raking down past the spire.
        cyl(0.06, 0.72, (0, 0, APEX - 0.1), "brass", n=6)
        cz = APEX + 0.23
        # Dark slate underside, a lighter billow on top: reads as weather, not rock.
        under = [(0, 0.04, 0.0, 0.36), (-0.4, 0.06, -0.02, 0.3), (0.4, 0.06, -0.02, 0.3),
                 (-0.68, 0.1, -0.06, 0.2), (0.68, 0.1, -0.06, 0.2), (0, 0.3, 0.0, 0.3)]
        for x, y, z, r in under:
            sphere(r, (x, y, cz + z), "slate", sub=2, scale=(1.1, 1, 0.62), bevel=0.0)
        for x, y, z, r in ((-0.2, 0.0, 0.14, 0.26), (0.22, 0.02, 0.16, 0.24), (0, 0.16, 0.22, 0.22)):
            sphere(r, (x, y, cz + z), "stone_cool", sub=2, scale=(1.1, 1, 0.7), bevel=0.0)
        cone(0.07, 0.18, (0, 0, cz + 0.33), "brass", n=4)
        for s in (-1, 1):
            bolt([(s * 0.42, -0.16, cz - 0.1), (s * 0.3, -0.24, cz - 0.3), (s * 0.5, -0.3, cz - 0.42),
                  (s * 0.36, -0.36, cz - 0.62), (s * 0.48, -0.4, cz - 0.82)], 0.055)


def conduit(rank):
    if rank >= 1:
        # Overcharge: a copper coil on an iron stand at the right foot, linked to the wall.
        x, y = 0.88, -0.34
        box(0.34, 0.34, 0.14, (x, y, 0.16), "iron_dark")
        cyl(0.07, 0.9, (x, y, 0.3), "iron", n=6)
        for k in range(5):
            cyl(0.18, 0.07, (x, y, 0.42 + k * 0.12), "bronze", n=8, bevel=0.015)
        cyl(0.21, 0.05, (x, y, 1.02), "iron_dark", n=8, bevel=0.01)
        sphere(0.09, (x, y, 1.15), spark())
        beam((x, y, 0.95), (0.52, -0.2, 1.02), 0.05, material="bronze")
        cyl(0.11, 0.1, (x, y, 0.3), "cloth_blue", n=8, bevel=0.01)
        rivets([(x + sx * 0.13, y - 0.17, 0.3) for sx in (-1, 1)], 0.022)
    if rank >= 2:
        # Static: twin tesla pylons on stone pads behind the shoulders, copper toroids aloft.
        for s in (-1, 1):
            x, y = s * 0.9, 0.52
            box(0.36, 0.36, 0.2, (x, y, 0), "stone_dark")
            rivets([(x + sx * 0.12, y - 0.185, 0.14) for sx in (-1, 1)], 0.022)
            cyl(0.12, 1.9, (x, y, 0.2), "iron", n=4, top=0.06, spin=math.pi / 4)
            for k in range(3):
                cyl(0.13 - k * 0.015, 0.06, (x, y, 1.42 + k * 0.17), "bronze", n=8, bevel=0.015)
            halo(0.17, 0.075, (x, y, 2.08))
            sphere(0.08, (x, y, 2.2), spark())
            beam((x, y, 1.3), (s * 0.52, 0.36, 1.3), 0.05, material="iron_dark")
    if rank >= 3:
        # Stormcaller: the spire drops, and a tall iron mast broadcasts through three copper halos.
        apex = EAVE + 0.5
        cyl(0.1, 1.05, (0, 0, apex - 0.2), "iron", n=6, top=0.05)
        for k, r in enumerate((0.44, 0.33, 0.22)):
            halo(r, 0.07, (0, 0, apex + 0.16 + k * 0.28))
        sphere(0.1, (0, 0, apex + 0.92), spark())
        poly([(0, 0), (0.34, -0.04), (0.28, -0.13), (0.34, -0.22), (0, -0.2)], 0.03, (0.06, 0, apex + 0.78), "cloth_blue")


def build(a, b):
    base(spire=0.5 if b >= 3 else SPIRE, rod=a < 3 and b < 3)
    tempest(a)
    conduit(b)
