# Posing helpers for goblin, wolf, shade and mender walk cycles. Runs inside Blender.
# Limbs are nested empties: each link is built hanging straight down (-Z) from its joint at the
# origin, and swings in the XZ plane. Swing angles are degrees, positive = toward +X (forward).
import math
import bpy
from kit import group

TURN = -25.0  # degrees about Z: the walker faces +X and turns its face partly toward the camera


def chain(at, links, swings):
    """Joint chain from `at`: links[k] = (parts, length), swings[k] = degrees relative to the parent."""
    child = None
    for k in range(len(links) - 1, -1, -1):
        parts, length = links[k]
        joint = group(list(parts) + ([child] if child else []), rot=(0, -math.radians(swings[k]), 0))
        if child:
            child.location = (0, 0, -length)
        child = joint
    child.location = at
    return child


def ik(hip, ankle, l1, l2, back=False):
    """Swings (upper, lower, level) that put a two-link leg's end at `ankle` (x, z) from `hip` (x, z).
    The knee points forward, or backward for a hock. `level` keeps the foot flat."""
    vx, vz = ankle[0] - hip[0], ankle[1] - hip[1]
    d = max(min(math.hypot(vx, vz), (l1 + l2) * 0.999), abs(l1 - l2) + 1e-3)
    aim = math.atan2(vx, -vz)
    a1 = math.acos((l1 * l1 + d * d - l2 * l2) / (2 * l1 * d))
    knee = math.acos((l1 * l1 + l2 * l2 - d * d) / (2 * l1 * l2))
    s = -1 if back else 1
    upper = math.degrees(aim + s * a1)
    lower = -s * math.degrees(math.pi - knee)
    return upper, lower, -(upper + lower)


def finish(lift=0.0, ground=True, turn=TURN):
    """Gather everything built into one root, turn it toward the camera and set it on the ground:
    the lowest vertex lands at z = `lift`, so planted feet touch the ground point in every frame."""
    scene = bpy.context.scene
    tops = [o for o in scene.objects
            if o.parent is None and o.type in ("MESH", "EMPTY") and not o.is_shadow_catcher]
    root = group(tops, rot=(0, 0, math.radians(turn)))
    if ground:
        bpy.context.view_layer.update()
        low = min((o.matrix_world @ v.co).z for o in scene.objects
                  if o.type == "MESH" and not o.is_shadow_catcher for v in o.data.vertices)
        root.location.z = lift - low
    else:
        root.location.z = lift
    return root


def tone(name, hexv, kind="organic"):
    """A foe-only matte colour with a kit procedural surface, usable by name in any kit primitive.
    kit.mat finds it by its "k_" name, so it behaves like a palette entry."""
    import kit
    if not bpy.data.materials.get("k_" + name):
        m = bpy.data.materials.new("k_" + name)
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = kit.rgb(hexv)
        p.inputs["Roughness"].default_value = 0.82
        kit.surface(m, hexv, kind)
    return name


def glow(name, hexv, strength):
    """A softer emissive than kit.GLOW for accents that must not blow out to white."""
    import kit
    if not bpy.data.materials.get("k_" + name):
        m = bpy.data.materials.new("k_" + name)
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = kit.rgb(hexv)
        p.inputs["Emission Color"].default_value = kit.rgb(hexv)
        p.inputs["Emission Strength"].default_value = strength
    return name


def skirt(top_r, top_z, bot_r, bot_z, drops, trail=0.0, material="cloth_red", n_top=None, spin=0.0):
    """A robe or cape: a frustum whose hem is a ring of ragged points. `drops` lists how far each
    point hangs below `bot_z` (alternate long and short for tatters). `trail` sweeps the hem back
    (-X) in proportion to depth and to how far round the back each point is: cloth dragging behind."""
    import bmesh
    import kit
    n = len(drops)
    n_top = n_top or max(3, n // 2)
    bm = bmesh.new()
    top = [bm.verts.new((math.cos(2 * math.pi * k / n_top + spin) * top_r,
                         math.sin(2 * math.pi * k / n_top + spin) * top_r, top_z)) for k in range(n_top)]
    hem = []
    for j, d in enumerate(drops):
        a = 2 * math.pi * j / n + spin
        z = bot_z - d
        back = 0.5 - 0.5 * math.cos(a)
        r = bot_r * (1.0 + 0.25 * d)
        hem.append(bm.verts.new((math.cos(a) * r - trail * back * (top_z - z), math.sin(a) * r, z)))
    bm.faces.new(top)
    # Each top edge fans down to the hem points beneath it.
    per = n / n_top
    for k in range(n_top):
        lo, hi = round(k * per), round((k + 1) * per)
        ring = [hem[j % n] for j in range(lo, hi + 1)]
        bm.faces.new([top[(k + 1) % n_top], top[k]] + ring)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = kit._obj("skirt", bm)
    return kit._finish(ob, material, 0)
