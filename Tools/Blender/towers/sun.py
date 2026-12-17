# Dawn (sun): a whitewashed square tower on stone quoins, an open belvedere holding a small sun,
# under a gold-ribbed ivory dome. Judgement (path A) grows a lance, mirrors and a great solar disc.
# Beacon (path B) raises a banner, a lantern mast, then a lighthouse crown with a bowl of gold.
import math
import bpy
from kit import (box, cyl, cone, beam, poly, sphere, rgb, group, rivets, lantern, barrel, crate,
                 ivy, moss, rubble, banner, surface)

DECK = 1.48   # belvedere floor
LINTEL = DECK + 0.62  # belvedere roof slab
DOME = LINTEL + 0.12
FACE = (math.radians(58), 0, 0)  # turns a disc to face the gameplay camera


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


def ivory(kind="masonry"):
    """Palette ivory clips to white under the key light. A step darker keeps the blocks and
    shingles readable while still landing as ivory in the sprite."""
    name = "dawn_" + kind
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Roughness"].default_value = 0.82
    surface(m, 0xD4C6A2 if kind == "masonry" else 0xD9C9A0, kind)
    return m


def sunlight():
    return glow("dawn_sun", 0xFFD25A, 2.2)


def sunburst(r, rays, at, ray_len, core=None, depth=0.05, material="gold"):
    """A disc with triangular rays, built flat then turned to face the camera."""
    parts = [cyl(r, depth, (0, 0, 0), material, n=max(12, rays), bevel=0.012)]
    for k in range(rays):
        a = 2 * math.pi * k / rays
        w = math.pi / rays * 0.8
        pts = [(math.cos(a - w) * r * 0.92, math.sin(a - w) * r * 0.92),
               (math.cos(a) * (r + ray_len), math.sin(a) * (r + ray_len)),
               (math.cos(a + w) * r * 0.92, math.sin(a + w) * r * 0.92)]
        # poly() extrudes x/z outlines along Y; build in XZ then lie the whole group down.
        parts.append(poly(pts, depth * 0.8, (0, 0, depth / 2), material, rot=(math.pi / 2, 0, 0)))
    if core:
        parts.append(cyl(r * 0.62, depth, (0, 0, depth * 0.6), core, n=12, bevel=0.01))
    return group(parts, at, FACE)


def base(dome=True, finial=True, pinnacle_back_left=True):
    cyl(0.92, 0.2, (0, 0, 0), "stone_dark", n=8, top=0.86)
    cyl(0.9, 0.06, (0, 0, 0), "moss", n=8, top=0.84, bevel=0.01)
    # Whitewashed body on stone quoins, belted in gold.
    box(1.16, 1.16, 1.2, (0, 0, 0.18), ivory(), taper=0.94)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k, z in enumerate((0.2, 0.46, 0.72, 0.98)):
                w = 0.24 if k % 2 == 0 else 0.17
                box(w, w, 0.24, (sx * 0.54, sy * 0.54, z), "stone", bevel=0.025)
    box(1.22, 1.22, 0.07, (0, 0, 1.24), "gold", bevel=0.012)
    box(1.3, 1.3, 0.1, (0, 0, 1.31), "stone", bevel=0.02)
    # Arched door on a step, strapped in iron, with a gold sun over it.
    box(0.5, 0.2, 0.06, (0, -0.66, 0.18), "stone", bevel=0.015)
    box(0.36, 0.06, 0.38, (0, -0.585, 0.22), "timber_dark", bevel=0.01)
    cyl(0.18, 0.06, (0, -0.555, 0.6), "timber_dark", n=8, rot=(math.pi / 2, 0, 0))
    box(0.27, 0.07, 0.34, (0, -0.6, 0.24), "plank", bevel=0.01)
    cyl(0.135, 0.07, (0, -0.57, 0.58), "plank", n=8, rot=(math.pi / 2, 0, 0))
    for z in (0.32, 0.5):
        box(0.29, 0.02, 0.035, (0, -0.64, z), "iron_dark", bevel=0.0)
        rivets([(-0.09, -0.655, z + 0.018), (0.09, -0.655, z + 0.018)], 0.018)
    sunburst(0.08, 8, (0, -0.6, 0.98), 0.06, depth=0.04)
    lantern((-0.3, -0.63, 0.62), glow("dawn_lamp", 0xFFB45A, 1.4), scale=0.8)
    beam((-0.3, -0.57, 0.68), (-0.3, -0.63, 0.68), 0.025, material="iron_dark")
    # Slit windows.
    for sx in (-1, 1):
        box(0.07, 0.04, 0.22, (sx * 0.2, -0.56, 0.86), "iron_dark", bevel=0.0)
    # Weathering and life at the foot.
    for x, y in ((-0.66, -0.4), (0.62, -0.62), (0.72, 0.3), (-0.3, -0.8)):
        moss((x, y, 0.2), 0.1)
    ivy([(0.6, -0.3, z) for z in (0.3, 0.45, 0.62)] + [(0.6, -0.18, 0.78)], size=0.055)
    rubble((0, 0, 0), 0.98, count=8, seed=11)
    crate((0.5, -0.86, 0.0), 0.2, rot=-0.35)
    barrel((0.78, -0.62, 0.0), r=0.11, h=0.24)
    # Belvedere: four columns round a small sun on a pedestal.
    box(1.44, 1.44, 0.12, (0, 0, 1.36), "stone")
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * 0.56, sy * 0.56
            box(0.2, 0.2, 0.06, (x, y, DECK), "stone", bevel=0.015)
            cyl(0.075, LINTEL - DECK - 0.12, (x, y, DECK + 0.06), ivory(), n=8)
            box(0.2, 0.2, 0.06, (x, y, LINTEL - 0.06), "gold", bevel=0.015)
    cyl(0.16, 0.08, (0, -0.1, DECK), "stone", n=8, top=0.12)
    cyl(0.15, 0.04, (0, -0.1, DECK + 0.07), "gold", n=8, bevel=0.01)
    sphere(0.18, (0, -0.1, DECK + 0.24), sunlight(), sub=2)
    box(1.44, 1.44, 0.12, (0, 0, LINTEL), ivory())
    box(1.47, 1.47, 0.04, (0, 0, LINTEL + 0.02), "gold", bevel=0.01)
    if dome:
        cyl(0.72, 0.2, (0, 0, DOME), ivory("shingle"), n=8, top=0.64, spin=math.pi / 8)
        cyl(0.64, 0.22, (0, 0, DOME + 0.2), ivory("shingle"), n=8, top=0.44, spin=math.pi / 8)
        cyl(0.44, 0.16, (0, 0, DOME + 0.42), ivory("shingle"), n=8, top=0.14, spin=math.pi / 8)
        cyl(0.73, 0.05, (0, 0, DOME - 0.01), "gold", n=8, spin=math.pi / 8, bevel=0.01)
        cyl(0.645, 0.035, (0, 0, DOME + 0.19), "gold", n=8, spin=math.pi / 8, bevel=0.008)
        cyl(0.445, 0.035, (0, 0, DOME + 0.41), "gold", n=8, spin=math.pi / 8, bevel=0.008)
        cyl(0.16, 0.05, (0, 0, DOME + 0.56), "gold", n=8, bevel=0.01)
    # Gold-tipped pinnacles on the corners of the belvedere roof.
    for sx in (-1, 1):
        for sy in (-1, 1):
            if (sx, sy) == (-1, 1) and not pinnacle_back_left:
                continue
            x, y = sx * 0.63, sy * 0.63
            box(0.18, 0.18, 0.1, (x, y, DOME), ivory(), bevel=0.015)
            cone(0.1, 0.3, (x, y, DOME + 0.1), ivory("shingle"), n=4)
            sphere(0.045, (x, y, DOME + 0.42), "gold")
    if dome and finial:
        cyl(0.04, 0.3, (0, 0, DOME + 0.58), "gold", n=6)
        sphere(0.06, (0, 0, DOME + 0.62), "gold")
        sunburst(0.07, 8, (0, 0, DOME + 0.9), 0.06, core=sunlight(), depth=0.04)


def judgement(rank):
    if rank >= 1:
        # Sunlance: a brass lance on a bracket at the left, a burning lens behind its gold head.
        lance = [cyl(0.07, 0.5, (0, 0, 0), "brass", n=8, top=0.05),
                 cyl(0.1, 0.05, (0, 0, 0.48), "brass", n=8, bevel=0.012),
                 cyl(0.075, 0.04, (0, 0, 0.5), sunlight(), n=8, bevel=0.0),
                 cone(0.06, 0.24, (0, 0, 0.54), "gold", n=4),
                 cyl(0.09, 0.1, (0, 0, -0.04), "iron_dark", n=8, bevel=0.012)]
        group(lance, (-0.82, -0.2, 1.42), (0, math.radians(-50), math.radians(25)))
        beam((-0.6, -0.15, 1.36), (-0.84, -0.2, 1.42), 0.07, material="iron")
        beam((-0.6, -0.15, 1.18), (-0.82, -0.2, 1.36), 0.05, material="iron_dark")
        banner((-0.78, -0.28, 1.26), w=0.16, h=0.26, cloth="cloth_red", trim="brass")
    if rank >= 2:
        # Radiance: two round mirrors on brass arms at the front corners, tilted to the lane.
        for s in (-1, 1):
            beam((s * 0.62, -0.62, LINTEL + 0.1), (s * 0.92, -0.5, LINTEL + 0.5), 0.06, material="brass")
            beam((s * 0.62, 0.62, LINTEL + 0.1), (s * 0.92, -0.42, LINTEL + 0.48), 0.045, material="brass")
            mirror = [cyl(0.22, 0.05, (0, 0, 0), "brass", n=10, bevel=0.012),
                      cyl(0.17, 0.05, (0, 0, 0.02), "ice", n=10, bevel=0.005)]
            group(mirror, (s * 0.95, -0.52, LINTEL + 0.55), (math.radians(60), s * math.radians(-30), 0))
    if rank >= 3:
        # Solar Flare: a great rayed solar disc crowns the dome, the sun blazing at its heart.
        cyl(0.05, 0.4, (0, 0, DOME + 0.5), "brass", n=6)
        sunburst(0.34, 12, (0, -0.06, DOME + 0.64), 0.26, core=sunlight(), depth=0.07)


def beacon(rank):
    if rank >= 1:
        # Inspire: a blue banner on an iron pole at the right, with a hanging lantern.
        x, y = 0.88, -0.28
        box(0.22, 0.22, 0.1, (x, y, 0.16), "stone_dark", bevel=0.015)
        cyl(0.035, 1.85, (x, y, 0.2), "iron", n=6)
        cone(0.05, 0.12, (x, y, 2.05), "iron", n=4)
        beam((x - 0.05, y, 1.9), (x + 0.3, y, 1.9), 0.04, material="iron")
        banner((x + 0.02, y - 0.04, 1.86), w=0.26, h=0.55, cloth="cloth_blue", trim="iron")
        beam((x + 0.28, y, 1.9), (x + 0.28, y, 1.72), 0.015, material="iron_dark")
        lantern((x + 0.28, y, 1.56), glow("dawn_lamp", 0xFFB45A, 1.4), scale=0.9)
    if rank >= 2:
        # Revelation: a tall lantern mast at the back-left corner, its lamp watching for Shades.
        x, y = -0.6, 0.6
        cyl(0.06, 0.66, (x, y, LINTEL + 0.1), "iron", n=6, top=0.045)
        box(0.2, 0.2, 0.1, (x, y, LINTEL + 0.08), "stone_dark", bevel=0.015)
        rivets([(x + 0.07, y - 0.105, LINTEL + 0.13), (x - 0.07, y - 0.105, LINTEL + 0.13)], 0.018)
        cyl(0.16, 0.05, (x, y, LINTEL + 0.72), "iron_dark", n=8, bevel=0.01)
        cyl(0.12, 0.2, (x, y, LINTEL + 0.77), sunlight(), n=6, bevel=0.0)
        for k in range(6):
            a = k * math.pi / 3
            box(0.025, 0.025, 0.2, (x + math.cos(a) * 0.12, y + math.sin(a) * 0.12, LINTEL + 0.77), "iron_dark", bevel=0.0)
        cone(0.17, 0.16, (x, y, LINTEL + 0.97), "iron_dark", n=6)
    if rank >= 3:
        # Tithe: the dome becomes a lighthouse lantern room, capped with an offering bowl of gold.
        cyl(0.6, 0.06, (0, 0, DOME), "iron", n=8, spin=math.pi / 8, bevel=0.015)
        for k in range(12):
            a = k * math.pi / 6
            box(0.03, 0.03, 0.18, (math.cos(a) * 0.55, math.sin(a) * 0.55, DOME + 0.06), "iron_dark", bevel=0.0)
        cyl(0.57, 0.03, (0, 0, DOME + 0.22), "iron_dark", n=12, bevel=0.0)
        cyl(0.42, 0.48, (0, 0, DOME + 0.06), sunlight(), n=8, spin=math.pi / 8, bevel=0.0)
        for k in range(8):
            a = math.pi / 8 + k * math.pi / 4
            box(0.05, 0.05, 0.48, (math.cos(a) * 0.43, math.sin(a) * 0.43, DOME + 0.06), "iron_dark", bevel=0.0)
        cyl(0.46, 0.05, (0, 0, DOME + 0.54), "iron_dark", n=8, spin=math.pi / 8, bevel=0.012)
        cone(0.54, 0.3, (0, 0, DOME + 0.58), ivory("shingle"), n=8, spin=math.pi / 8)
        cyl(0.1, 0.12, (0, 0, DOME + 0.82), "gold", n=8, top=0.26, bevel=0.015)
        sphere(0.24, (0, 0, DOME + 0.92), "gold", sub=2, scale=(1, 1, 0.38))
        for k, (x, y, tilt) in enumerate(((-0.12, -0.12, 0.5), (0.1, -0.14, -0.4), (0.02, -0.02, 0.2))):
            cyl(0.06, 0.02, (x, y, DOME + 1.0), "gold", n=8, rot=(tilt, tilt * 0.5, 0), bevel=0.005)


def build(a, b):
    base(dome=b < 3, finial=a < 3, pinnacle_back_left=b < 2)
    judgement(a)
    beacon(b)
