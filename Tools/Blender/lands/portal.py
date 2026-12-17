# The gate every road starts from: a standing stone archway whose opening holds a violet vortex.
# Frames 0-2 face the camera (roads entering from the top); frames 3-5 are turned towards +X
# (roads entering from the left; Field mirrors them for the right). One per land so the stone
# matches the battlefield. Tools/art.py portals saves Game/Art/portal-<land>[-side].png.
import math
import random

import bpy

import kit

FRAME = (224, 232, 2.8, 64)  # the threshold's centre is the ground point; room below for the side view
LANDS = ["vale", "abbey", "vault"]
FRAMES = 6
SHADOW = 1.3
OPEN = 0.62  # half the opening's width: about one road across in the game
SPRING = 1.3  # where the arch springs from the pillars
YAW = math.radians(60)  # the side view: the gate's face turned to the right and a little to the camera

# Main stone, alternate stone and the land's accent.
STONES = {
    "vale": ("stone", "stone_dark", "moss"),
    "abbey": ("stone", "ember_rock", "bronze"),
    "vault": ("stone_cool", "slate", "violet"),
}


def glow(name, hexv, strength):
    m = bpy.data.materials.get("p_" + name)
    if m:
        return m
    m = bpy.data.materials.new("p_" + name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = kit.rgb(hexv)
    p.inputs["Emission Color"].default_value = kit.rgb(hexv)
    p.inputs["Emission Strength"].default_value = strength
    p.inputs["Roughness"].default_value = 0.4
    return m


def vortex():
    """A bright white-violet heart falling off to deep violet, with a lit rim and a turbulent edge."""
    m = bpy.data.materials.get("p_vortex")
    if m:
        return m
    m = bpy.data.materials.new("p_vortex")
    m.use_nodes = True
    N, L = m.node_tree.nodes, m.node_tree.links
    p = N["Principled BSDF"]
    p.inputs["Base Color"].default_value = (0, 0, 0, 1)
    p.inputs["Specular IOR Level"].default_value = 0.0
    p.inputs["Emission Strength"].default_value = 1.0
    coord = N.new("ShaderNodeTexCoord")
    centre, half = (0.06 + SPRING + OPEN) / 2, (SPRING + OPEN - 0.06) / 2
    # Elliptical radius: 0 at the centre of the opening, 1 at its sides and crown.
    fit = N.new("ShaderNodeMapping")
    fit.inputs["Scale"].default_value = (1 / OPEN, 1, 1 / half)
    fit.inputs["Location"].default_value = (0, 0, -centre / half)
    L.new(coord.outputs["Object"], fit.inputs["Vector"])
    length = N.new("ShaderNodeVectorMath")
    length.operation = "LENGTH"
    L.new(fit.outputs["Vector"], length.inputs[0])
    noise = N.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 3.0
    noise.inputs["Detail"].default_value = 4.0
    L.new(coord.outputs["Object"], noise.inputs["Vector"])
    wobble = N.new("ShaderNodeMapRange")
    wobble.inputs["To Min"].default_value = -0.14
    wobble.inputs["To Max"].default_value = 0.14
    L.new(noise.outputs["Fac"], wobble.inputs["Value"])
    r = N.new("ShaderNodeMath")
    r.operation = "ADD"
    L.new(length.outputs["Value"], r.inputs[0])
    L.new(wobble.outputs["Result"], r.inputs[1])
    ramp = N.new("ShaderNodeValToRGB")
    stops = ramp.color_ramp.elements
    stops[0].position, stops[0].color = 0.0, kit.rgb(0xE6C8FF)
    stops[1].position, stops[1].color = 1.0, kit.rgb(0x9A5CF0)
    for at, hexv in ((0.3, 0x8A3EE0), (0.62, 0x35106A), (0.86, 0x1A0730)):
        stops.new(at).color = kit.rgb(hexv)
    L.new(r.outputs["Value"], ramp.inputs["Fac"])
    L.new(ramp.outputs["Color"], p.inputs["Emission Color"])
    return m


def rune(x, y, z, h):
    """A branching glyph on a face that looks towards -Y: one stave and two pairs of twigs."""
    m = glow("rune", 0xB884FF, 1.8)
    kit.box(0.026, 0.012, h, (x, y, z), m, bevel=0)
    for k, zz in enumerate((z + h * 0.7, z + h * 0.3)):
        for side in (-1, 1):
            twig = kit.box(0.02, 0.012, 0.085 - 0.02 * k, (0, 0, 0), m, bevel=0)
            kit.group([twig], at=(x + side * 0.006, y, zz), rot=(0, side * 0.75, 0))


def pillar(side, main, alt, accent, land, rnd):
    x = side * (OPEN + 0.2)
    kit.box(0.58, 0.58, 0.14, (x, 0, 0), alt, bevel=0.03)
    kit.box(0.5, 0.5, 0.16, (x, 0, 0.14), main, bevel=0.03)
    z = 0.3
    for k, h in enumerate((0.32, 0.3, 0.26)):
        w = 0.42 if k % 2 == 0 else 0.39
        kit.box(w, 0.42, h - 0.01, (x + rnd.uniform(-0.01, 0.01), 0, z), alt if rnd.random() < 0.3 else main,
                rot=(0, 0, rnd.uniform(-0.04, 0.04)), bevel=0.03)
        z += h
    rune(x, -0.215, 0.42, 0.42)
    kit.box(0.54, 0.52, 0.12, (x, 0, SPRING - 0.12), main, bevel=0.03)
    if land == "vale":
        kit.moss((x - side * 0.1, -0.12, SPRING), r=0.13)
        if side > 0:
            kit.ivy([(x + 0.2, -0.22, h) for h in (0.25, 0.45, 0.65, 0.85)])
    elif land == "abbey":
        kit.box(0.45, 0.45, 0.05, (x, 0, 0.9), accent, bevel=0.01)
    else:
        kit.gem(0.06, 0.26, (x - side * 0.22, -0.05, 0.55), accent, n=5, rot=(0, -side * 0.7, 0))


def crystals(x, y, scale, rnd):
    for k in range(3):
        h = scale * rnd.uniform(0.25, 0.42) * (1.3 if k == 0 else 1)
        kit.gem(scale * 0.07, h, (x + rnd.uniform(-0.07, 0.07), y + rnd.uniform(-0.05, 0.05), -0.02),
                glow("shard", 0xA772F0, 1.4) if k == 0 else "violet", n=5,
                rot=(rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), rnd.uniform(0, 3)))


def build(f):
    land, yaw = LANDS[f % 3], (YAW if f >= 3 else 0.0)
    main, alt, accent = STONES[land]
    rnd = random.Random(7 + f % 3)
    kit.box(2 * OPEN + 0.12, 0.72, 0.06, (0, 0, 0), alt, bevel=0.02)  # the threshold foes step across
    for side in (-1, 1):
        pillar(side, main, alt, accent, land, rnd)
    # Nine voussoirs; the keystone stands proud and carries a glowing shard.
    n, inner, outer = 9, OPEN, OPEN + 0.26
    for k in range(n):
        a0, a1 = math.pi * k / n + 0.012, math.pi * (k + 1) / n - 0.012
        top = outer + (0.08 if k == n // 2 else 0)
        wedge = [(math.cos(a0) * inner, math.sin(a0) * inner), (math.cos(a0) * top, math.sin(a0) * top),
                 (math.cos(a1) * top, math.sin(a1) * top), (math.cos(a1) * inner, math.sin(a1) * inner)]
        kit.poly(wedge, 0.46 if k == n // 2 else 0.42, (0, 0, SPRING), alt if k == n // 2 else main, bevel=0.02)
    kit.gem(0.07, 0.16, (0, -0.25, SPRING + outer - 0.02), glow("shard", 0xA772F0, 1.4), n=4,
            rot=(math.pi / 2, 0, 0))
    if land == "vault":
        for dx in (-0.25, 0.3):
            kit.gem(0.05, 0.24, (dx, 0, SPRING + outer - 0.06), accent, n=5, rot=(0, dx * 2, 0))
    elif land == "vale":
        kit.moss((-0.35, -0.05, SPRING + 0.7), r=0.11)
    # The vortex fills the opening, set a little back from the face of the arch.
    arc = [(math.cos(math.pi * k / 16) * OPEN, SPRING + math.sin(math.pi * k / 16) * OPEN) for k in range(17)]
    kit.poly([(-OPEN, 0.06), (OPEN, 0.06)] + arc, 0.04, (0, 0.02, 0), vortex())
    crystals(-(OPEN + 0.58), -0.28, 1.0, rnd)
    crystals(OPEN + 0.6, -0.22, 0.8, rnd)
    kit.rubble((0, 0, 0), 1.15, count=8, seed=3 + f % 3, material=alt)
    # Turn the whole gate for the side view.
    kit.group([o for o in bpy.data.objects if o.parent is None and o.type in ("MESH", "EMPTY")
               and o.name != "catcher"], rot=(0, 0, yaw))
    # Violet light from the vortex on the pillars' inner faces and the ground in front.
    light = bpy.data.objects.get("rift")
    if not light:
        data = bpy.data.lights.new("rift", "POINT")
        data.energy = 25
        data.color = (0.72, 0.45, 1.0)
        data.shadow_soft_size = 0.4
        light = bpy.data.objects.new("rift", data)
        bpy.context.collection.objects.link(light)
        coll = bpy.data.collections.get("no_key")
        if coll:  # the catcher takes sky occlusion only, as with the key and rim
            light.light_linking.receiver_collection = coll
    light.location = (math.sin(yaw) * 0.5, -math.cos(yaw) * 0.5, 0.95)
