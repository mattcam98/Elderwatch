# Shared shapes for the Belfry tower and the hero portraits: a lathe for bells and limbs,
# and a bell built from it. Not a render target itself (no FRAME).
import math
import bmesh
from kit import _obj, _finish, box, sphere


def lathe(profile, at=(0, 0, 0), material="bronze", n=10, rot=(0, 0, 0), bevel=0.02, spin=0.0, scale=(1, 1, 1)):
    """Revolve (radius, z) pairs, bottom to top, about Z. A radius of 0 at either end closes to a point."""
    bm = bmesh.new()
    rings = []
    for r, z in profile:
        if r < 1e-4:
            rings.append([bm.verts.new((0, 0, z))])
        else:
            rings.append([bm.verts.new((math.cos(2 * math.pi * k / n + spin) * r,
                                        math.sin(2 * math.pi * k / n + spin) * r, z)) for k in range(n)])
    for lo, hi in zip(rings, rings[1:]):
        for k in range(n):
            if len(lo) == 1 and len(hi) == 1:
                continue
            if len(lo) == 1:
                bm.faces.new((lo[0], hi[k], hi[(k + 1) % n]))
            elif len(hi) == 1:
                bm.faces.new((lo[k], lo[(k + 1) % n], hi[0]))
            else:
                bm.faces.new((lo[k], lo[(k + 1) % n], hi[(k + 1) % n], hi[k]))
    if len(rings[0]) > 1:
        bm.faces.new(list(reversed(rings[0])))
    if len(rings[-1]) > 1:
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _obj("lathe", bm)
    ob.location = at
    ob.rotation_euler = rot
    ob.scale = scale
    return _finish(ob, material, bevel)


# A flared bell, unit height: lip, waist, shoulder, crown.
BELL = [(0.56, 0.0), (0.52, 0.07), (0.41, 0.17), (0.35, 0.42), (0.33, 0.66), (0.27, 0.82), (0.14, 0.9), (0.0, 0.92)]


def bell(h, at, material="bronze", n=10, clapper="iron_dark"):
    """A bell `h` tall whose mouth rests at `at`, with a crown loop and a clapper ball in the mouth."""
    x, y, z = at
    parts = [lathe([(r * h, z0 * h) for r, z0 in BELL], at, material, n, bevel=min(0.02, h * 0.05)),
             box(0.16 * h, 0.07 * h, 0.14 * h, (x, y, z + 0.88 * h), material, bevel=0.01)]
    if clapper:
        parts.append(sphere(0.11 * h, (x, y, z + 0.02 * h), clapper, sub=1))
    return parts


# MARK: Figures

import kit
from mathutils import Vector


def tone(name, hexv, kind="cloth", metal=False):
    """A palette colour the kit lacks (skin, hair, steel), made the kit's way and cached under its name."""
    if name not in kit.PALETTE:
        kit.PALETTE[name] = hexv
        m = kit.bpy.data.materials.new("k_" + name)
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = kit.rgb(hexv)
        p.inputs["Metallic"].default_value = 0.55 if metal else 0.0
        p.inputs["Roughness"].default_value = 0.45 if metal else 0.82
        kit.surface(m, hexv, kind)
    return name


def limb(a, b, r0, r1=None, material="leather", n=6, bevel=0.015):
    """A tapered prism from point a (radius r0) to point b (radius r1): arms, legs, hafts."""
    a, b = Vector(a), Vector(b)
    ob = lathe([(r0, 0), (r0 if r1 is None else r1, (b - a).length)], a, material, n, bevel=bevel)
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
    return ob


def plinth(r=0.5):
    """The round stone-rimmed patch of turf every portrait stands on."""
    kit.cyl(r, 0.08, (0, 0, 0), "stone_dark", n=12, top=r - 0.02)
    kit.cyl(r - 0.03, 0.03, (0, 0, 0.08), "moss", n=12, top=r - 0.06, bevel=0.01)
    kit.rubble((0, 0, 0.0), r + 0.02, count=4, seed=3)
    kit.moss((r * 0.55, -r * 0.45, 0.1), 0.08)


def figure(parts, turn=25, at=(0, 0, 0)):
    """Gather a figure built facing -Y and turn it `turn` degrees towards the right of the frame."""
    return kit.group(parts, at=at, rot=(0, 0, math.radians(turn)))


def collect(fn):
    """Run fn() and return every object it created, so a whole figure can be grouped and turned."""
    before = set(kit.bpy.data.objects)
    fn()
    return [o for o in kit.bpy.data.objects if o not in before and o.parent is None and o.type != "CAMERA"]
