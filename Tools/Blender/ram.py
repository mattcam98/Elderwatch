# blender -b -P Tools/Blender/ram.py -- <out dir>
# Renders the Siege Ram foe, intact and cracked, to match the painted foe sprites:
# faceted low poly, dark ink outline, warm upper-left key light, grass disc with a stone rim.
import bpy, bmesh, math, random, sys
from mathutils import Vector

out = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
INK = (0.07, 0.05, 0.08, 1)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 96
    s.cycles.use_denoising = True
    s.render.film_transparent = True
    s.render.resolution_x, s.render.resolution_y = 620, 560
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
    # Colours are picked in sRGB to match the painted sprites; shaders take linear values.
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
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r if r2 is None else r2,
                                    depth=depth, location=at, rotation=rot)
    ob = bpy.context.object
    ob.name = name
    return finish(ob, material, **kw)


def ico(name, r, at, material, scale=(1, 1, 1), **kw):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r, location=at)
    ob = bpy.context.object
    ob.name = name
    ob.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return finish(ob, material, **kw)


def base_disc():
    grass = mat("grass", (0.24, 0.42, 0.12))
    stone = mat("stone", (0.36, 0.34, 0.33), rough=0.9)
    cyl("rim", 2.05, 0.22, (0, 0, -0.13), stone, verts=20, r2=1.95, outline=0.03)
    cyl("lawn", 1.92, 0.1, (0, 0, 0.0), grass, verts=20, outline=0, jitter=0.02, seed=3)
    rnd = random.Random(7)
    for k in range(26):
        a = rnd.uniform(0, math.tau)
        d = rnd.uniform(0.3, 1.8)
        cyl(f"tuft{k}", 0.07, 0.22, (math.cos(a) * d, math.sin(a) * d, 0.1),
            mat("blade", (0.33, 0.55, 0.16)), verts=3, r2=0, outline=0)
    for k, (x, y) in enumerate([(-1.4, -0.9), (1.2, 1.1)]):
        ico(f"pebble{k}", 0.16, (x, y, 0.07), stone, scale=(1.3, 1, 0.6), outline=0.02)


def ram(cracked):
    wood = mat("wood", (0.42, 0.24, 0.12), rough=0.85)
    plank = mat("plank", (0.55, 0.33, 0.16), rough=0.85)
    iron = mat("iron", (0.30, 0.30, 0.34), rough=0.45, metal=0.8)
    roof = mat("hide", (0.50, 0.17, 0.12), rough=0.9)
    ember = mat("ember", (1.0, 0.62, 0.2), glow=12)
    tilt = 0.12 if cracked else 0
    # Chassis and four solid wheels.
    box("bed", (2.6, 1.3, 0.28), (0, 0, 0.72), wood, bevel=0.04)
    for x in (-0.85, 0.85):
        for y in (-0.72, 0.72):
            w = cyl("wheel", 0.42, 0.18, (x, y, 0.48), plank, verts=10, rot=(math.pi / 2, 0, 0))
            cyl("hub", 0.13, 0.24, (x, y, 0.48), iron, verts=6, rot=(math.pi / 2, 0, 0))
    # A-frame shed with a hide roof.
    for x in (-1.0, 0.9):
        for y in (-0.55, 0.55):
            box("post", (0.14, 0.14, 1.1), (x, y, 1.35), wood)
    for side in (-1, 1):
        # A cracked shell slumps on its near side.
        drop = tilt * 2 if side < 0 else 0
        box("roof", (2.4, 0.95, 0.1), (-0.05, side * 0.36, 2.05 - drop),
            roof, rot=(-side * 0.72 + (0.25 if drop else 0), 0, 0), bevel=0.02, jitter=0.02, seed=side + 5)
        for k in range(3):
            box("lath", (0.08, 0.9, 0.04), (-0.9 + k * 0.85, side * 0.38, 2.1 - drop),
                wood, rot=(-side * 0.72 + (0.25 if drop else 0), 0, 0), outline=0.015)
    box("ridge", (2.5, 0.14, 0.14), (-0.05, 0, 2.38 - tilt), wood)
    # The ram: a hanging log capped with an iron head.
    box("chainA", (0.05, 0.05, 0.6), (-0.4, 0, 1.85), iron, outline=0.015)
    box("chainB", (0.05, 0.05, 0.6), (0.6, 0, 1.85), iron, outline=0.015)
    cyl("log", 0.26, 2.6, (0.35, 0, 1.45), plank, verts=8, rot=(0, math.pi / 2, 0))
    cyl("bandA", 0.29, 0.12, (-0.3, 0, 1.45), iron, verts=8, rot=(0, math.pi / 2, 0), outline=0.02)
    cyl("bandB", 0.29, 0.12, (0.8, 0, 1.45), iron, verts=8, rot=(0, math.pi / 2, 0), outline=0.02)
    cyl("head", 0.38, 0.55, (1.85, 0, 1.45), iron, verts=8, rot=(0, math.pi / 2, 0), r2=0.3)
    for side in (-1, 1):
        # Curled horns make the silhouette read as a ram at sprite size.
        bpy.ops.mesh.primitive_torus_add(major_segments=9, minor_segments=4, major_radius=0.17,
                                         minor_radius=0.1, location=(1.62, side * 0.4, 1.75),
                                         rotation=(math.pi / 2, 0, 0))
        finish(bpy.context.object, mat("horn", (0.74, 0.64, 0.46), rough=0.6), outline=0.02)
    for side in (-1, 1):
        ico("eye", 0.06, (2.1, side * 0.18, 1.55), ember, outline=0.01)
    if cracked:
        # Split planks and glowing seams warn that the shell is about to break.
        rnd = random.Random(11)
        # A zigzag fracture across the near side of the bed.
        x, z = -1.2, 0.8
        while x < 1.2:
            nx, nz = x + rnd.uniform(0.25, 0.45), 0.66 + rnd.uniform(0, 0.16)
            mid = ((x + nx) / 2, -0.67, (z + nz) / 2)
            length = math.hypot(nx - x, nz - z)
            box("crack", (length, 0.04, 0.06), mid, ember, rot=(0, -math.atan2(nz - z, nx - x), 0), outline=0)
            x, z = nx, nz
        # And a second one across the slumped near roof.
        for k in range(5):
            box("rift", (0.42, 0.05, 0.05), (-1.0 + k * 0.45, -0.52, 1.92 + (0.08 if k % 2 else -0.06)),
                ember, rot=(0.72, 0.35 if k % 2 else -0.35, 0), outline=0)
        for k in range(5):
            box(f"seam{k}", (0.03, rnd.uniform(0.2, 0.5), 0.03),
                (rnd.uniform(-0.9, 0.8), rnd.uniform(-0.3, 0.3), 2.2 + rnd.uniform(-0.1, 0.1)),
                ember, rot=(rnd.uniform(-0.4, 0.4), 0, rnd.uniform(-0.5, 0.5)), outline=0)
        for k in range(5):
            box(f"splinter{k}", (0.35, 0.08, 0.06),
                (rnd.uniform(-1.6, 1.6), rnd.uniform(-1.2, 1.2), 0.12), plank,
                rot=(0, 0, rnd.uniform(0, math.pi)), outline=0.02)


def sun(name, energy, colour, origin):
    """A sun shining from origin towards the model."""
    data = bpy.data.lights.new(name, "SUN")
    data.energy = energy
    data.color = colour
    data.angle = math.radians(10)
    ob = bpy.data.objects.new(name, data)
    ob.rotation_euler = (-Vector(origin)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(ob)


def lights_and_camera():
    s = bpy.context.scene
    # One warm key from the camera's upper left, a cool fill and a rim from behind.
    sun("key", 4.5, (1.0, 0.93, 0.82), (-4, -9, 10))
    sun("fill", 1.2, (0.7, 0.8, 1.0), (9, -4, 3))
    sun("rim", 2.0, (1.0, 0.95, 0.9), (2, 9, 6))
    cam = bpy.data.cameras.new("cam")
    cam.type = "ORTHO"
    cam.ortho_scale = 5.3
    c = bpy.data.objects.new("cam", cam)
    # Three-quarter view from the front right, slightly above, like the painted foes.
    c.location = (5.5, -9.0, 6.2)
    s.collection.objects.link(c)
    s.camera = c
    target = Vector((0.15, 0, 0.95))
    c.rotation_euler = (target - c.location).to_track_quat("-Z", "Y").to_euler()


for cracked, name in ((False, "ram"), (True, "ram-cracked")):
    reset()
    base_disc()
    ram(cracked)
    lights_and_camera()
    bpy.context.scene.render.filepath = f"{out}/{name}.png"
    bpy.ops.render.render(write_still=True)
