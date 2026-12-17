# Shared low-poly kit for every Elderwatch render: palette, materials, primitives, light and camera.
# Runs inside Blender. Units: one tower footprint is about 2 units across.
import math
import bpy
import bmesh
from mathutils import Vector, Matrix

# One palette for every family. Hues repeat across towers so the field reads as one set.
PALETTE = {
    "stone": 0xA9A08E, "stone_dark": 0x7E7667, "stone_cool": 0x9C9FA6, "slate": 0x4F5868,
    "timber": 0x7E5636, "timber_dark": 0x5B3C26, "plank": 0xA47A4C, "thatch": 0xC9A35E,
    "iron": 0x4C4B55, "iron_dark": 0x2E2D36, "brass": 0xC38A38, "gold": 0xE8B64E, "bronze": 0x9E6A35,
    "cloth_red": 0xA8402E, "cloth_blue": 0x3E5C92, "cloth_green": 0x4F7A3A, "ivory": 0xEDE3C8,
    "moss": 0x5E7F3A, "leaf": 0x4C7036, "leaf_light": 0x7FA14A, "bark": 0x5C4330,
    "roof_green": 0x4E7A3C, "roof_red": 0xA9472E, "roof_blue": 0x52749E, "roof_violet": 0x5D4A8C,
    "roof_ivory": 0xE6DCC2, "roof_slate": 0x4A5366, "roof_moss": 0x55702F,
    "ice": 0xA9E6F2, "ice_deep": 0x5FB6D6, "violet": 0x8E6AD0, "plum": 0x4A3570,
    "bone": 0xE4DCC6, "skin_goblin": 0x7FA347, "skin_dark": 0x3C3A4A, "fur": 0x6E6A72,
    "fur_dark": 0x47434D, "leather": 0x6B4630, "ember_rock": 0x3A2A2A,
}
# Emissive accents, strength tuned so they stay readable without blooming in the sprite.
GLOW = {
    "fire": (0xFF8A2A, 4.5), "fire_core": (0xFFD060, 5.0), "frost": (0x8FEFFF, 2.6),
    "arc": (0xC9A6FF, 6.0), "sun": (0xFFD866, 6.0), "blight": (0x9BE05A, 3.5),
    "eye": (0xFFE08A, 8.0), "eye_red": (0xFF5A3A, 8.0), "rune": (0x8FE3D6, 4.0), "heal": (0x9CF08A, 4.0),
}

def rgb(hexv):
    """sRGB hex to linear RGBA."""
    def lin(c):
        c /= 255
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (lin(hexv >> 16 & 255), lin(hexv >> 8 & 255), lin(hexv & 255), 1.0)

def mat(name):
    """A flat, matte material from the palette or an emissive glow. Cached by name."""
    m = bpy.data.materials.get("k_" + name)
    if m:
        return m
    m = bpy.data.materials.new("k_" + name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    if name in GLOW:
        col, strength = GLOW[name]
        p.inputs["Base Color"].default_value = rgb(col)
        p.inputs["Emission Color"].default_value = rgb(col)
        p.inputs["Emission Strength"].default_value = strength
        p.inputs["Roughness"].default_value = 0.5
    else:
        p.inputs["Base Color"].default_value = rgb(PALETTE[name])
        metal = name in ("iron", "iron_dark", "brass", "gold", "bronze")
        p.inputs["Metallic"].default_value = 0.55 if metal else 0.0
        p.inputs["Roughness"].default_value = 0.45 if metal else 0.82
        if name in ("ice", "ice_deep"):
            p.inputs["Roughness"].default_value = 0.25
            p.inputs["Emission Color"].default_value = rgb(PALETTE[name])
            p.inputs["Emission Strength"].default_value = 0.35
        surface(m, PALETTE[name], texture_of(name))
    return m

def texture_of(name):
    """Which procedural surface a palette colour wears."""
    if name.startswith("roof") or name == "thatch":
        return "shingle"
    if name.startswith("stone") or name in ("slate", "ember_rock"):
        return "masonry"
    if name in ("timber", "timber_dark", "plank", "bark", "leather"):
        return "grain"
    if name in ("iron", "iron_dark", "brass", "gold", "bronze"):
        return "metal"
    if name in ("ice", "ice_deep", "violet", "plum"):
        return "crystal"
    if name in ("moss", "leaf", "leaf_light", "fur", "fur_dark", "skin_goblin", "skin_dark"):
        return "organic"
    return "cloth"

def surface(m, hexv, kind):
    """Procedural detail that survives at sprite scale: masonry blocks with mortar, wood grain,
    overlapping shingles, worn metal, crystal fractures and mottled organics. Every surface also
    gets cavity grime (AO) and worn, lighter convex edges (pointiness), so small parts read as
    handled, weathered objects rather than clean primitives."""
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    p = N["Principled BSDF"]
    coord = N.new("ShaderNodeTexCoord")
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(coord.outputs["Object"], sep.inputs[0])
    # Wrap walls: (x + y, z) runs a pattern around any upright face.
    add = N.new("ShaderNodeMath"); add.operation = "ADD"
    L.new(sep.outputs["X"], add.inputs[0]); L.new(sep.outputs["Y"], add.inputs[1])
    upright = N.new("ShaderNodeCombineXYZ")
    L.new(add.outputs[0], upright.inputs["X"]); L.new(sep.outputs["Z"], upright.inputs["Y"])
    flat = N.new("ShaderNodeCombineXYZ")
    L.new(sep.outputs["X"], flat.inputs["X"]); L.new(sep.outputs["Y"], flat.inputs["Y"])
    # Box mapping: faces that point up or down take the (x, y) projection, so floors and roof
    # tops do not stripe diagonally.
    geo_n = N.new("ShaderNodeNewGeometry")
    nsep = N.new("ShaderNodeSeparateXYZ")
    L.new(geo_n.outputs["Normal"], nsep.inputs[0])
    absz = N.new("ShaderNodeMath"); absz.operation = "ABSOLUTE"
    L.new(nsep.outputs["Z"], absz.inputs[0])
    pick = N.new("ShaderNodeMath"); pick.operation = "GREATER_THAN"
    pick.inputs[1].default_value = 0.85
    L.new(absz.outputs[0], pick.inputs[0])
    choose = N.new("ShaderNodeMix"); choose.data_type = "VECTOR"
    L.new(pick.outputs[0], choose.inputs["Factor"])
    L.new(upright.outputs[0], choose.inputs["A"]); L.new(flat.outputs[0], choose.inputs["B"])

    class _W:  # keeps the call sites below unchanged
        outputs = [choose.outputs["Result"]]
    wall = _W

    def remap(socket, lo, hi):
        r = N.new("ShaderNodeMapRange")
        r.inputs["To Min"].default_value = lo
        r.inputs["To Max"].default_value = hi
        L.new(socket, r.inputs["Value"])
        return r.outputs["Result"]

    def multiply(value_socket):
        mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"; mix.blend_type = "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        L.new(colour[0], mix.inputs["A"])
        L.new(value_socket, mix.inputs["B"])
        colour[0] = mix.outputs["Result"]

    base = N.new("ShaderNodeRGB"); base.outputs[0].default_value = rgb(hexv)
    colour = [base.outputs[0]]
    noise = N.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 6.0
    noise.inputs["Detail"].default_value = 3.0
    L.new(coord.outputs["Object"], noise.inputs["Vector"])
    height = None
    if kind == "masonry":
        brick = N.new("ShaderNodeTexBrick")
        brick.inputs["Scale"].default_value = 1.0
        brick.inputs["Mortar Size"].default_value = 0.012
        brick.inputs["Brick Width"].default_value = 0.3
        brick.inputs["Row Height"].default_value = 0.15
        brick.inputs["Color1"].default_value = (1, 1, 1, 1)
        brick.inputs["Color2"].default_value = (0.8, 0.8, 0.8, 1)
        brick.inputs["Mortar"].default_value = (0.55, 0.55, 0.55, 1)
        brick.offset = 0.5
        L.new(wall.outputs[0], brick.inputs["Vector"])
        multiply(brick.outputs["Color"])
        height = brick.outputs["Fac"]
        multiply(remap(noise.outputs["Fac"], 0.86, 1.1))
    elif kind == "shingle":
        brick = N.new("ShaderNodeTexBrick")
        brick.inputs["Scale"].default_value = 1.0
        brick.inputs["Mortar Size"].default_value = 0.01
        brick.inputs["Brick Width"].default_value = 0.16
        brick.inputs["Row Height"].default_value = 0.09
        brick.inputs["Color1"].default_value = (1.05, 1.05, 1.05, 1)
        brick.inputs["Color2"].default_value = (0.84, 0.84, 0.84, 1)
        brick.inputs["Mortar"].default_value = (0.45, 0.45, 0.45, 1)
        brick.offset = 0.5
        L.new(wall.outputs[0], brick.inputs["Vector"])
        multiply(brick.outputs["Color"])
        height = brick.outputs["Fac"]
        multiply(remap(noise.outputs["Fac"], 0.88, 1.08))
    elif kind == "grain":
        wave = N.new("ShaderNodeTexWave")
        wave.wave_type = "BANDS"; wave.bands_direction = "Z"
        wave.inputs["Scale"].default_value = 3.5
        wave.inputs["Distortion"].default_value = 6.0
        wave.inputs["Detail"].default_value = 2.0
        L.new(coord.outputs["Object"], wave.inputs["Vector"])
        multiply(remap(wave.outputs["Fac"], 0.8, 1.08))
        height = wave.outputs["Fac"]
        multiply(remap(noise.outputs["Fac"], 0.9, 1.06))
    elif kind == "metal":
        noise.inputs["Scale"].default_value = 14.0
        multiply(remap(noise.outputs["Fac"], 0.78, 1.12))
        L.new(remap(noise.outputs["Fac"], 0.3, 0.6), p.inputs["Roughness"])
    elif kind == "crystal":
        vor = N.new("ShaderNodeTexVoronoi")
        vor.feature = "DISTANCE_TO_EDGE"
        vor.inputs["Scale"].default_value = 5.0
        L.new(coord.outputs["Object"], vor.inputs["Vector"])
        multiply(remap(vor.outputs["Distance"], 0.75, 1.15))
        height = vor.outputs["Distance"]
    elif kind == "organic":
        noise.inputs["Scale"].default_value = 9.0
        multiply(remap(noise.outputs["Fac"], 0.8, 1.15))
        height = noise.outputs["Fac"]
    else:  # cloth: a faint weave and fading
        noise.inputs["Scale"].default_value = 18.0
        multiply(remap(noise.outputs["Fac"], 0.88, 1.06))
    # Cavity grime and worn edges.
    ao = N.new("ShaderNodeAmbientOcclusion")
    ao.inputs["Distance"].default_value = 0.12
    ao.samples = 8
    multiply(remap(ao.outputs["AO"], 0.62, 1.0))
    geo = N.new("ShaderNodeNewGeometry")
    edge = N.new("ShaderNodeMapRange")
    edge.inputs["From Min"].default_value = 0.5
    edge.inputs["From Max"].default_value = 0.56
    edge.inputs["To Min"].default_value = 0.92
    edge.inputs["To Max"].default_value = 1.18
    edge.clamp = True
    L.new(geo.outputs["Pointiness"], edge.inputs["Value"])
    multiply(edge.outputs["Result"])
    L.new(colour[0], p.inputs["Base Color"])
    if height is not None:
        bump = N.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.35
        bump.inputs["Distance"].default_value = 0.02
        L.new(height, bump.inputs["Height"])
        L.new(bump.outputs["Normal"], p.inputs["Normal"])

# MARK: Primitives. Every part gets a one-segment chamfer so edges catch the key light.

def _finish(obj, material, bevel=0.035, smooth=False):
    obj.data.materials.append(mat(material) if isinstance(material, str) else material)
    for poly in obj.data.polygons:
        poly.use_smooth = smooth
    if bevel > 0:
        b = obj.modifiers.new("chamfer", "BEVEL")
        b.width = bevel
        b.segments = 1
        b.limit_method = "ANGLE"
        b.angle_limit = math.radians(35)
        b.harden_normals = False
    return obj

def _obj(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob

def box(sx, sy, sz, at=(0, 0, 0), material="stone", rot=(0, 0, 0), bevel=0.035, taper=1.0):
    """Box sized sx × sy × sz resting on `at` (z is the bottom). `taper` scales the top face."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        v.co.z += 0.5
        t = taper if v.co.z > 0.5 else 1.0
        v.co.x *= sx * t
        v.co.y *= sy * t
        v.co.z *= sz
    ob = _obj("box", bm)
    ob.location = at
    ob.rotation_euler = rot
    return _finish(ob, material, min(bevel, 0.3 * min(sx, sy, sz)))

def cyl(r, h, at=(0, 0, 0), material="stone", n=8, top=None, rot=(0, 0, 0), bevel=0.03, spin=0.0):
    """Prism or frustum with n sides resting on `at`. `top` is the top radius."""
    top = r if top is None else top
    bm = bmesh.new()
    ring = []
    for z, rad in ((0, r), (h, top)):
        ring.append([bm.verts.new((math.cos(2 * math.pi * k / n + spin) * rad,
                                   math.sin(2 * math.pi * k / n + spin) * rad, z)) for k in range(n)])
    if top > 1e-4:
        bm.faces.new(ring[1])
    bm.faces.new(list(reversed(ring[0])))
    for k in range(n):
        a, b = ring[0][k], ring[0][(k + 1) % n]
        c, d = ring[1][(k + 1) % n], ring[1][k]
        if top > 1e-4:
            bm.faces.new((a, b, c, d))
    if top <= 1e-4:
        apex = bm.verts.new((0, 0, h))
        for k in range(n):
            bm.faces.new((ring[0][k], ring[0][(k + 1) % n], apex))
        for v in ring[1]:
            bm.verts.remove(v)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _obj("cyl", bm)
    ob.location = at
    ob.rotation_euler = rot
    return _finish(ob, material, bevel)

def cone(r, h, at=(0, 0, 0), material="roof_green", n=4, rot=(0, 0, 0), spin=None, bevel=0.02):
    """Pyramid roof or spike. n=4 with the default spin gives a square roof aligned to a box."""
    return cyl(r, h, at, material, n, top=0, rot=rot, bevel=bevel,
               spin=(math.pi / n if spin is None else spin))

def sphere(r, at=(0, 0, 0), material="ice", sub=1, scale=(1, 1, 1), bevel=0.0):
    """Faceted ico sphere: gems, orbs, boulders, foliage clumps."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    ob = _obj("orb", bm)
    ob.location = at
    ob.scale = scale
    return _finish(ob, material, bevel)

def gem(r, h, at=(0, 0, 0), material="ice", n=6, rot=(0, 0, 0)):
    """Double-ended crystal: a short prism capped by two points."""
    bm = bmesh.new()
    mid = [bm.verts.new((math.cos(2 * math.pi * k / n) * r, math.sin(2 * math.pi * k / n) * r, h * 0.35))
           for k in range(n)]
    lo = bm.verts.new((0, 0, 0))
    hi = bm.verts.new((0, 0, h))
    for k in range(n):
        bm.faces.new((mid[k], mid[(k + 1) % n], hi))
        bm.faces.new((mid[(k + 1) % n], mid[k], lo))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _obj("gem", bm)
    ob.location = at
    ob.rotation_euler = rot
    return _finish(ob, material, 0)

def beam(a, b, w=0.12, d=None, material="timber", bevel=0.02):
    """Square timber from point a to point b."""
    a, b = Vector(a), Vector(b)
    d = w if d is None else d
    length = (b - a).length
    ob = box(w, d, length, (0, 0, 0), material, bevel=bevel)
    direction = (b - a).normalized()
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(direction)
    ob.location = a
    return ob

def poly(points, depth, at=(0, 0, 0), material="cloth_red", rot=(0, 0, 0), bevel=0.0):
    """Extrude a 2D outline (x, z pairs in the XZ plane) by `depth` along Y: banners, blades, fins."""
    bm = bmesh.new()
    front = [bm.verts.new((x, -depth / 2, z)) for x, z in points]
    back = [bm.verts.new((x, depth / 2, z)) for x, z in points]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(points)
    for k in range(n):
        bm.faces.new((front[k], back[k], back[(k + 1) % n], front[(k + 1) % n]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = _obj("poly", bm)
    ob.location = at
    ob.rotation_euler = rot
    return _finish(ob, material, bevel)

def ring_of(n, radius, make, z=0.0, phase=0.0):
    """Call make(x, y, angle) at n points on a circle: crenels, spikes, posts."""
    out = []
    for k in range(n):
        a = phase + 2 * math.pi * k / n
        out.append(make(math.cos(a) * radius, math.sin(a) * radius, a))
    return out

def crenels(radius, z, n=8, size=0.22, h=0.22, material="stone", phase=None):
    """Merlons around a round or polygonal top."""
    phase = math.pi / n if phase is None else phase
    return ring_of(n, radius, lambda x, y, a: box(size, size * 0.8, h, (x, y, z), material, rot=(0, 0, a)),
                   phase=phase)

def group(objects, at=(0, 0, 0), rot=(0, 0, 0), scale=1.0):
    """Parent parts to an empty so a piece can be placed, turned and posed as one."""
    e = bpy.data.objects.new("group", None)
    bpy.context.collection.objects.link(e)
    for o in objects:
        if isinstance(o, (list, tuple)):
            group_children = o
            for c in group_children:
                c.parent = e
        else:
            o.parent = e
    e.location = at
    e.rotation_euler = rot
    e.scale = (scale, scale, scale)
    return e

def mirror_x(make):
    """Build a part and its mirror across the X axis. `make(side)` receives +1 then -1."""
    return [make(1), make(-1)]

# MARK: Stage

ELEVATION = 32.0  # camera degrees above the horizon, shared by towers, foes and heroes
LIGHT = Vector((-0.72, -0.32, 0.62)).normalized()  # toward the key light: left, slightly front, high

def clear(shadow=1.3):
    for ob in list(bpy.data.objects):
        if ob.type not in ("CAMERA", "LIGHT"):
            bpy.data.objects.remove(ob, do_unlink=True)
    if shadow:
        ground_shadow(shadow)
    for me in list(bpy.data.meshes):
        if me.users == 0:
            bpy.data.meshes.remove(me)

def stage(width_px, height_px, units_wide, ground_px, scale=2, samples=96):
    """Orthographic camera at the gameplay angle. The world origin lands `ground_px` above the
    bottom edge, centred. `units_wide` world units span the image width."""
    scene = bpy.context.scene
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    scene.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "OPTIX"
        prefs.get_devices()
        for d in prefs.devices:
            d.use = d.type == "OPTIX"
        scene.cycles.device = "GPU"
    except Exception:
        scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 6
    scene.cycles.diffuse_bounces = 3
    scene.cycles.glossy_bounces = 2
    scene.cycles.transmission_bounces = 2
    scene.cycles.filter_width = 1.2
    scene.render.film_transparent = True
    scene.render.resolution_x = width_px * scale
    scene.render.resolution_y = height_px * scale
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "8"
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    scene.view_settings.exposure = 0.0
    scene.view_settings.gamma = 1.0

    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.sensor_fit = "HORIZONTAL"
    cam_data.ortho_scale = units_wide
    # Shift is a fraction of the image width. Lift the frame so the origin sits ground_px up.
    cam_data.shift_y = (height_px / 2 - ground_px) / width_px
    cam = bpy.data.objects.new("cam", cam_data)
    bpy.context.collection.objects.link(cam)
    e = math.radians(ELEVATION)
    cam.location = (0, -30 * math.cos(e), 30 * math.sin(e))
    cam.rotation_euler = (math.pi / 2 - e, 0, 0)
    cam_data.clip_end = 100
    scene.camera = cam

    sun_data = bpy.data.lights.new("key", "SUN")
    sun_data.energy = 4.6
    sun_data.angle = math.radians(7)
    sun_data.color = (1.0, 0.93, 0.82)
    sun = bpy.data.objects.new("key", sun_data)
    sun.rotation_mode = "QUATERNION"
    sun.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(LIGHT)
    bpy.context.collection.objects.link(sun)

    # Rim from behind-right separates dark silhouettes from dark ground.
    rim_data = bpy.data.lights.new("rim", "SUN")
    rim_data.energy = 1.1
    rim_data.angle = math.radians(12)
    rim_data.color = (0.75, 0.85, 1.0)
    rim = bpy.data.objects.new("rim", rim_data)
    rim.rotation_mode = "QUATERNION"
    rim.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(Vector((0.6, 0.7, 0.45)).normalized())
    bpy.context.collection.objects.link(rim)

    world = scene.world or bpy.data.worlds.new("world")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.42, 0.47, 0.58, 1)  # cool sky fill; shadows stay blue-grey
    bg.inputs["Strength"].default_value = 0.55
    return scene

def ground_shadow(radius=1.3, at=(0, 0, 0)):
    """A shadow catcher disc that receives sky occlusion only, never the key light's long shadow,
    so the sprite carries soft contact darkness that stays inside its cell."""
    bm = bmesh.new()
    bmesh.ops.create_circle(bm, cap_ends=True, radius=radius, segments=32)
    ob = _obj("catcher", bm)
    ob.location = at
    ob.is_shadow_catcher = True
    coll = bpy.data.collections.get("no_key") or bpy.data.collections.new("no_key")
    coll.objects.link(ob)
    for light in ("key", "rim"):
        lo = bpy.data.objects.get(light)
        if lo:
            lo.light_linking.receiver_collection = coll
    for entry in coll.collection_objects:
        entry.light_linking.link_state = "EXCLUDE"
    return ob

def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


# MARK: Small details. Use them generously but keep them low in contrast so silhouettes stay clean.

def rivets(points, r=0.03, material="iron_dark"):
    """Round bolt heads at each (x, y, z)."""
    return [sphere(r, p, material, sub=1) for p in points]

def lantern(at, glow="fire_core", scale=1.0):
    """A small iron lantern with a warm light inside, on a short bracket."""
    x, y, z = at
    s = scale
    parts = [box(0.14 * s, 0.14 * s, 0.03 * s, (x, y, z), "iron_dark", bevel=0.005),
             box(0.1 * s, 0.1 * s, 0.14 * s, (x, y, z + 0.03 * s), glow, bevel=0.0),
             cone(0.1 * s, 0.08 * s, (x, y, z + 0.17 * s), "iron_dark", n=4)]
    for sx in (-1, 1):
        for sy in (-1, 1):
            parts.append(box(0.02 * s, 0.02 * s, 0.15 * s, (x + sx * 0.055 * s, y + sy * 0.055 * s, z + 0.02 * s),
                             "iron_dark", bevel=0.0))
    # Ring and bracket back to the wall behind (+Y), so it never floats.
    parts.append(box(0.02 * s, 0.02 * s, 0.07 * s, (x, y, z + 0.25 * s), "iron_dark", bevel=0.0))
    parts.append(box(0.02 * s, 0.16 * s, 0.02 * s, (x, y + 0.08 * s, z + 0.31 * s), "iron_dark", bevel=0.0))
    return parts

def barrel(at, r=0.13, h=0.3, material="timber"):
    x, y, z = at
    return [cyl(r, h, at, material, n=10, bevel=0.01),
            cyl(r * 1.04, 0.025, (x, y, z + h * 0.18), "iron_dark", n=10, bevel=0.0),
            cyl(r * 1.04, 0.025, (x, y, z + h * 0.78), "iron_dark", n=10, bevel=0.0)]

def crate(at, size=0.22, rot=0.0):
    x, y, z = at
    parts = [box(size, size, size, at, "plank", rot=(0, 0, rot), bevel=0.012)]
    parts.append(box(size * 1.02, size * 1.02, size * 0.12, (x, y, z + size * 0.44), "timber_dark", rot=(0, 0, rot), bevel=0.0))
    return parts

def ivy(points, material="leaf", size=0.06):
    """Clusters of leaves following a list of points up a wall."""
    import random
    rnd = random.Random(hash(tuple(round(c, 2) for p in points for c in p)) & 0xFFFF)
    out = []
    for p in points:
        for _ in range(3):
            q = (p[0] + rnd.uniform(-0.05, 0.05), p[1] + rnd.uniform(-0.02, 0.02), p[2] + rnd.uniform(-0.05, 0.05))
            out.append(sphere(size * rnd.uniform(0.7, 1.2), q, rnd.choice([material, "leaf_light", "moss"]),
                              sub=1, scale=(1, 0.55, 0.8)))
    return out

def moss(at, r=0.12, material="moss"):
    """A flattened mossy clump for ledges and footings."""
    return sphere(r, at, material, sub=1, scale=(1.0, 1.0, 0.35))

def rubble(center, radius, count=7, seed=1, material="stone_dark"):
    """Loose stones around a footing."""
    import random
    rnd = random.Random(seed)
    out = []
    for _ in range(count):
        a = rnd.uniform(0, 2 * math.pi)
        d = radius * rnd.uniform(0.9, 1.15)
        rr = rnd.uniform(0.04, 0.09)
        out.append(sphere(rr, (center[0] + math.cos(a) * d, center[1] + math.sin(a) * d, center[2] + rr * 0.3),
                          rnd.choice([material, "stone"]), sub=1, scale=(1, 0.9, 0.7)))
    return out

def banner(at, w=0.32, h=0.5, cloth="cloth_red", trim="gold", emblem=None):
    """A hanging banner with a swallowtail, a gold rod and trim, facing the camera."""
    x, y, z = at
    parts = [poly([(-w / 2, 0), (w / 2, 0), (w / 2, -h), (0, -h * 0.8), (-w / 2, -h)], 0.025, at, cloth),
             cyl(0.022, w * 1.25, (x - w * 0.62, y, z + 0.01), trim, n=6, rot=(0, math.pi / 2, 0), bevel=0.0),
             poly([(-w / 2, 0), (w / 2, 0), (w / 2, -0.04), (-w / 2, -0.04)], 0.03, (x, y - 0.002, z - 0.02), trim)]
    if emblem:
        parts.append(gem(w * 0.16, w * 0.32, (x, y - 0.02, z - h * 0.55), emblem, n=4, rot=(math.pi / 2, 0, 0)))
    return parts

def shingle_rows(radius, z, height, material, n=4, rows=3):
    """Visible overlapping tile courses on a pyramid roof: thin stepped skirts."""
    out = []
    for k in range(rows):
        t = k / rows
        r = radius * (1 - t * 0.85)
        out.append(cyl(r * 1.02, 0.035, (0, 0, z + height * t), material, n=n, top=r * 0.98,
                       spin=math.pi / n, bevel=0.006))
    return out
