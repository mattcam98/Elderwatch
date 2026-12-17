"""Shared low-poly kit for Elderwatch sprites: materials, inked primitives, base disc, lights.

Matches the painted foes and the map painter: flat facets, a dark plum ink outline from an
inverted hull, one warm key light from the upper left, a cool fill and a soft rim.
Colours are given in sRGB, as picked from the existing art.
"""
import bpy, bmesh, math, random
from mathutils import Vector

INK = (0.07, 0.05, 0.08, 1)


def reset(width, height, samples=96):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = samples
    s.cycles.use_denoising = True
    s.render.film_transparent = True
    s.render.resolution_x, s.render.resolution_y = width, height
    s.view_settings.view_transform = "Standard"
    s.view_settings.look = "Medium High Contrast"
    world = bpy.data.worlds.new("w")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.6, 0.75, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.55
    s.world = world


def mat(name, rgb, rough=0.8, metal=0.0, glow=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    rgb = tuple(c ** 2.2 for c in rgb)
    p.inputs["Base Color"].default_value = (*rgb, 1)
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if glow:
        p.inputs["Emission Color"].default_value = (*rgb, 1)
        p.inputs["Emission Strength"].default_value = glow
    return m


def ink():
    m = bpy.data.materials.get("ink")
    if m:
        return m
    m = bpy.data.materials.new("ink")
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    # Inverted hull: the hull's near faces are backfacing and turn transparent, so only the
    # rim beyond the silhouette shows as ink.
    e = nt.nodes.new("ShaderNodeEmission")
    e.inputs[0].default_value = INK
    t = nt.nodes.new("ShaderNodeBsdfTransparent")
    g = nt.nodes.new("ShaderNodeNewGeometry")
    mix = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(g.outputs["Backfacing"], mix.inputs[0])
    nt.links.new(e.outputs[0], mix.inputs[1])
    nt.links.new(t.outputs[0], mix.inputs[2])
    # Only the camera sees the hull, or it would shadow the mesh inside it.
    path = nt.nodes.new("ShaderNodeLightPath")
    seen = nt.nodes.new("ShaderNodeMixShader")
    nt.links.new(path.outputs["Is Camera Ray"], seen.inputs[0])
    nt.links.new(t.outputs[0], seen.inputs[1])
    nt.links.new(mix.outputs[0], seen.inputs[2])
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(seen.outputs[0], o.inputs[0])
    return m


def finish(ob, material, outline=0.035, jitter=0.0, seed=0):
    """Flat facets, a little hand-cut jitter and an inverted-hull outline."""
    ob.data.materials.append(material)
    ob.data.materials.append(ink())
    if jitter:
        rnd = random.Random(seed)
        for v in ob.data.vertices:
            v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * jitter
    for poly in ob.data.polygons:
        poly.use_smooth = False
    if outline:
        sol = ob.modifiers.new("outline", "SOLIDIFY")
        sol.thickness = outline
        sol.offset = 1
        sol.use_flip_normals = True
        sol.material_offset = 1
    return ob


def box(name, size, at, material, rot=(0, 0, 0), bevel=0.0, **kw):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=rot)
    ob = bpy.context.object
    ob.name = name
    ob.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel:
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=1, affect="EDGES")
        bm.to_mesh(ob.data)
        bm.free()
    return finish(ob, material, **kw)


def cyl(name, r, depth, at, material, verts=8, rot=(0, 0, 0), r2=None, **kw):
    """A prism or frustum; r2=0 makes a cone."""
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r if r2 is None else r2,
                                    depth=depth, location=at, rotation=rot)
    ob = bpy.context.object
    ob.name = name
    return finish(ob, material, **kw)


def ico(name, r, at, material, scale=(1, 1, 1), subdivisions=1, **kw):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=r, location=at)
    ob = bpy.context.object
    ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(ob, material, **kw)


def ring(name, major, minor, at, material, rot=(0, 0, 0), segments=10, **kw):
    bpy.ops.mesh.primitive_torus_add(major_segments=segments, minor_segments=4, major_radius=major,
                                     minor_radius=minor, location=at, rotation=rot)
    ob = bpy.context.object
    ob.name = name
    return finish(ob, material, **kw)


def beam(name, a, b, width, material, **kw):
    """A square timber from point a to point b."""
    a, b = Vector(a), Vector(b)
    d = b - a
    bpy.ops.mesh.primitive_cube_add(size=1, location=(a + b) / 2)
    ob = bpy.context.object
    ob.name = name
    ob.scale = (width, width, d.length)
    ob.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    bpy.ops.object.transform_apply(scale=True)
    return finish(ob, material, **kw)


def disc(radius=1.92, seed=7, tufts=26):
    """The grass plinth with a stone rim that every sprite stands on."""
    grass = mat("grass", (0.24, 0.42, 0.12))
    stone = mat("rimstone", (0.36, 0.34, 0.33), rough=0.9)
    cyl("rim", radius + 0.13, 0.22, (0, 0, -0.13), stone, verts=20, r2=radius + 0.03, outline=0.03)
    cyl("lawn", radius, 0.1, (0, 0, 0.0), grass, verts=20, outline=0, jitter=0.02, seed=3)
    rnd = random.Random(seed)
    blade = mat("blade", (0.33, 0.55, 0.16))
    for k in range(tufts):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.3, radius - 0.1)
        cyl(f"tuft{k}", 0.06, 0.2, (math.cos(a) * d, math.sin(a) * d, 0.1), blade, verts=3, r2=0, outline=0)


def sun(name, energy, colour, origin):
    """A sun shining from origin towards the model."""
    data = bpy.data.lights.new(name, "SUN")
    data.energy = energy
    data.color = colour
    data.angle = math.radians(10)
    ob = bpy.data.objects.new(name, data)
    ob.rotation_euler = (-Vector(origin)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(ob)


def lights():
    # One warm key from the camera's upper left, a cool fill and a rim from behind.
    sun("key", 4.5, (1.0, 0.93, 0.82), (-4, -9, 10))
    sun("fill", 1.2, (0.7, 0.8, 1.0), (9, -4, 3))
    sun("rim", 2.0, (1.0, 0.95, 0.9), (2, 9, 6))


def camera(location, target, ortho, shift=(0, 0)):
    s = bpy.context.scene
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = ortho
    cam.shift_x, cam.shift_y = shift
    c = bpy.data.objects.new("cam", cam)
    c.location = location
    s.collection.objects.link(c)
    s.camera = c
    c.rotation_euler = (Vector(target) - c.location).to_track_quat("-Z", "Y").to_euler()


def render(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
