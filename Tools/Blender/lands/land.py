# blender -b --factory-startup -P Tools/Blender/lands/land.py -- <land> <maps.json> <out.png> [scale]
# Bakes one battlefield with Cycles from the exported layout (Tools/MapExport.swift), so lanes,
# water, rises, chasms and obstacles land exactly where the rules put them.
#
# The camera is orthographic and tilted TILT from vertical. Ground Y is stretched by 1 / cos(TILT),
# so a map point (mx, my) still lands at pixel (mx, my): placement, reach circles and lanes line up,
# while props and banks show a little of their sides.
import json
import math
import os
import random
import sys

import bpy
import bmesh
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
import kit  # noqa: E402
from kit import box, cyl, cone, sphere, gem, beam, poly, rgb  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:]
LAND, SRC, OUT = args[0], args[1], args[2]
SCALE = int(args[3]) if len(args) > 3 else 2
DATA = json.load(open(SRC))
L = DATA["lands"][LAND]
W, H, HALF = DATA["width"], DATA["height"], DATA["roadHalf"]
TILT = math.radians(30)
C = math.cos(TILT)
rnd = random.Random({"vale": 11, "abbey": 23, "vault": 37}[LAND])

# Palettes follow Game/Painter.swift so the bake keeps each land's identity.
LANDS = {
    "vale": dict(ground=[0x8A9A5B, 0x6F8A4C, 0x587A45], cliff=0x7C6E58, road=[0xCDB48A, 0xBFA67D],
                 bed=0x2F5A5E, water=0x2F6670, shallows=0x7FA79A, foliage=[0x4A6E3A, 0x3E6136, 0x587C41],
                 trunk=0x5E4632, stone=0xA39E92, roof=0x4F5868, banner=0x9C3A2E, bloom=[0xE9D9A0, 0xC9A3B4],
                 key=(1.0, 0.92, 0.8), sky=(0.42, 0.5, 0.62), sun=4.4, conifers=0.45, glow=0xFFD27A),
    "abbey": dict(ground=[0xA08F55, 0x887F4A, 0x6E7042], cliff=0x76665A, road=[0xC4BCAC, 0xB3AB9B],
                  bed=0x3D5558, water=0x3D6168, shallows=0x8EA393, foliage=[0xB4582E, 0xC98A3B, 0x8E3F27],
                  trunk=0x4F3A2C, stone=0xABA392, roof=0x8A4A35, banner=0x2F4F5E, bloom=[0xE6C47A, 0xC2694A],
                  key=(1.0, 0.86, 0.7), sky=(0.48, 0.44, 0.55), sun=4.2, conifers=0.15, glow=0xF08A3A),
    "vault": dict(ground=[0x3E5752, 0x324A48, 0x293F41], cliff=0x3A3F4A, road=[0x878693, 0x7A7987],
                  bed=0x16343C, water=0x1E4B57, shallows=0x5F8E8E, foliage=[0x6A5A86, 0x7B6A97, 0x584B73],
                  trunk=0x3B3440, stone=0x7E8190, roof=0x3D4257, banner=0x7A4A8E, bloom=[0x9FD8CF, 0xB9A6E0],
                  key=(0.78, 0.9, 1.0), sky=(0.2, 0.22, 0.34), sun=2.6, conifers=0.6, glow=0x8FE3D6),
}[LAND]


def wp(mx, my, z=0.0):
    return (mx / 100, (H - my) / 100 / C, z)


def colour(name, hexv, texture):
    """A land material through the kit's procedural surfaces."""
    kit.PALETTE[name] = hexv
    m = bpy.data.materials.get("k_" + name)
    if m:
        return m
    m = bpy.data.materials.new("k_" + name)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.85
    kit.surface(m, hexv, texture)
    return m


# MARK: Fields on a 2-point grid, rows from the top of the map.

GS = 2.0
gx = np.arange(GS / 2, W, GS)
gy = np.arange(GS / 2, H, GS)
X, Y = np.meshgrid(gx, gy)


def seg_dist(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
    return np.hypot(px - (ax + dx * t), py - (ay + dy * t))


def poly_dist(px, py, pts):
    d = np.full(px.shape, 1e9)
    inside = np.zeros(px.shape, bool)
    n = len(pts)
    for i in range(n):
        (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
        d = np.minimum(d, seg_dist(px, py, ax, ay, bx, by))
        cross = ((ay > py) != (by > py)) & (px < (bx - ax) * (py - ay) / ((by - ay) or 1e-9) + ax)
        inside ^= cross
    return np.where(inside, -d, d)  # negative inside


def road_dist(px, py):
    d = np.full(px.shape, 1e9)
    for path in L["paths"]:
        for a, b in zip(path, path[1:]):
            d = np.minimum(d, seg_dist(px, py, a[0], a[1], b[0], b[1]))
    return d


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def vnoise(px, py, size, seed):
    r = np.random.default_rng(seed)
    nx, ny = int(W / size) + 3, int(H / size) + 3
    lat = r.random((ny, nx))
    fx, fy = px / size, py / size
    ix, iy = np.floor(fx).astype(int), np.floor(fy).astype(int)
    tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    ix, iy = np.clip(ix, 0, nx - 2), np.clip(iy, 0, ny - 2)
    a, b = lat[iy, ix], lat[iy, ix + 1]
    c, d = lat[iy + 1, ix], lat[iy + 1, ix + 1]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


road = road_dist(X, Y)
water = np.full(X.shape, 1e9)
for p in L["water"]:
    water = np.minimum(water, poly_dist(X, Y, p))
chasm = np.full(X.shape, 1e9)
for p in L["chasms"]:
    chasm = np.minimum(chasm, poly_dist(X, Y, p))
rise = np.full(X.shape, 1e9)
for cx, cy, r in L["rises"]:
    rise = np.minimum(rise, np.hypot(X - cx, Y - cy) - r)
swell = vnoise(X, Y, 330, 4) * 0.7 + vnoise(X, Y, 110, 5) * 0.3


def height(px, py):
    """World height for any map points, from the same fields (nearest 2-pt sample)."""
    i = np.clip((py / GS).astype(int), 0, X.shape[0] - 1)
    j = np.clip((px / GS).astype(int), 0, X.shape[1] - 1)
    h = (swell[i, j] - 0.5) * 0.08
    h += 0.17 * smooth(4, -4, rise[i, j])
    h -= 0.035 * smooth(HALF + 8, HALF - 6, road[i, j]) * (water[i, j] > 0)
    h -= 0.24 * smooth(10, -45, water[i, j])
    h -= 1.3 * smooth(6, -22, chasm[i, j])
    return h


# MARK: Masks for the ground shader (bottom row first, as Blender stores pixels).

def image(name, channels):
    h, w = channels[0].shape
    rgba = np.dstack(channels).astype(np.float32)[::-1]
    img = bpy.data.images.new(name, w, h, alpha=True, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    img.alpha_mode = "CHANNEL_PACKED"
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img


mask_a = image("mask_a", [
    smooth(HALF + 1.5, HALF - 1.5, road) * (water > 2),                    # road surface
    np.clip(road / HALF, 0, 2) / 2,                                         # distance across the lane
    smooth(2, -2, water),                                                   # under water
    np.exp(-np.clip(-water, 0, None) / 28) * (water < 0),                   # shallows
])
mask_b = image("mask_b", [
    np.maximum(smooth(HALF + 14, HALF + 2, road) * smooth(HALF - 1, HALF + 2, road),   # packed-earth verge
               smooth(16, 3, water) * smooth(-1, 2, water) * 0.8),                    # and a damp bank
    smooth(2, -2, chasm),                                                   # chasm floor
    smooth(3, -3, rise),                                                    # high ground
    smooth(HALF + 46, HALF, road),                                          # soft occlusion beside lanes
])


# MARK: Ground mesh: a jittered 6-point lattice, faceted.

def ground():
    step = 6.0
    xs = np.arange(-24, W + 25, step)
    ys = np.arange(-24, H + 25, step)
    MX, MY = np.meshgrid(xs, ys)
    jit = np.random.default_rng(9)
    MX = MX + jit.uniform(-1.6, 1.6, MX.shape)
    MY = MY + jit.uniform(-1.6, 1.6, MY.shape)
    HZ = height(np.clip(MX, 0, W - 1), np.clip(MY, 0, H - 1))
    HZ += jit.uniform(-0.004, 0.004, HZ.shape)  # tiny facet sparkle
    ny, nx = MX.shape
    verts = np.dstack([MX / 100, (H - MY) / 100 / C, HZ]).reshape(-1, 3)
    faces = []
    for r in range(ny - 1):
        for c in range(nx - 1):
            a, b, d, e = r * nx + c, r * nx + c + 1, (r + 1) * nx + c, (r + 1) * nx + c + 1
            faces += [(a, d, b), (b, d, e)] if (r + c) % 2 else [(a, d, e), (a, e, b)]
    me = bpy.data.meshes.new("ground")
    me.from_pydata(verts.tolist(), [], faces)
    ob = bpy.data.objects.new("ground", me)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(ground_material())
    return ob


def ground_material():
    m = bpy.data.materials.new("ground")
    m.use_nodes = True
    nt = m.node_tree
    N, Lk = nt.nodes, nt.links
    p = N["Principled BSDF"]
    p.inputs["Roughness"].default_value = 0.9
    coord = N.new("ShaderNodeTexCoord")
    mapping = N.new("ShaderNodeMapping")
    mapping.inputs["Scale"].default_value = (100 / W, 100 * C / H, 1)
    Lk.new(coord.outputs["Object"], mapping.inputs["Vector"])

    def tex(img):
        t = N.new("ShaderNodeTexImage")
        t.image = img
        t.extension = "EXTEND"
        Lk.new(mapping.outputs["Vector"], t.inputs["Vector"])
        sep = N.new("ShaderNodeSeparateColor")
        Lk.new(t.outputs["Color"], sep.inputs["Color"])
        return sep.outputs[0], sep.outputs[1], sep.outputs[2], t.outputs["Alpha"]

    road_cover, across, under, shallow = tex(mask_a)
    verge, floor, high, halo = tex(mask_b)

    def rgbnode(hexv):
        n = N.new("ShaderNodeRGB")
        n.outputs[0].default_value = rgb(hexv)
        return n.outputs[0]

    def mix(fac, a, b, blend="MIX"):
        n = N.new("ShaderNodeMix")
        n.data_type = "RGBA"
        n.blend_type = blend
        if isinstance(fac, float):
            n.inputs["Factor"].default_value = fac
        else:
            Lk.new(fac, n.inputs["Factor"])
        Lk.new(a, n.inputs["A"])
        Lk.new(b, n.inputs["B"])
        return n.outputs["Result"]

    def noise(scale, detail=2.0, vec=None):
        n = N.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value = scale
        n.inputs["Detail"].default_value = detail
        Lk.new(vec or coord.outputs["Object"], n.inputs["Vector"])
        return n.outputs["Fac"]

    def ramp(fac, stops):
        n = N.new("ShaderNodeValToRGB")
        cr = n.color_ramp
        for k, (pos, col) in enumerate(stops):
            e = cr.elements[k] if k < 2 else cr.elements.new(pos)
            e.position = pos
            e.color = col if isinstance(col, tuple) and len(col) == 4 else rgb(col)
        Lk.new(fac, n.inputs["Fac"])
        return n.outputs["Color"]

    def value(v):
        n = N.new("ShaderNodeValue")
        n.outputs[0].default_value = v
        return n.outputs[0]

    def grey(fac, lo, hi):
        r = N.new("ShaderNodeMapRange")
        r.inputs["To Min"].default_value = lo
        r.inputs["To Max"].default_value = hi
        Lk.new(fac, r.inputs["Value"])
        return r.outputs["Result"]

    def vec_grey(socket):
        n = N.new("ShaderNodeCombineColor")
        for k in range(3):
            Lk.new(socket, n.inputs[k])
        return n.outputs["Color"]

    g = LANDS["ground"]
    # Meadow: a broad dry-to-lush ramp, low-poly facets as Voronoi cells, then grass speckle.
    grass = ramp(noise(0.35, 1.0), [(0.25, g[0]), (0.55, g[1]), (0.85, g[2])])
    vor = N.new("ShaderNodeTexVoronoi")
    vor.inputs["Scale"].default_value = 2.6
    vor.inputs["Randomness"].default_value = 0.9
    Lk.new(coord.outputs["Object"], vor.inputs["Vector"])
    facets = vec_grey(grey(vor.outputs["Distance"], 0.95, 1.04))
    cells = N.new("ShaderNodeSeparateColor")
    Lk.new(vor.outputs["Color"], cells.inputs["Color"])
    grass = mix(grey(cells.outputs[2], 0.0, 0.5), grass, ramp(cells.outputs[1], [(0.2, g[0]), (0.8, g[2])]))
    grass = mix(1.0, grass, vec_grey(grey(cells.outputs[0], 0.88, 1.1)), "MULTIPLY")
    grass = mix(1.0, grass, facets, "MULTIPLY")
    grass = mix(1.0, grass, vec_grey(grey(noise(40.0, 3.0), 0.86, 1.1)), "MULTIPLY")
    # Darken around lanes so roads sit into the land.
    grass = mix(1.0, grass, vec_grey(grey(halo, 1.0, 0.82)), "MULTIPLY")
    # Cliffs and banks: any steep face shows bare earth or rock.
    geo = N.new("ShaderNodeNewGeometry")
    nz = N.new("ShaderNodeSeparateXYZ")
    Lk.new(geo.outputs["Normal"], nz.inputs[0])
    steep = N.new("ShaderNodeMapRange")
    steep.inputs["From Min"].default_value = 0.9
    steep.inputs["From Max"].default_value = 0.6
    Lk.new(nz.outputs["Z"], steep.inputs["Value"])
    rock = mix(1.0, rgbnode(LANDS["cliff"]), vec_grey(grey(noise(25.0, 3.0), 0.8, 1.15)), "MULTIPLY")
    base = mix(steep.outputs["Result"], grass, rock)
    # High ground is a touch brighter and drier.
    base = mix(grey(high, 0.0, 0.35), base, rgbnode(g[0]))
    # Packed-earth verge then the lane: worn lighter centre, darker edges, gravel speckle.
    earth = mix(0.55, rgbnode(LANDS["road"][1]), rgbnode(g[2]))
    earth = mix(1.0, earth, vec_grey(value(0.8)), "MULTIPLY")
    base = mix(verge, base, earth)
    r0, r1 = rgb(LANDS["road"][0]), rgb(LANDS["road"][1])
    rut = tuple(c * 0.8 for c in r1[:3]) + (1,)
    lane = ramp(across, [(0.0, r0), (0.12, r0), (0.17, rut), (0.22, r1), (0.34, r1),
                         (0.47, tuple(c * 0.74 for c in r1[:3]) + (1,))])
    lane = mix(1.0, lane, vec_grey(grey(noise(60.0, 2.0), 0.88, 1.08)), "MULTIPLY")
    lane = mix(1.0, lane, vec_grey(grey(cells.outputs[1], 0.95, 1.05)), "MULTIPLY")
    base = mix(road_cover, base, lane)
    # Beds under water and the chasm floor.
    bed = mix(shallow, rgbnode(LANDS["bed"]), rgbnode(LANDS["shallows"]))
    bed = mix(1.0, bed, vec_grey(grey(noise(20.0), 0.8, 1.2)), "MULTIPLY")
    base = mix(under, base, bed)
    base = mix(floor, base, rgbnode(0x1A1012))
    Lk.new(base, p.inputs["Base Color"])
    # The chasm glows from below: deeper faces emit.
    pos = N.new("ShaderNodeSeparateXYZ")
    Lk.new(geo.outputs["Position"], pos.inputs[0])
    deep = N.new("ShaderNodeMapRange")
    deep.inputs["From Min"].default_value = -0.5
    deep.inputs["From Max"].default_value = -1.25
    deep.inputs["To Max"].default_value = 3.5
    Lk.new(pos.outputs["Z"], deep.inputs["Value"])
    # Dark rock floor split by glowing fissures, not a flat sheet of light.
    cracks = N.new("ShaderNodeTexVoronoi")
    cracks.feature = "DISTANCE_TO_EDGE"
    cracks.inputs["Scale"].default_value = 7.0
    Lk.new(coord.outputs["Object"], cracks.inputs["Vector"])
    seam = N.new("ShaderNodeMapRange")
    seam.inputs["From Min"].default_value = 0.0
    seam.inputs["From Max"].default_value = 0.09
    seam.inputs["To Min"].default_value = 1.0
    seam.inputs["To Max"].default_value = 0.12
    Lk.new(cracks.outputs["Distance"], seam.inputs["Value"])
    heat = N.new("ShaderNodeMath"); heat.operation = "MULTIPLY"
    Lk.new(deep.outputs["Result"], heat.inputs[0])
    Lk.new(seam.outputs["Result"], heat.inputs[1])
    Lk.new(heat.outputs[0], p.inputs["Emission Strength"])
    p.inputs["Emission Color"].default_value = rgb(0xE8501A)
    return m


# MARK: Water: a refracting surface with absorption, faceted ripples and shore foam.

def water_surface():
    for k, pts in enumerate(L["water"]):
        bm = bmesh.new()
        verts = [bm.verts.new(wp(x, y, -0.04)) for x, y in pts]
        f = bm.faces.new(verts)
        bmesh.ops.triangulate(bm, faces=[f])
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=6, use_grid_fill=True)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        for v in bm.verts:
            v.co.z += rnd.uniform(-0.006, 0.006)
        me = bpy.data.meshes.new(f"water{k}")
        bm.to_mesh(me)
        ob = bpy.data.objects.new(f"water{k}", me)
        bpy.context.collection.objects.link(ob)
        m = bpy.data.materials.new("water")
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = rgb(LANDS["shallows"])
        p.inputs["Roughness"].default_value = 0.06
        p.inputs["IOR"].default_value = 1.33
        p.inputs["Transmission Weight"].default_value = 0.92
        p.inputs["Coat Weight"].default_value = 0.3
        ob.data.materials.append(m)
        # Foam: a broken white ribbon just inside the shore.
        n = len(pts)
        for i in range(n):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
            length = math.hypot(bx - ax, by - ay)
            steps = max(1, int(length / 18))
            for s in range(steps):
                if rnd.random() < 0.35:
                    continue
                t = (s + rnd.random() * 0.5) / steps
                x, y = ax + (bx - ax) * t, ay + (by - ay) * t
                if not (0 < x < W and 0 < y < H):
                    continue
                sphere(rnd.uniform(0.03, 0.06), wp(x, y, -0.035), "foam", sub=1,
                       scale=(1.6, 1.0, 0.15))


# MARK: Props

def oak(x, y, r):
    s = r / 60
    z0 = height(np.array([x]), np.array([y]))[0]
    trunk = colour("trunk", LANDS["trunk"], "grain")
    t = cyl(0.09 * s, 0.45 * s, wp(x, y, z0), trunk, n=6, top=0.06 * s)
    for k in range(7):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(0.0, 0.32) * s
        q = wp(x, y)
        leaf = colour(f"leaf{k % 3}", LANDS["foliage"][k % 3], "organic")
        sphere(rnd.uniform(0.24, 0.34) * s, (q[0] + math.cos(a) * d, q[1] + math.sin(a) * d * 0.8,
               z0 + rnd.uniform(0.55, 0.85) * s), leaf, sub=1)
    return t


def conifer(x, y, r):
    s = r / 60
    z0 = height(np.array([x]), np.array([y]))[0]
    q = wp(x, y, z0)
    cyl(0.07 * s, 0.3 * s, q, colour("trunk", LANDS["trunk"], "grain"), n=6)
    for k, (rad, z) in enumerate(((0.45, 0.2), (0.36, 0.52), (0.25, 0.8))):
        leaf = colour(f"leaf{(k + 1) % 3}", LANDS["foliage"][(k + 1) % 3], "organic")
        cone(rad * s, 0.5 * s, (q[0], q[1], z0 + z * s), leaf, n=7, spin=rnd.uniform(0, 1))


def rock(x, y, r, seed):
    z0 = height(np.array([x]), np.array([y]))[0]
    q = wp(x, y, z0)
    stone = colour("rockstone", LANDS["stone"], "organic")
    for k in range(3 if r > 25 else 1):
        rr = r / 100 * (0.7 if k == 0 else 0.4)
        o = sphere(rr, (q[0] + (k - 1) * rr * 0.9, q[1] + rnd.uniform(-0.05, 0.05), z0 + rr * 0.25),
                   stone, sub=1, scale=(1, 0.9, 0.65))
        for v in o.data.vertices:
            v.co *= rnd.uniform(0.85, 1.12)
    kit.moss((q[0] - r / 300, q[1], z0 + r / 220), r / 400)


def ruin(x, y, r):
    z0 = height(np.array([x]), np.array([y]))[0]
    q = wp(x, y, z0)
    stone = colour("ruinstone", LANDS["stone"], "masonry")
    span = r / 100
    for k in range(5):
        h = rnd.uniform(0.25, 0.7) * (1.0 - abs(k - 2) * 0.18)
        box(span * 0.36, 0.22, h, (q[0] - span * 0.75 + k * span * 0.36, q[1], z0), stone, bevel=0.02)
    for k in range(3):
        box(span * 0.3, 0.22, 0.4 + k * 0.15, (q[0] + span * 0.75, q[1] + 0.2 - k * 0.25, z0), stone, bevel=0.02)
    kit.rubble((q[0], q[1] - 0.2, z0), span * 0.9, 9, seed=int(x + y))
    kit.ivy([(q[0] - span * 0.4, q[1] - 0.12, z0 + z) for z in (0.1, 0.25, 0.4)])
    box(span * 0.4, 0.2, 0.18, (q[0] + span * 0.1, q[1] - 0.45, z0), stone, rot=(0.1, 0.2, 0.5))


def column(x, y, r):
    z0 = height(np.array([x]), np.array([y]))[0]
    q = wp(x, y, z0)
    stone = colour("colstone", LANDS["stone"], "masonry")
    rr = r / 100
    box(rr * 2.6, rr * 2.6, 0.08, q, stone)
    cyl(rr * 0.9, 0.55, (q[0], q[1], z0 + 0.08), stone, n=10)
    cyl(rr * 1.05, 0.08, (q[0], q[1], z0 + 0.63), stone, n=10, top=rr * 0.9)
    cyl(rr * 0.85, 0.3, (q[0] + rr * 2.2, q[1] - rr, z0 + rr * 0.85), stone, n=10, rot=(0, math.pi / 2, 0.4))


def crystal(x, y, r):
    z0 = height(np.array([x]), np.array([y]))[0]
    q = wp(x, y, z0)
    rr = r / 100
    shard = bpy.data.materials.get("crystal") or bpy.data.materials.new("crystal")
    if not shard.use_nodes:
        shard.use_nodes = True
        p = shard.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = rgb(0x5FC9C0)
        p.inputs["Roughness"].default_value = 0.2
        p.inputs["Emission Color"].default_value = rgb(0x6FE0D2)
        p.inputs["Emission Strength"].default_value = 0.9
        kit.surface(shard, 0x5FC9C0, "crystal")
    kit.rubble((q[0], q[1], z0), rr * 0.7, 6, seed=int(x), material="stone_dark")
    for k in range(6):
        a = k * 1.1
        gem(rr * rnd.uniform(0.22, 0.38), rr * rnd.uniform(1.0, 2.2) * (1.3 if k == 0 else 1),
            (q[0] + math.cos(a) * rr * 0.4 * (k > 0), q[1] + math.sin(a) * rr * 0.3 * (k > 0), z0 - 0.05), shard, n=5,
            rot=(math.cos(a) * 0.4 * (k > 0), math.sin(a) * 0.4 * (k > 0), 0))
    light(q[0], q[1], z0 + 0.4, LANDS["glow"], 18 * rr)


def mushroom(x, y, r):
    z0 = height(np.array([x]), np.array([y]))[0]
    q = wp(x, y, z0)
    rr = r / 100
    cap = colour("cap", 0x7B5AA6, "organic")
    stem = colour("stem", 0xD8D2C4, "organic")
    for k, (dx, s) in enumerate(((0, 1.0), (rr * 0.8, 0.6), (-rr * 0.7, 0.45))):
        cyl(rr * 0.18 * s, rr * 1.1 * s, (q[0] + dx, q[1] + k * 0.05, z0), stem, n=7, top=rr * 0.14 * s)
        sphere(rr * 0.6 * s, (q[0] + dx, q[1] + k * 0.05, z0 + rr * 1.1 * s), cap, sub=1, scale=(1, 1, 0.45))
        for j in range(4):
            a = j * 1.6 + k
            sphere(rr * 0.07 * s, (q[0] + dx + math.cos(a) * rr * 0.35 * s, q[1] + k * 0.05 + math.sin(a) * rr * 0.3 * s,
                                   z0 + rr * 1.3 * s), "heal", sub=1)
    light(q[0], q[1], z0 + 0.3, 0xB9A6E0, 6 * rr)


def light(x, y, z, hexv, power):
    d = bpy.data.lights.new("p", "POINT")
    d.energy = power
    d.color = rgb(hexv)[:3]
    d.shadow_soft_size = 0.2
    o = bpy.data.objects.new("p", d)
    o.location = (x, y, z)
    bpy.context.collection.objects.link(o)


def gatehouse(gx_, gy_, direction):
    z0 = height(np.array([gx_]), np.array([gy_]))[0]
    q = wp(gx_, gy_, z0)
    stone = colour("gatestone", 0xB2AC9F, "masonry")
    roof = colour("gateroof", LANDS["roof"], "shingle")
    banner = colour("gatebanner", LANDS["banner"], "cloth")
    span = (HALF + 34) / 100
    for side in (-1, 1):
        x = q[0] + side * span
        box(0.62, 0.62, 1.15, (x, q[1], z0), stone, bevel=0.03)
        box(0.7, 0.7, 0.08, (x, q[1], z0 + 1.15), stone)
        for mx in (-0.24, 0.0, 0.24):
            for my in (-0.24, 0.24):
                box(0.13, 0.13, 0.13, (x + mx, q[1] + my, z0 + 1.2), stone, bevel=0.01)
        cone(0.5, 0.55, (x, q[1], z0 + 1.23), roof, n=4)
        box(0.1, 0.04, 0.2, (x, q[1] - 0.32, z0 + 0.75), "iron_dark", bevel=0.005)
        kit.lantern((x - side * 0.36, q[1] - 0.3, z0 + 0.55), scale=0.9)
    box(span * 2 - 0.4, 0.5, 0.28, (q[0], q[1], z0 + 0.85), stone)
    for k in range(5):
        box(0.1, 0.06, 0.1, (q[0] - 0.4 + k * 0.2, q[1] - 0.25, z0 + 1.13), stone, bevel=0.01)
    for k in range(6):
        beam((q[0] - 0.5 + k * 0.2, q[1] - 0.05, z0 + 0.85), (q[0] - 0.5 + k * 0.2, q[1] - 0.05, z0 + 0.55),
             0.035, material="iron_dark")
    kit.banner((q[0], q[1] - 0.27, z0 + 0.82), w=0.36, h=0.5, cloth=banner, trim="gold", emblem="gold")


def bridges():
    plank = colour("bridgeplank", 0x7A5A3E, "grain")
    runs = []
    for path in L["paths"]:
        run = []
        for a in path:
            i = int(np.clip(a[1] / GS, 0, X.shape[0] - 1))
            j = int(np.clip(a[0] / GS, 0, X.shape[1] - 1))
            if water[i, j] < 24:
                run.append(a)
            elif run:
                runs.append(run)
                run = []
    built = []
    for run in runs:
        (ax, ay), (bx, by) = run[0], run[-1]
        mid = ((ax + bx) / 2, (ay + by) / 2)
        if len(run) < 2 or any(math.hypot(mid[0] - u, mid[1] - v) < 60 for u, v in built):
            continue
        built.append(mid)
        ang = math.atan2(-(by - ay) / C, bx - ax)
        length = math.hypot(bx - ax, by - ay)
        steps = int(length / 12)
        for s in range(steps + 1):
            t = s / max(steps, 1)
            x, y = ax + (bx - ax) * t, ay + (by - ay) * t
            q = wp(x, y, 0.0)
            box(0.105, (2 * HALF + 14) / 100 * rnd.uniform(0.96, 1.04), 0.045, q, plank,
                rot=(0, 0, ang + rnd.uniform(-0.03, 0.03)), bevel=0.01)
            for side in (-1, 1):
                ox = -math.sin(ang) * side * (HALF + 10) / 100
                oy = math.cos(ang) * side * (HALF + 10) / 100
                if s % 3 == 0:
                    cyl(0.035, 0.5, (q[0] + ox, q[1] + oy, -0.3), "timber_dark", n=6)
                    kit.rivets([(q[0] + ox, q[1] + oy - 0.03, 0.12)], 0.015)
        for side in (-1, 1):
            ox = -math.sin(ang) * side * (HALF + 10) / 100
            oy = math.cos(ang) * side * (HALF + 10) / 100
            a3, b3 = wp(ax, ay, 0.17), wp(bx, by, 0.17)
            beam((a3[0] + ox, a3[1] + oy, 0.17), (b3[0] + ox, b3[1] + oy, 0.17), 0.04, material="timber")


def scatter():
    grid = np.array(L["grid"]).reshape(int(math.ceil((H - 4) / 8)), int(math.ceil((W - 4) / 8)))

    def open_at(x, y):
        i, j = int(min(grid.shape[0] - 1, y / 8)), int(min(grid.shape[1] - 1, x / 8))
        return grid[i, j] in (0, 2)

    blade = colour("blade", LANDS["foliage"][2], "organic")
    blade_dark = colour("blade2", LANDS["ground"][1], "organic")
    clover = colour("clover", LANDS["ground"][2], "organic")
    for n in range(260):
        cx, cy = rnd.uniform(10, W - 10), rnd.uniform(10, H - 10)
        if not open_at(cx, cy):
            continue
        for _ in range(rnd.randint(3, 6)):
            x, y = cx + rnd.gauss(0, 10), cy + rnd.gauss(0, 7)
            if not open_at(x, y):
                continue
            z0 = height(np.array([x]), np.array([y]))[0]
            q = wp(x, y, z0)
            roll = rnd.random()
            if roll < 0.12:
                col = colour(f"bloom{n % 2}", LANDS["bloom"][n % 2], "cloth")
                cyl(0.006, 0.07, (q[0], q[1], z0), blade_dark, n=3, bevel=0)
                for k in range(5):
                    a = k * 1.26
                    sphere(0.014, (q[0] + math.cos(a) * 0.017, q[1] + math.sin(a) * 0.012, z0 + 0.075), col, sub=1)
                sphere(0.01, (q[0], q[1], z0 + 0.08), "gold", sub=1)
            elif roll < 0.3:
                sphere(0.04, (q[0], q[1], z0), clover, sub=1, scale=(1, 0.8, 0.35))
            else:
                for k in range(4):
                    cone(0.016, rnd.uniform(0.07, 0.13), (q[0] + (k - 1.5) * 0.018, q[1] + rnd.uniform(-0.01, 0.01), z0 - 0.005),
                         blade if k % 2 else blade_dark, n=3, rot=(rnd.uniform(-0.35, 0.35), rnd.uniform(-0.45, 0.45), 0), bevel=0)
    # Bushes and ferns hug the map edges, where nothing can be built anyway.
    for n in range(70):
        side = rnd.randrange(4)
        x = rnd.uniform(0, W) if side < 2 else (rnd.uniform(0, 26) if side == 2 else rnd.uniform(W - 26, W))
        y = rnd.uniform(0, H) if side >= 2 else (rnd.uniform(0, 26) if side == 0 else rnd.uniform(H - 26, H))
        i, j = int(np.clip(y / GS, 0, X.shape[0] - 1)), int(np.clip(x / GS, 0, X.shape[1] - 1))
        if road[i, j] < HALF + 20 or water[i, j] < 10 or chasm[i, j] < 10:
            continue
        z0 = height(np.array([x]), np.array([y]))[0]
        q = wp(x, y, z0)
        for k in range(3):
            leaf = colour(f"leaf{k % 3}", LANDS["foliage"][k % 3], "organic")
            sphere(rnd.uniform(0.1, 0.16), (q[0] + rnd.uniform(-0.12, 0.12), q[1] + rnd.uniform(-0.06, 0.06), z0 + 0.06),
                   leaf, sub=1, scale=(1, 0.9, 0.75))
    # Verge stones and pebbles.
    for path in L["paths"]:
        d = rnd.uniform(0, 60)
        pts = path
        for i in range(0, len(pts) - 1, 3):
            if rnd.random() < 0.55:
                continue
            a, b = pts[i], pts[i + 1]
            ang = math.atan2(b[1] - a[1], b[0] - a[0])
            side = rnd.choice((-1, 1))
            off = rnd.uniform(HALF + 6, HALF + 20)
            x, y = a[0] - math.sin(ang) * off * side, a[1] + math.cos(ang) * off * side
            if 0 < x < W and 0 < y < H and open_at(x, y):
                rock(x, y, rnd.uniform(5, 9), i)


def build():
    kit.stage(int(W), int(H), W / 100, H / 2, scale=SCALE, samples=128)
    scene = bpy.context.scene
    scene.render.film_transparent = False
    cam = scene.camera
    cam.data.shift_y = 0
    cam.rotation_euler = (TILT, 0, 0)
    cx, cy = W / 200, H / 200 / C
    d = 40
    cam.location = (cx, cy - math.sin(TILT) * d, math.cos(TILT) * d)
    key = bpy.data.objects["key"]
    key.data.color = LANDS["key"]
    key.data.energy = LANDS["sun"]
    key.data.angle = math.radians(4)
    world = scene.world.node_tree.nodes["Background"]
    world.inputs["Color"].default_value = LANDS["sky"] + (1,)
    world.inputs["Strength"].default_value = 0.65
    kit.PALETTE["foam"] = 0xE8F2EE
    ground()
    water_surface()
    bridges()
    for kind, x, y, r in L["obstacles"]:
        if kind == "tree":
            count = 1 if r < 40 else 3
            for k in range(count):
                a = rnd.uniform(0, 2 * math.pi)
                d = 0 if k == 0 else r * rnd.uniform(0.45, 0.7)
                (conifer if rnd.random() < LANDS["conifers"] else oak)(
                    x + math.cos(a) * d, y + math.sin(a) * d, r * (1.0 if k == 0 else rnd.uniform(0.55, 0.75)))
        elif kind == "rock":
            rock(x, y, r, int(x))
        elif kind == "ruin":
            ruin(x, y, r)
        elif kind == "column":
            column(x, y, r)
        elif kind == "crystal":
            crystal(x, y, r)
        elif kind == "mushroom":
            mushroom(x, y, r)
    done = []
    for (x, y), path in zip(L["gatehouses"], L["paths"]):
        if any(math.hypot(x - u, y - v) < 40 for u, v in done):
            continue
        done.append((x, y))
        gatehouse(x, y, 0)
    scatter()
    kit.render(OUT)


build()
