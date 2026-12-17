# blender -b --factory-startup -P Tools/Blender/lands/land.py -- <land> <maps.json> <out.png> [scale]
# Bakes one battlefield with Cycles from the exported layout (Tools/MapExport.swift), so lanes,
# water, rises, chasms and obstacles land exactly where the rules put them.
#
# The camera is orthographic and tilted TILT from vertical. Ground Y is stretched by 1 / cos(TILT),
# so a map point (mx, my) at height 0 lands at pixel (mx, my). Raised ground (rises, swells, lane
# beds) is slid north by z * tan(TILT) so it too lands on its own pixel: a rise's crest is drawn
# exactly on its gameplay circle. Water and chasm depths are left unslid, so they keep real parallax.
#
# The ground's colour and glow are painted in numpy at one texel per map point (paint_<land>) and
# UV-mapped by map coordinates. Props stand only where towers can never be placed (see room()).
import json
import math
import os
import random
import sys

import bpy
import bmesh
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
sys.path.insert(0, HERE)
import kit  # noqa: E402
from kit import box, cyl, cone, sphere, beam, rgb  # noqa: E402
import props as P  # noqa: E402
from props import colour, light, off  # noqa: E402

args = sys.argv[sys.argv.index("--") + 1:]
LAND, SRC, OUT = args[0], args[1], args[2]
SCALE = int(args[3]) if len(args) > 3 else 2
DATA = json.load(open(SRC))
L = DATA["lands"][LAND]
W, H, HALF = int(DATA["width"]), int(DATA["height"]), DATA["roadHalf"]
# Real terrain past the left and right edges. On a phone wider than the board the field shows up to
# a fifth of the board's width on each side (Field.fit), so the bake carries the land that far.
BLEED = 220
WB = W + 2 * BLEED
FOOT = 38.0  # Layout.footprint
TILT = math.radians(30)
C, S, T = math.cos(TILT), math.sin(TILT), math.tan(TILT)
SEED = {"vale": 11, "abbey": 23, "vault": 37}[LAND]
rnd = random.Random(SEED)
P.rnd.seed(SEED)

LOOK = {
    "vale": dict(key=(1.0, 0.92, 0.78), sun=4.6, sky=(0.44, 0.52, 0.66), fill=0.7, rim=1.0,
                 cliff=0x7A6A55, bed=0x2D5157, shallows=0x6E9C8E, glass=0x9CC9C0),
    "abbey": dict(key=(1.0, 0.66, 0.4), sun=3.1, sky=(0.38, 0.3, 0.52), fill=0.62, rim=1.7,
                  cliff=0x4A3A36, bed=0x3D5558, shallows=0x8EA393, glass=0xA9B9A8),
    "vault": dict(key=(0.7, 0.84, 1.0), sun=1.7, sky=(0.16, 0.18, 0.3), fill=0.75, rim=1.0,
                  cliff=0x2C303B, bed=0x0E3A40, shallows=0x2E8C88, glass=0x4A9C98),
}[LAND]


# MARK: Fields, one sample per map point, rows from the top.

gx = np.arange(-BLEED, W + BLEED, dtype=np.float32) + 0.5
gy = np.arange(H, dtype=np.float32) + 0.5
X, Y = np.meshgrid(gx, gy)


def seg_dist(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
    return np.hypot(px - (ax + dx * t), py - (ay + dy * t))


def poly_dist(px, py, pts):
    d = np.full(px.shape, 1e9, np.float32)
    inside = np.zeros(px.shape, bool)
    n = len(pts)
    for i in range(n):
        (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
        d = np.minimum(d, seg_dist(px, py, ax, ay, bx, by))
        if ay != by:
            inside ^= ((ay > py) != (by > py)) & (px < (bx - ax) * (py - ay) / (by - ay) + ax)
    return np.where(inside, -d, d)  # negative inside


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def vnoise(size, seed, px=None, py=None):
    px = X if px is None else px
    py = Y if py is None else py
    r = np.random.default_rng(seed)
    nx, ny = int(W / size) + 3, int(H / size) + 3
    # The bleed's lattice is drawn after the board's, so the board keeps its own noise.
    pad = int(BLEED / size) + 2
    lat = r.random((ny, nx))
    lat = np.hstack([r.random((ny, pad)), lat, r.random((ny, pad))]).astype(np.float32)
    fx, fy = px / size, py / size
    ix, iy = np.floor(fx).astype(int), np.floor(fy).astype(int)
    tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    ix, iy = np.clip(ix + pad, 0, nx + 2 * pad - 2), np.clip(iy, 0, ny - 2)
    a, b = lat[iy, ix], lat[iy, ix + 1]
    c, d = lat[iy + 1, ix], lat[iy + 1, ix + 1]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def fbm(size, seed, octaves=3):
    total, amp, norm = 0, 1.0, 0
    for k in range(octaves):
        total = total + vnoise(size / 2 ** k, seed + k) * amp
        norm += amp
        amp *= 0.5
    return total / norm


def voronoi(size, seed, jitter=0.9):
    """Cell value, distance to the cell's seed and distance to the nearest cell edge (px)."""
    r = np.random.default_rng(seed)
    ny, nx = int(H / size) + 3, int(W / size) + 3
    fx, fy, val = r.random((ny, nx)), r.random((ny, nx)), r.random((ny, nx))
    pad = int(BLEED / size) + 2
    fx, fy, val = (np.hstack([r.random((ny, pad)), a, r.random((ny, pad))]) for a in (fx, fy, val))
    cx, cy = X / size, Y / size
    ix, iy = np.floor(cx).astype(int), np.floor(cy).astype(int)
    d1 = np.full(X.shape, 9.0, np.float32)
    d2 = d1.copy()
    v = np.zeros(X.shape, np.float32)
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            jx, jy = np.clip(ix + ox + pad, 0, nx + 2 * pad - 1), np.clip(iy + oy, 0, ny - 1)
            px = ix + ox + 0.5 + (fx[jy, jx] - 0.5) * jitter
            py = iy + oy + 0.5 + (fy[jy, jx] - 0.5) * jitter
            d = np.hypot(cx - px, cy - py)
            closer = d < d1
            d2 = np.where(closer, d1, np.minimum(d2, d))
            v = np.where(closer, val[jy, jx], v)
            d1 = np.where(closer, d, d1)
    return v, d1 * size, (d2 - d1) * size * 0.5


# Roads that enter from a side, and rivers that cross the board, carry on through the bleed. Props still
# follow the layout's own lines, so the board's dressing is unchanged.
def bleed_path(path):
    path = [tuple(p) for p in path]
    for end, nxt, at in ((path[0], path[1], 0), (path[-1], path[-2], len(path))):
        if not 0 <= end[0] <= W:
            dx, dy = end[0] - nxt[0], end[1] - nxt[1]
            k = (BLEED + 80) / max(math.hypot(dx, dy), 1e-9)
            path.insert(at, (end[0] + dx * k, end[1] + dy * k))
    return path


ROADS = [bleed_path(p) for p in L["paths"]]
# Only water that crosses the board runs on; a pool at one edge stops at the wall.
WATER = [[(x - BLEED - 10 if x <= 0 else x + BLEED + 10 if x >= W else x, y) for x, y in pts]
         if min(x for x, _ in pts) <= 0 and max(x for x, _ in pts) >= W else pts for pts in L["water"]]


def road_dist(px, py):
    d = np.full(np.shape(px), 1e9, np.float32)
    for path in ROADS:
        for a, b in zip(path, path[1:]):
            d = np.minimum(d, seg_dist(px, py, a[0], a[1], b[0], b[1]))
    return d


road = road_dist(X, Y)
water = np.full(X.shape, 1e9, np.float32)
for p_ in WATER:
    water = np.minimum(water, poly_dist(X, Y, p_))
chasm = np.full(X.shape, 1e9, np.float32)
for p_ in L["chasms"]:
    chasm = np.minimum(chasm, poly_dist(X, Y, p_))
rise = np.full(X.shape, 1e9, np.float32)
for cx_, cy_, r_ in L["rises"]:
    rise = np.minimum(rise, np.hypot(X - cx_, Y - cy_) - r_)
edge = np.minimum(np.minimum(X + BLEED, W + BLEED - X), np.minimum(Y, H - Y))

ROWS, COLS = int(math.ceil((H - 4) / 8)), int(math.ceil((W - 4) / 8))
GRID = np.array(L["grid"]).reshape(ROWS, COLS)
CLS = np.where((X < 0) | (X >= W), 3,
               GRID[np.minimum((Y // 8).astype(int), ROWS - 1), np.clip((X // 8).astype(int), 0, COLS - 1)])
BUILD = np.argwhere(GRID != 3)
BX, BY = BUILD[:, 1] * 8 + 4.0, BUILD[:, 0] * 8 + 4.0


def room(x, y):
    """Distance from a map point to the nearest spot where any tower could stand."""
    return float(np.sqrt(np.min((BX - x) ** 2 + (BY - y) ** 2)))


def sample(field, x, y):
    return float(field[int(np.clip(y, 0, H - 1)), int(np.clip(x, -BLEED, W + BLEED - 1)) + BLEED])


def tall_ok(x, y, need=22, lane=10):
    """Somewhere a raised prop can stand: no tower within `need`, off the lane and out of chasms."""
    if not (-30 < x < W + 30 and -30 < y < H + 30):
        return False
    xc, yc = min(max(x, 0), W - 1), min(max(y, 0), H - 1)
    return (room(x, y) >= need and sample(road, xc, yc) > HALF + lane and sample(chasm, xc, yc) > 2
            and all(math.hypot(x - u, y - v) > 120 for u, v in L["gatehouses"]))


def low_ok(x, y):
    """Somewhere a low prop (fence, reeds, a gravestone) can stand: blocked ground off the lane."""
    xc, yc = min(max(x, 0), W - 1), min(max(y, 0), H - 1)
    return sample(road, xc, yc) > HALF + 5 and CLS[int(yc), int(xc) + BLEED] == 3 and sample(chasm, xc, yc) > 2


# MARK: Height. lift is slid north so it lands on its pixel; depth (water, chasm) is not.

swell = (fbm(420, 4, 2) - 0.5) * 0.06
lift = swell.copy()
HR = 0.24  # rise height, ~12 px on screen
# A plateau: a firm grassy shoulder just outside the crest, so the footprint reads, then a long apron
# with uneven lobes. Lanes and water keep their level, so the apron stops short of them.
rise_foot = 34 + 34 * vnoise(70, 8) ** 1.5
shoulder = 0.15 * (1 - smooth(-3, 13, rise))
apron = (HR - 0.15) * (1 - smooth(10, rise_foot, rise))
rise_h = np.where(rise <= -3, HR + (fbm(90, 9, 2) - 0.5) * 0.02, shoulder + apron)
rise_h *= np.maximum(smooth(HALF + 2, HALF + 16, road) * smooth(0, 12, water), rise <= 0)
lift += rise_h
lift -= 0.03 * smooth(HALF + 6, HALF - 6, road)
depth = -0.24 * smooth(8, -45, water)
jag = (vnoise(30, 12) - 0.5) * 10
depth -= 1.3 * smooth(5, -22 + jag, chasm)


def ground_z(x, y):
    xc, yc = int(np.clip(x, -BLEED, W + BLEED - 1)) + BLEED, int(np.clip(y, 0, H - 1))
    return float(lift[yc, xc]), float(depth[yc, xc])


def G(x, y, dz=0.0):
    """World point on the ground at map point (x, y), raised dz."""
    li, de = ground_z(x, y)
    return (x / 100, (H - y) / 100 / C - li * T, li + de + dz)


def wp(x, y, z):
    """World point at map (x, y) and absolute height z, slid like lifted ground."""
    return (x / 100, (H - y) / 100 / C - z * T, z)


# MARK: Paint helpers (sRGB in 0..1).

def hexf(h):
    return np.array([(h >> 16 & 255) / 255, (h >> 8 & 255) / 255, (h & 255) / 255], np.float32)


def lay(A, col, a):
    a = np.clip(a, 0, 1)[..., None]
    col = col if isinstance(col, np.ndarray) and col.ndim == 3 else np.asarray(col, np.float32)
    A *= 1 - a
    A += col * a


def ramp(t, stops):
    t = np.clip(t, 0, 1)
    out = np.zeros(t.shape + (3,), np.float32)
    xs = [s for s, _ in stops]
    for k in range(3):
        out[..., k] = np.interp(t, xs, [hexf(c)[k] for _, c in stops])
    return out


def shade(A, k):
    A *= np.asarray(k, np.float32)[..., None] if np.ndim(k) else k


def dots(A, mask, count, radius, colours, seed, E=None, glow=None, alpha=1.0):
    """Scatter small round dots where mask > 0.5: petals, leaves, pebbles, sparks."""
    r = np.random.default_rng(seed)
    cols = [hexf(c) for c in colours]
    ri = int(math.ceil(radius))

    def scatter(xs, ys):
        keep = mask[ys.astype(int), (xs + BLEED).astype(int)] > r.random(len(xs))
        xs, ys = xs[keep][:len(xs) // 3], ys[keep][:len(xs) // 3]
        for k, (x, y) in enumerate(zip(xs, ys)):
            rr = radius * r.uniform(0.6, 1.1)
            x0, x1 = int(max(0, x + BLEED - ri)), int(min(WB, x + BLEED + ri + 1))
            y0, y1 = int(max(0, y - ri)), int(min(H, y + ri + 1))
            if x0 >= x1 or y0 >= y1:
                continue
            d = np.hypot(X[y0:y1, x0:x1] - x, Y[y0:y1, x0:x1] - y)
            a = np.clip(rr + 0.5 - d, 0, 1) * alpha
            c = cols[k % len(cols)] * r.uniform(0.9, 1.08)
            A[y0:y1, x0:x1] = A[y0:y1, x0:x1] * (1 - a[..., None]) + c * a[..., None]
            if E is not None and glow is not None:
                E[y0:y1, x0:x1] += np.asarray(glow, np.float32) * a[..., None]

    scatter(r.uniform(0, W, count * 3), r.uniform(0, H, count * 3))
    n = int(count * 3 * 2 * BLEED / W)
    side = r.random(n) < 0.5
    scatter(np.where(side, r.uniform(-BLEED, 0, n), r.uniform(W, W + BLEED, n)), r.uniform(0, H, n))


# Common masks.
on_lane = smooth(HALF + 1.2, HALF - 1.2, road)
across = np.clip(road / HALF, 0, 1)
verge = smooth(HALF - 1, HALF + 3, road) * smooth(HALF + 30, HALF + 16, road)
in_water = smooth(1.5, -1.5, water)
in_chasm = smooth(1.5, -1.5, chasm)
on_rise = smooth(1.0, -1.0, rise)
slope = (rise > 0) * (1 - np.clip(rise / rise_foot, 0, 1)) * (rise < rise_foot)
grain = fbm(26, 40, 3)  # fine mottling
broad = fbm(300, 41, 2)  # broad dry-to-lush sweep
cell_v, cell_d, cell_e = voronoi(64, 42)  # low-poly facet patches
sunny = np.zeros(X.shape, np.float32)  # rise slopes facing the key light (left)
for cx_, cy_, r_ in L["rises"]:
    ang = np.arctan2(Y - cy_, X - cx_)
    sunny += np.clip(-np.cos(ang) * 0.7 - np.sin(ang) * 0.3, -1, 1) * (np.hypot(X - cx_, Y - cy_) < r_ + 45)


def blades(A, amount, seed):
    """Fine grass texture: short vertical strokes and speckle, off the lanes and water."""
    n = vnoise(2.2, seed, X * 1.0, Y * 0.35) * 0.6 + vnoise(1.6, seed + 1) * 0.4
    shade(A, 1 + (n - 0.5) * amount * (1 - on_lane) * (water > 0))


def lane_surface(A, near, far, rut, seed):
    """Lane colour: a worn light crown, two broad wheel ruts and darker shoulders."""
    lane = ramp(across, [(0.0, near), (0.3, near), (0.42, far), (0.52, rut), (0.6, far), (0.86, far), (1.0, rut)])
    shade(lane, 0.93 + 0.12 * fbm(60, seed, 2))
    lay(A, lane, on_lane * (water > 1))


def rise_paint(A, top, crest, slope_col, outcrop):
    """A mottled, drier plateau top, a light crest on the sunny rim, a grassy slope where chunky rock
    breaks through the turf on the shaded side."""
    lay(A, top, on_rise * (0.18 + 0.3 * smooth(0.35, 0.7, fbm(50, 79, 2))))
    lip = smooth(-7, -1, rise) * smooth(1.5, 0, rise)
    lay(A, crest, lip * np.clip(sunny * 0.45, 0, 0.4))
    lay(A, slope_col, slope * 0.4)
    # Bare earth around the outcrops (outcrops() sets the stones there).
    for x, y in OUTCROPS:
        lay(A, hexf(outcrop), smooth(16, 4, np.hypot(X - x, (Y - y) * 1.3)) * 0.35)


def outcrop_spots():
    """Two or three spots on each rise's shaded slope where rock breaks the turf."""
    r_ = random.Random(SEED + 1)
    out = []
    for cx_, cy_, rr in L["rises"]:
        for k in range(8):
            a = math.radians(r_.uniform(-20, 160))
            d = rr + r_.uniform(5, 12)
            x, y = cx_ + math.cos(a) * d, cy_ + math.sin(a) * d
            if 0 < x < W and 0 < y < H and sample(road, x, y) > HALF + 10 and sample(water, x, y) > 10 \
                    and all(math.hypot(x - u, y - v) > 45 for u, v in out):
                out.append((x, y))
            if sum(1 for u, v in out if math.hypot(u - cx_, v - cy_) < rr + 20) >= 3:
                break
    return out


OUTCROPS = outcrop_spots()


def water_bed(A, E, bed, shallows):
    shallow = np.exp(-np.clip(-water, 0, None) / 24)
    b = ramp(shallow, [(0, bed), (1, shallows)])
    shade(b, 0.85 + 0.25 * fbm(22, 50, 2))
    lay(A, b, in_water)


# MARK: Land paintings. Each returns albedo A and emission E.

def paint_vale():
    A = ramp(broad + (grain - 0.5) * 0.25, [(0.2, 0x95A35E), (0.5, 0x7A954F), (0.8, 0x5F8045)])
    # Patchwork fields: big cells, each a meadow, a mown hay field with stripes, or clover.
    fv, fd, fe = voronoi(250, 60, 0.75)
    angle = fv * math.pi
    u = (X * np.cos(angle) + Y * np.sin(angle)) / 11
    rows = np.abs(u - np.floor(u) - 0.5) * 2
    hay = (fv > 0.62)
    mown = (fv < 0.3)
    field = smooth(HALF + 34, HALF + 60, road) * (water > 18) * smooth(8, 30, edge)
    lay(A, hexf(0xB8B068), field * hay * (0.45 + 0.18 * rows))
    lay(A, hexf(0x6D8C47), field * mown * (rows > 0.5) * 0.22)
    lay(A, hexf(0xA3B067), field * mown * (rows <= 0.5) * 0.14)
    clover = (fv >= 0.3) & (fv < 0.4)
    plough = (fv >= 0.4) & (fv < 0.48)
    lay(A, hexf(0x8E7B56), field * plough * (0.3 + 0.25 * rows))
    lay(A, hexf(0x5D7E43), field * clover * 0.3)
    # An old furrow where two fields meet.
    lay(A, hexf(0x5A6E3C), field * smooth(3.0, 0.5, fe) * 0.35)
    # Low-poly facets and fine grass mottling.
    shade(A, 0.95 + cell_v * 0.08)
    shade(A, 0.92 + grain * 0.14)
    blades(A, 0.16, 66)
    rise_paint(A, hexf(0xA4B068), hexf(0xD8DC9A), hexf(0x62803F), 0x9A9586)
    # Verge: lusher grass, a packed earth edge.
    lay(A, hexf(0x6A8A45), verge * 0.4)
    lay(A, hexf(0xA48A62), smooth(HALF + 9, HALF + 1, road) * smooth(HALF - 3, HALF + 1, road) * 0.6)
    # Damp bank and pebbles at the river.
    bank = smooth(14, 2, water) * (water > -1)
    lay(A, hexf(0x6B6A45), bank * 0.55)
    dots(A, bank * (water > 0), 600, 1.6, [0xA7A08F, 0x8F887A, 0xC2BBA8], 61)
    # Wildflowers: thin across buildable fields, thicker on verges and edges.
    fl = (1 - on_lane) * (water > 3) * (0.04 + 0.9 * verge + 0.8 * smooth(40, 10, edge))
    dots(A, fl, 1500, 1.3, [0xEDE2B0, 0xE3B3C2, 0xF0CF62, 0xC9BCE6], 62, alpha=0.85)
    # Footpaths worn through the grass between the farm, the orchard, the mill and the roads.
    worn = np.zeros(X.shape, np.float32)
    for line in ([(985, 905), (920, 908), (862, 918), (835, 918)], [(95, 885), (170, 902), (240, 922), (262, 930)],
                 [(1048, 582), (900, 588), (760, 602), (598, 604)], [(160, 1312), (300, 1290), (430, 1262), (480, 1250)],
                 [(1005, 1080), (1002, 1000), (995, 935)]):
        d = np.full(X.shape, 1e9, np.float32)
        for (ax, ay), (bx, by) in zip(line, line[1:]):
            d = np.minimum(d, seg_dist(X, Y, ax, ay, bx, by))
        worn = np.maximum(worn, smooth(7, 2.5, d))
    worn *= smooth(0.25, 0.5, fbm(14, 65, 2)) * (water > 2)
    gx0, gy0 = 985, 925  # the farm's kitchen garden
    plot = smooth(2, -1, np.maximum(np.abs(X - gx0) - 26, np.abs(Y - gy0) - 14))
    lay(A, hexf(0x6B5338), plot * 0.85)
    lay(A, hexf(0x5E8A3A), plot * smooth(0.55, 0.75, np.abs(np.sin((Y - gy0) * 0.7))) * smooth(0.3, 0.6, grain))
    lay(A, hexf(0xB4A877), worn * 0.45)
    lane_surface(A, 0xD6BE92, 0xC5AA7E, 0xA88E66, 63)
    dots(A, on_lane * (water > 1) * (across > 0.3), 900, 1.2, [0xB49A72, 0xE2D0AA], 64)
    E = np.zeros_like(A)
    water_bed(A, E, 0x2A4B4E, 0x6F9A86)
    return A, E


def paint_abbey():
    A = ramp(broad + (grain - 0.5) * 0.3, [(0.2, 0xA89458), (0.5, 0x8F844C), (0.85, 0x6E6D40)])
    shade(A, 0.95 + cell_v * 0.08)
    shade(A, 0.9 + grain * 0.16)
    E = np.zeros_like(A)
    # Ash drifts.
    ash = smooth(0.56, 0.7, fbm(140, 70, 3))
    lay(A, hexf(0x8A847A), ash * 0.5)
    singed = smooth(0.6, 0.72, fbm(90, 69, 3)) * (1 - ash)
    lay(A, hexf(0x5E4A32), singed * 0.45)
    # The nave: a flagged floor inside the cloister loop, broken up, ash-stained and grassed over,
    # most intact near the walls and the chancel dais, ragged where it meets the meadow.
    nx0, nx1, ny0, ny1 = 392, 694, 292, 640
    box_d = np.maximum(np.maximum(nx0 - X, X - nx1), np.maximum(ny0 - Y, Y - ny1))  # <0 inside
    ragged = (fbm(40, 71, 3) - 0.5) * 60
    keep = smooth(8, -18, box_d + ragged) * smooth(0.28, 0.42, fbm(28, 79, 2) + 0.25 * smooth(30, -10, rise))
    row = np.floor((Y - ny0) / 26)
    shift = (row % 2) * 17
    col = np.floor((X - nx0 + shift) / 34)
    ju = (X - nx0 + shift) - col * 34
    jv = (Y - ny0) - row * 26
    joint = np.minimum(np.minimum(ju, 34 - ju), np.minimum(jv, 26 - jv))
    tone = (np.sin(col * 12.9898 + row * 78.233) * 43758.5453) % 1.0
    flag = ramp(tone, [(0, 0x9C9482), (0.5, 0xADA38E), (1, 0x908774)])
    shade(flag, 0.92 + grain * 0.12)
    lay(flag, hexf(0x5E5A44), smooth(1.8, 0.4, joint))  # grass in the joints
    missing = (tone > 0.86) | (keep < 0.5)
    lay(A, flag, keep * (tone <= 0.86) * (1 - on_lane))
    lay(A, hexf(0x5A4A3A), smooth(8, -18, box_d + ragged) * (tone > 0.86) * 0.5 * (1 - on_lane))
    soot = smooth(0.45, 0.75, fbm(60, 72, 3)) * keep
    lay(A, hexf(0x37302C), soot * 0.6)
    # Scorched ground around the fissures, cracked, with dying embers.
    burn = smooth(95, 0, chasm + (fbm(30, 74, 2) - 0.5) * 40) * (chasm > 0)
    lay(A, hexf(0x3A2E2A), burn ** 1.2 * 0.85)
    lay(A, hexf(0x6E3A22), smooth(10, 0, chasm) * (chasm > 0) * 0.5)  # baked red rim
    cv_, cd_, cracks = voronoi(34, 73)
    crack = smooth(1.3, 0.3, cracks) * smooth(26, 6, chasm) * (chasm > 0) * (cv_ > 0.45)
    lay(A, hexf(0x2A1A16), crack)
    E += hexf(0xFF5A18) * (crack * smooth(22, 4, chasm) * 0.9)[..., None]
    dots(A, burn * (chasm > 0) * 0.6, 160, 1.0, [0xFFB060, 0xFF7A30], 74, E, hexf(0xFF8A3A) * 1.4)
    blades(A, 0.18, 67)
    rise_paint(A, hexf(0xAE9E62), hexf(0xE2D29A), hexf(0x7A6E40), 0x8A8070)
    # Fallen leaves everywhere, drifts under trees and along edges.
    trees = np.zeros(X.shape, np.float32)
    for kind, x, y, r in L["obstacles"]:
        if kind == "tree":
            trees = np.maximum(trees, smooth(r + 70, r * 0.4, np.hypot(X - x, Y - y)))
    leaves = (1 - on_lane * 0.75) * (0.1 + 0.7 * trees + 0.5 * smooth(40, 8, edge) + 0.3 * verge) * (1 - keep * 0.7)
    dots(A, leaves, 5200, 1.7, [0xC2602E, 0xD9913C, 0x9A3E24, 0xE2B04A, 0x7A4A2A], 75)
    lay(A, hexf(0x8E8256), verge * 0.3)
    lay(A, hexf(0x9C907C), smooth(HALF + 8, HALF + 1, road) * smooth(HALF - 3, HALF + 1, road) * 0.55)
    # The pilgrims' road: big worn flags, faint joints.
    lane_surface(A, 0xC9BDA6, 0xB8AC96, 0x9C907C, 76)
    lv, ld, le = voronoi(42, 77, 0.6)
    lay(A, hexf(0x8F8676), on_lane * smooth(1.4, 0.3, le) * 0.2)
    shade(A, 1 - on_lane * (lv - 0.5) * 0.05)
    water_bed(A, E, 0x3D5558, 0x8EA393)
    # The chasm floor: dark rock with molten seams (the walls glow from depth in the shader).
    cv, cd, ce = voronoi(22, 78)
    lay(A, hexf(0x1C1210), in_chasm)
    floor_ = smooth(-14, -24, chasm)
    E += hexf(0xFF5A18) * (smooth(1.6, 0.2, ce) * floor_ * (0.6 + 1.4 * cv))[..., None]
    E += hexf(0x8A2208) * (floor_ * 0.12)[..., None]
    return A, E


def paint_vault():
    # Cave floor: broad cold stone plates, moss in the hollows, damp near water.
    A = ramp(broad + (grain - 0.5) * 0.3, [(0.2, 0x58626C), (0.55, 0x4B555F), (0.85, 0x3E4952)])
    E = np.zeros_like(A)
    pv, pd, pe = voronoi(78, 90, 0.8)
    shade(A, 0.93 + pv * 0.12)
    lay(A, hexf(0x2B323A), smooth(1.6, 0.3, pe) * 0.3 * (1 - on_lane))
    shade(A, 0.92 + grain * 0.14)
    moss = smooth(0.52, 0.7, fbm(120, 91, 3) + 0.25 * smooth(60, 0, water) + 0.2 * smooth(70, 10, edge))
    lay(A, hexf(0x3D6656), moss * 0.6 * (1 - on_lane))
    lay(A, hexf(0x55825F), moss * smooth(0.55, 0.8, grain) * 0.35 * (1 - on_lane))
    # Crystal veins: straight seams along some plate edges, bright near the walls and crystals,
    # barely there on open ground.
    near = np.zeros(X.shape, np.float32)
    for kind, x, y, r in L["obstacles"]:
        if kind == "crystal":
            near = np.maximum(near, smooth(r + 130, r, np.hypot(X - x, Y - y)))
    near = np.maximum(near, smooth(90, 20, edge))
    vv, vd, ve = voronoi(60, 92, 0.95)
    vein = smooth(1.1, 0.2, ve) * (vv > 0.74) * near * (1 - on_lane) * (water > 2)
    lay(A, hexf(0x7FD8D0), vein * 0.6)
    E += hexf(0x5FE0D4) * (vein * 0.7)[..., None]
    blades(A, 0.1, 68)
    rise_paint(A, hexf(0x5C6A66), hexf(0x9FB7B0), hexf(0x3A4A4A), 0x5E6672)
    # The rises are moss-carpeted rock shelves: a soft green top reads as high ground in the dark.
    carpet = on_rise * smooth(0.22, 0.4, fbm(30, 93, 2) + 0.3 * smooth(-30, -5, rise))
    lay(A, hexf(0x4E7C5E), carpet * 0.75)
    lay(A, hexf(0x6E9C70), carpet * smooth(0.6, 0.8, grain) * 0.4)
    # A few spores on verges and edges.
    dots(A, (1 - on_lane) * (verge * 0.3 + smooth(50, 10, edge) * 0.6) * (water > 2), 260, 1.1,
         [0x8FE3D6, 0xB9A6E0], 94, E, hexf(0x6FE0D2) * 1.0)
    lay(A, hexf(0x414B55), verge * 0.3)
    # The trodden path: pale violet-grey stone, slabs worn smooth.
    lane_surface(A, 0x9896A6, 0x8A8898, 0x727083, 95)
    lv, ld, le = voronoi(48, 96, 0.5)
    lay(A, hexf(0x67657A), on_lane * smooth(1.3, 0.3, le) * 0.18)
    # Rimstone: pale calcite terraces rippling out from the pools, flat and faint.
    ripple = smooth(0.82, 0.97, np.abs(np.sin(np.clip(water, 0, None) * 0.42 + (fbm(24, 98, 2) - 0.5) * 5)))
    rim = ripple * smooth(46, 6, water) * (water > 3) * (1 - on_lane) * smooth(0.3, 0.5, fbm(36, 99, 2))
    lay(A, hexf(0x9AA8A6), rim * 0.4)
    # Glowing pools: dark depths, luminous shallows and a ring of glowing algae at the shore.
    water_bed(A, E, 0x041A1E, 0x1C6E6A)
    shallow = np.exp(-np.clip(-water, 0, None) / 30)
    E += hexf(0x2FC8BE) * (in_water * (0.05 + 0.45 * shallow ** 2))[..., None]
    algae = smooth(7, 0, np.abs(water + 2)) * (1 - on_lane) * smooth(0.3, 0.55, fbm(20, 97, 2))
    lay(A, hexf(0x5FBFA8), algae * 0.5)
    E += hexf(0x4FE0C0) * (algae * 0.3)[..., None]
    # The walls: the floor darkens into the cave's rim.
    shade(A, 0.3 + 0.7 * smooth(0, 80, edge))
    return A, E


# MARK: Ground mesh and material.

def upload(name, A, linear=False, alpha=None):
    a = A if linear else np.where(A <= 0.04045, A / 12.92, ((np.clip(A, 0, None) + 0.055) / 1.055) ** 2.4)
    img = bpy.data.images.new(name, WB, H, alpha=True, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    img.alpha_mode = "CHANNEL_PACKED"
    alpha = np.ones(a.shape[:2], np.float32) if alpha is None else alpha
    rgba = np.dstack([a, alpha])[::-1].astype(np.float32)
    img.pixels.foreach_set(rgba.ravel())
    img.pack()
    return img


def bilinear(field, x, y):
    x = np.clip(x - 0.5 + BLEED, 0, WB - 1.001)
    y = np.clip(y - 0.5, 0, H - 1.001)
    i, j = np.floor(y).astype(int), np.floor(x).astype(int)
    ty, tx = y - i, x - j
    a, b = field[i, j], field[i, j + 1]
    c, d = field[i + 1, j], field[i + 1, j + 1]
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty


def ground(albedo, glow):
    step = 5.0
    xs = np.arange(-30 - BLEED, W + BLEED + 31, step)
    ys = np.arange(-30, H + 31, step)
    MX, MY = np.meshgrid(xs, ys)
    jit = np.random.default_rng(9)
    MX = MX + jit.uniform(-1.2, 1.2, MX.shape)
    MY = MY + jit.uniform(-1.2, 1.2, MY.shape)
    li = bilinear(lift, MX, MY)
    de = bilinear(depth, MX, MY)
    ny, nx = MX.shape
    verts = np.dstack([MX / 100, (H - MY) / 100 / C - li * T, li + de]).reshape(-1, 3)
    faces = []
    for r in range(ny - 1):
        for c in range(nx - 1):
            a, b, d, e = r * nx + c, r * nx + c + 1, (r + 1) * nx + c, (r + 1) * nx + c + 1
            faces += [(a, d, b), (b, d, e)] if (r + c) % 2 else [(a, d, e), (a, e, b)]
    me = bpy.data.meshes.new("ground")
    me.from_pydata(verts.tolist(), [], faces)
    uv = me.uv_layers.new(name="map")
    loops = np.zeros(len(me.loops) * 2, np.float32)
    vi = np.zeros(len(me.loops), np.int64)
    me.loops.foreach_get("vertex_index", vi)
    flat_x, flat_y = MX.ravel()[vi], MY.ravel()[vi]
    loops[0::2] = (flat_x + BLEED) / WB
    loops[1::2] = 1 - flat_y / H
    uv.data.foreach_set("uv", loops)
    ob = bpy.data.objects.new("ground", me)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(ground_material(albedo, glow))
    return ob


def ground_material(albedo, glow):
    m = bpy.data.materials.new("ground")
    m.use_nodes = True
    N, Lk = m.node_tree.nodes, m.node_tree.links
    p = N["Principled BSDF"]
    p.inputs["Roughness"].default_value = 0.92
    uvn = N.new("ShaderNodeUVMap")
    uvn.uv_map = "map"

    def tex(img, out="Color"):
        t = N.new("ShaderNodeTexImage")
        t.image = img
        t.extension = "EXTEND"
        t.interpolation = "Linear"
        Lk.new(uvn.outputs["UV"], t.inputs["Vector"])
        return t.outputs[out]

    base = tex(albedo)
    rocky = tex(albedo, "Alpha")
    # Steep faces (chasm walls, river banks) show the land's rock.
    geo = N.new("ShaderNodeNewGeometry")
    nz = N.new("ShaderNodeSeparateXYZ")
    Lk.new(geo.outputs["Normal"], nz.inputs[0])
    steep = N.new("ShaderNodeMapRange")
    steep.inputs["From Min"].default_value = 0.62
    steep.inputs["From Max"].default_value = 0.4
    Lk.new(nz.outputs["Z"], steep.inputs["Value"])
    rock = N.new("ShaderNodeRGB")
    rock.outputs[0].default_value = rgb(LOOK["cliff"])
    strata = N.new("ShaderNodeTexWave")
    strata.wave_type = "BANDS"
    strata.bands_direction = "Z"
    strata.inputs["Scale"].default_value = 3.0
    strata.inputs["Distortion"].default_value = 4.0
    Lk.new(geo.outputs["Position"], strata.inputs["Vector"])
    band = N.new("ShaderNodeMapRange")
    band.inputs["To Min"].default_value = 0.75
    band.inputs["To Max"].default_value = 1.15
    Lk.new(strata.outputs["Fac"], band.inputs["Value"])
    rk = N.new("ShaderNodeMix"); rk.data_type = "RGBA"; rk.blend_type = "MULTIPLY"
    rk.inputs["Factor"].default_value = 1.0
    Lk.new(rock.outputs[0], rk.inputs["A"])
    Lk.new(band.outputs["Result"], rk.inputs["B"])
    gate = N.new("ShaderNodeMath"); gate.operation = "MULTIPLY"
    Lk.new(steep.outputs["Result"], gate.inputs[0])
    Lk.new(rocky, gate.inputs[1])
    mix = N.new("ShaderNodeMix"); mix.data_type = "RGBA"
    Lk.new(gate.outputs[0], mix.inputs["Factor"])
    Lk.new(base, mix.inputs["A"])
    Lk.new(rk.outputs["Result"], mix.inputs["B"])
    Lk.new(mix.outputs["Result"], p.inputs["Base Color"])
    # Glow: the painted emission, plus the chasm walls heating up with depth.
    pos = N.new("ShaderNodeSeparateXYZ")
    Lk.new(geo.outputs["Position"], pos.inputs[0])
    deep = N.new("ShaderNodeMapRange")
    deep.inputs["From Min"].default_value = -0.95
    deep.inputs["From Max"].default_value = -1.3
    Lk.new(pos.outputs["Z"], deep.inputs["Value"])
    hot = N.new("ShaderNodeMix"); hot.data_type = "RGBA"
    hot.inputs["A"].default_value = (0, 0, 0, 1)
    hot.inputs["B"].default_value = tuple(c * 0.25 for c in rgb(0xE8501A)[:3]) + (1,)
    Lk.new(deep.outputs["Result"], hot.inputs["Factor"])
    add = N.new("ShaderNodeMix"); add.data_type = "RGBA"; add.blend_type = "ADD"
    add.inputs["Factor"].default_value = 1.0
    Lk.new(tex(glow), add.inputs["A"])
    Lk.new(hot.outputs["Result"], add.inputs["B"])
    Lk.new(add.outputs["Result"], p.inputs["Emission Color"])
    p.inputs["Emission Strength"].default_value = 1.0
    return m


# MARK: Water: a refracting, faintly rippled surface, foam at the shore.

def water_surface():
    for k, pts in enumerate(WATER):
        bm = bmesh.new()
        verts = [bm.verts.new(wp(x, y, -0.035)) for x, y in pts]
        f = bm.faces.new(verts)
        bmesh.ops.triangulate(bm, faces=[f])
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=6, use_grid_fill=True)
        bmesh.ops.triangulate(bm, faces=bm.faces[:])
        for v in bm.verts:
            v.co.z += rnd.uniform(-0.005, 0.005)
        me = bpy.data.meshes.new(f"water{k}")
        bm.to_mesh(me)
        ob = bpy.data.objects.new(f"water{k}", me)
        bpy.context.collection.objects.link(ob)
        m = bpy.data.materials.get("water")
        if m is None:
            m = bpy.data.materials.new("water")
            m.use_nodes = True
            p = m.node_tree.nodes["Principled BSDF"]
            p.inputs["Base Color"].default_value = rgb(LOOK["glass"])
            p.inputs["Roughness"].default_value = 0.05
            p.inputs["IOR"].default_value = 1.33
            p.inputs["Transmission Weight"].default_value = 0.9
            p.inputs["Coat Weight"].default_value = 0.25
        ob.data.materials.append(m)
        foam = colour("foam", 0xE8F2EE, "cloth")
        n = len(pts) if LAND != "vault" else 0
        for i in range(n):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
            length = math.hypot(bx - ax, by - ay)
            steps = max(1, int(length / 16))
            for s in range(steps):
                if rnd.random() < 0.55:
                    continue
                t = (s + rnd.random() * 0.5) / steps
                x, y = ax + (bx - ax) * t, ay + (by - ay) * t
                if not (1 < x < W - 1 and 1 < y < H - 1) or sample(road, x, y) < HALF + 4:
                    continue
                sphere(rnd.uniform(0.018, 0.035), wp(x, y, -0.03), foam, sub=1, scale=(1.8, 1.0, 0.1))


# MARK: Shared builders.

def gatehouse(x, y, stone_hex, roof_hex, banner_hex):
    q = G(x, y)
    stone = colour("gatestone", stone_hex, "masonry")
    roof = colour("gateroof", roof_hex, "shingle")
    banner = colour("gatebanner", banner_hex, "cloth")
    span = (HALF + 34) / 100
    for side in (-1, 1):
        bx = q[0] + side * span
        box(0.62, 0.62, 1.15, (bx, q[1], q[2]), stone, bevel=0.03)
        box(0.7, 0.7, 0.08, (bx, q[1], q[2] + 1.15), stone)
        for mx in (-0.24, 0.0, 0.24):
            for my in (-0.24, 0.24):
                box(0.13, 0.13, 0.13, (bx + mx, q[1] + my, q[2] + 1.2), stone, bevel=0.01)
        cone(0.5, 0.55, (bx, q[1], q[2] + 1.23), roof, n=4)
        box(0.1, 0.04, 0.2, (bx, q[1] - 0.32, q[2] + 0.75), "iron_dark", bevel=0.005)
        kit.lantern((bx - side * 0.36, q[1] - 0.3, q[2] + 0.55), scale=0.9)
        light((bx - side * 0.36, q[1] - 0.4, q[2] + 0.65), 0xFFB060, 3.0, 0.05)
    box(span * 2 - 0.4, 0.5, 0.28, (q[0], q[1], q[2] + 0.85), stone)
    for k in range(5):
        box(0.1, 0.06, 0.1, (q[0] - 0.4 + k * 0.2, q[1] - 0.25, q[2] + 1.13), stone, bevel=0.01)
    for k in range(6):
        beam((q[0] - 0.5 + k * 0.2, q[1] - 0.05, q[2] + 0.85), (q[0] - 0.5 + k * 0.2, q[1] - 0.05, q[2] + 0.55),
             0.035, material="iron_dark")
    kit.banner((q[0], q[1] - 0.27, q[2] + 0.82), w=0.36, h=0.5, cloth=banner, trim="gold", emblem="gold")


def gatehouses(*look):
    done = []
    for x, y in L["gatehouses"]:
        if any(math.hypot(x - u, y - v) < 40 for u, v in done):
            continue
        done.append((x, y))
        gatehouse(x, y, *look)


def lane_walk(step, offset):
    """Runs of points beside every lane at `offset` from its centre, one list per lane side, skipping
    stretches another lane already covers: [[(x, y, angle), ...], ...]."""
    seen, out = [], []
    for path in L["paths"]:
        for side in (-1, 1):
            cur, acc = [], 0.0
            for a, b in zip(path, path[1:]):
                seg = math.hypot(b[0] - a[0], b[1] - a[1])
                ang = math.atan2(b[1] - a[1], b[0] - a[0])
                t = acc
                while t < seg:
                    x, y = a[0] + (b[0] - a[0]) * t / seg, a[1] + (b[1] - a[1]) * t / seg
                    px, py = x - math.sin(ang) * offset * side, y + math.cos(ang) * offset * side
                    if all(math.hypot(px - u, py - v) > step * 0.6 for u, v in seen):
                        cur.append((px, py, ang))
                        seen.append((px, py))
                    elif len(cur):
                        out.append(cur)
                        cur = []
                    t += step
                acc = t - seg
            if cur:
                out.append(cur)
    return out


def lane_points(step, offset):
    return [p for run in lane_walk(step, offset) for p in run]


def runs(step, offset, ok):
    """Continuous stretches of lane-side points where ok(x, y) holds."""
    groups = []
    for run in lane_walk(step, offset):
        cur = []
        for x, y, ang in run:
            if ok(x, y) and (not cur or math.hypot(x - cur[-1][0], y - cur[-1][1]) < step * 1.6):
                cur.append((x, y))
            else:
                if len(cur) > 1:
                    groups.append(cur)
                cur = [(x, y)] if ok(x, y) else []
        if len(cur) > 1:
            groups.append(cur)
    return groups


def edge_points(inset, step, jitter=0.0):
    """Points around the map border, `inset` points in."""
    pts = []
    for x in np.arange(step / 2, W, step):
        pts += [(x + rnd.uniform(-jitter, jitter), inset + rnd.uniform(-jitter, jitter)),
                (x + rnd.uniform(-jitter, jitter), H - inset + rnd.uniform(-jitter, jitter))]
    for y in np.arange(step / 2, H, step):
        pts += [(inset + rnd.uniform(-jitter, jitter), y + rnd.uniform(-jitter, jitter)),
                (W - inset + rnd.uniform(-jitter, jitter), y + rnd.uniform(-jitter, jitter))]
    return pts


def clustered(x, y, r, n, ok, tries=40):
    """Up to n points scattered in a disc of radius r that satisfy ok."""
    out = []
    for _ in range(tries):
        if len(out) >= n:
            break
        a, d = rnd.uniform(0, 2 * math.pi), r * math.sqrt(rnd.random())
        px, py = x + math.cos(a) * d, y + math.sin(a) * d * 0.9
        if ok(px, py) and all(math.hypot(px - u, py - v) > r * 0.32 for u, v in out):
            out.append((px, py))
    return out


# MARK: Thornvale: farmland in a green valley, a river, a mill, orchards and hedgerows.

def dress_vale():
    leaf = [colour("v_leaf0", 0x4A6E3A), colour("v_leaf1", 0x3E6136), colour("v_leaf2", 0x587C41)]
    leaf_top = colour("v_leaf3", 0x7A9E4E)
    pine = [colour("v_pine0", 0x35563A), colour("v_pine1", 0x2E4D35)]
    trunk = colour("v_trunk", 0x5E4632, "grain")
    hedge_t = [colour("v_hedge0", 0x3F6236), colour("v_hedge1", 0x4B7040), colour("v_hedge2", 0x56793F)]
    may = colour("v_may", 0xF4F0DE, "cloth")
    wood = colour("v_fence", 0x8A7356, "grain")
    hay = colour("v_hay", 0xD2B26A, "shingle")
    stone = colour("v_stone", 0xA7A192, "organic")
    mossm = colour("v_moss", 0x5E7F3A)
    wall = colour("v_wall", 0xE6DDC6, "cloth")
    thatch = colour("v_thatch", 0xC29A58, "organic")
    apple = colour("v_apple", 0xC8402E, "cloth")
    fruit_leaf = [colour("v_fleaf0", 0x5E8A3E), colour("v_fleaf1", 0x6E9846)]
    blade = [colour("v_blade0", 0x6E9446), colour("v_blade1", 0x587C41)]
    bloom = [colour("v_bloom0", 0xF2E8B8, "cloth"), colour("v_bloom1", 0xE8A9C0, "cloth"),
             colour("v_bloom2", 0xF5D35E, "cloth")]
    stalk = colour("v_reed", 0x7E8C4A)
    cattail = colour("v_cattail", 0x6A4A30, "cloth")
    pad = colour("v_pad", 0x4E7E3E)

    def tree(x, y, r):
        q = G(x, y)
        if rnd.random() < 0.3:
            P.conifer(q, r / 55, pine, trunk)
        else:
            P.oak(q, r / 58, leaf, trunk, top=leaf_top)

    special = {(1020, 860): "farm", (60, 870): "orchard", (40, 1060): "orchard", (130, 1330): "hay",
               (300, 1390): "hay", (1040, 1070): "well"}
    for kind, x, y, r in L["obstacles"]:
        role = special.get((round(x), round(y)))
        if kind == "tree" and role is None:
            tree(x, y, r)
            for px, py in clustered(x, y, r * 0.75, 2, lambda a, b: tall_ok(a, b, 14)):
                tree(px, py, r * rnd.uniform(0.5, 0.7))
            for px, py in clustered(x, y, r * 1.05, 3, lambda a, b: tall_ok(a, b, 8)):
                P.bush(G(px, py), 1.0, hedge_t, may if rnd.random() < 0.4 else None)
        elif kind == "rock":
            # Field-clearance stones: a boulder, a heap of smaller ones, flowers in the lee.
            q = G(x, y)
            P.boulder(q, r / 150, stone, mossm)
            for k in range(5):
                a = k * 1.3
                P.boulder(G(x + math.cos(a) * r * 0.55, y + math.sin(a) * r * 0.4), r / 420 * rnd.uniform(0.7, 1.2), stone)
            P.flowers(G(x + r * 0.5, y + r * 0.3), 1.0, bloom, blade[1])
        elif kind == "column":
            # A wayside shrine on the grove: a carved standing stone, a lamp and offerings.
            q = G(x, y)
            box(0.22, 0.18, 0.06, q, "stone_dark", bevel=0.01)
            box(0.12, 0.09, 0.42, off(q, 0, 0, 0.06), "stone", bevel=0.015, taper=0.8)
            cone(0.1, 0.07, off(q, 0, 0, 0.48), "stone_dark", n=4)
            box(0.05, 0.01, 0.05, off(q, 0, -0.046, 0.3), "rune", bevel=0)
            kit.lantern(off(q, 0.11, -0.08, 0.0), scale=0.55)
            P.flowers(off(q, -0.1, -0.1), 1.0, bloom, blade[1], 7)
        elif role == "farm":
            # The farmstead: a thatched cottage with its haystack, cart and woodpile.
            P.cottage(G(x + 5, y + 18), 1.0, wall, thatch, colour("v_beam", 0x5B4330, "grain"))
            P.haystack(G(x - 58, y + 26), 1.0, hay)
            P.woodpile(G(x + 52, y + 40), trunk)
            P.cart(G(x - 30, y + 58), 0.3, wood, hay)
            P.oak(G(x + 40, y - 50), 0.8, leaf, trunk, top=leaf_top)
            P.fence(G(x - 85, y + 70), G(x - 85, y - 20), wood)
            P.washing(G(x - 20, y - 42), G(x + 30, y - 46), ["ivory", "cloth_blue", "cloth_red", "ivory"])
            wool, face = colour("v_wool", 0xF0ECE0), colour("v_face", 0x2E2A2A)
            for dx, dy in ((-40, -45), (-62, -20), (-20, -62)):
                if tall_ok(x + dx, y + dy, 4):
                    P.sheep(G(x + dx, y + dy), rnd.uniform(0, 6.28), wool, face)
        elif role == "orchard":
            for px in (x - 22, x + 10, x + 42):
                for py in (y - 40, y - 5, y + 30):
                    if tall_ok(px, py, 22):
                        P.fruit_tree(G(px + rnd.uniform(-3, 3), py + rnd.uniform(-3, 3)), 0.95, fruit_leaf[0],
                                     fruit_leaf[1], trunk, apple)
            if role == "orchard" and y > 1000:
                for k in range(3):
                    P.skep(G(x + 50 + k * 12, y + 45), hay)
        elif role == "hay":
            P.haystack(G(x, y), 1.1, hay)
            for k, (dx, dy) in enumerate(((-45, 25), (40, 20), (5, 48))):
                if tall_ok(x + dx, y + dy, 8):
                    P.bale(G(x + dx, y + dy), k * 0.7, hay)
            if y < 1350:
                P.scarecrow(G(x + 48, y - 30), colour("v_coat", 0x5B6E8A, "cloth"), colour("v_hat", 0x6B5434, "cloth"), hay)
        elif role == "well":
            P.oak(G(x + 5, y - 10), r / 60, leaf, trunk, top=leaf_top)
            P.well(G(x - 30, y + 38), stone, colour("v_wellroof", 0x6E4E36, "shingle"), wood)
    # Hedgerows along the edges, broken where the lanes and river pass.
    def hedge_ok(x, y):
        return (sample(road, min(max(x, 0), W - 1), min(max(y, 0), H - 1)) > HALF + 22
                and sample(water, min(max(x, 0), W - 1), min(max(y, 0), H - 1)) > 10
                and room(x, y) > 16 and all(math.hypot(x - u, y - v) > 150 for u, v in L["gatehouses"])
                and not (x > W - 40 and 470 < y < 780))  # the mill
    for x0, y0, x1, y1 in ((12, 0, 12, H), (W - 12, 0, W - 12, H), (0, 10, W, 10), (0, H - 10, W, H - 10)):
        n = int(math.hypot(x1 - x0, y1 - y0) / 9)
        cur, h = [], 0.13
        for k in range(n + 1):
            x, y = x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n
            good = hedge_ok(x, y) and rnd.random() > 0.015  # now and then a gap
            if good:
                cur.append(G(x, y))
            if (not good or len(cur) > 14) and cur:
                if len(cur) > 2:
                    P.hedge(cur, hedge_t, h, may)
                cur, h = ([G(x, y)] if good else []), rnd.uniform(0.11, 0.16)
                if good and rnd.random() < 0.25 and tall_ok(x, y, 12):
                    tree(x, y, rnd.uniform(28, 38))  # a hedgerow tree
        if len(cur) > 2:
            P.hedge(cur, hedge_t, h, may)
    # Post-and-rail fences beside the lanes, with gaps for field gates.
    for run in runs(26, HALF + 15, lambda x, y: low_ok(x, y) and sample(road, x, y) > HALF + 11 and sample(water, x, y) > 12
                    and all(math.hypot(x - u, y - v) > 150 for u, v in L["gatehouses"])):
        k = 0
        while k < len(run) - 1:
            n = rnd.randint(3, 7)
            seg = run[k:k + n + 1]
            if len(seg) > 1:
                for a, b in zip(seg, seg[1:]):
                    P.fence(G(*a), G(*b), wood)
            k += n + 1  # one gap per stretch
    # Tufts and flowers on the verges.
    for x, y, a_ in lane_points(19, HALF + 8):
        if rnd.random() < 0.45 and low_ok(x, y) and sample(water, x, y) > 6:
            (P.tuft if rnd.random() < 0.7 else lambda q, s, b0, b1: P.flowers(q, s, bloom, b1))(G(x, y), 1.0, blade[0], blade[1])
    # Reeds and lilies on the river.
    for pts in L["water"]:
        n = len(pts)
        for i in range(n):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
            steps = int(math.hypot(bx - ax, by - ay) / 16)
            for s_ in range(steps):
                t = (s_ + rnd.random()) / max(steps, 1)
                x, y = ax + (bx - ax) * t, ay + (by - ay) * t
                if 2 < x < W - 2 and sample(road, x, y) > HALF + 16 and rnd.random() < 0.55:
                    P.reeds(G(x, y + (3 if y > 660 else -3)), 0.8, stalk, cattail)
    r2 = np.random.default_rng(3)
    for k, (x, y) in enumerate(((150, 650), (166, 660), (140, 668), (180, 642))):
        P.duck(wp(x, y, -0.03), 3.0 + k * 0.3, colour("v_duck", 0x8A7356), colour("v_mallard", 0x2F6A4A))
    for _ in range(60):
        x, y = r2.uniform(0, W), r2.uniform(560, 760)
        if sample(water, x, y) < -12 and sample(road, x, y) > HALF + 24:
            P.lily(wp(x, y, -0.03), pad, bloom[0] if r2.random() < 0.5 else bloom[1])
    # The mill: its wheel turns in the river at the right edge, the millhouse beyond the frame.
    wheel = colour("v_wheel", 0x6E5236, "grain")
    P.millwheel(wp(1064, 655, 0.1), 0.26, wheel)
    q = G(1094, 560)
    box(0.62, 0.62, 0.5, off(q, 0.05, 0, -0.05), "stone", bevel=0.02)
    P.poly([(-0.36, 0), (0.36, 0), (0, 0.34)], 0.72, off(q, 0.05, 0, 0.45), thatch, rot=(0, 0, math.pi / 2), bevel=0.01)
    box(0.08, 0.015, 0.1, off(q, -0.12, -0.315, 0.15), "fire_core", bevel=0)
    box(0.1, 0.02, 0.2, off(q, -0.22, -0.315, -0.02), "timber_dark", bevel=0.004)
    beam(off(q, -0.3, -0.33, 0.0), G(1050, 600, 0.0), 0.03, material="timber")  # the sluice board
    for k in range(3):
        P.bale(G(1062 - k * 3, 520 + k * 14), 1.2, hay) if k < 2 else P.woodpile(G(1066, 545), trunk)
    # A rowing boat tied at the left bank.
    bq = wp(22, 655, -0.03)
    box(0.26, 0.11, 0.05, bq, colour("v_boat", 0x7A5A3E, "grain"), rot=(0, 0, 0.25), bevel=0.02, taper=1.2)
    beam(off(bq, 0, 0, 0.05), G(4, 610, 0.04), 0.008, material="cloth_red")
    # A signpost where the two roads meet.
    for cand in ((410, 470), (600, 445), (585, 420), (420, 495)):
        if low_ok(*cand):
            P.signpost(G(*cand), wood, (0.4, 2.6, -0.3))
            break
    bridge(wood)
    gatehouses(0xB2AC9F, 0x4F5868, 0x9C3A2E)


def bridge(wood):
    plank = colour("bridgeplank", 0x8A6A48, "grain")
    for path in L["paths"][:1]:
        run = [a for a in path if sample(water, *a) < 26]
        if len(run) < 2:
            continue
        (ax, ay), (bx, by) = run[0], run[-1]
        ang = math.atan2(-(by - ay) / C, bx - ax)
        length = math.hypot(bx - ax, by - ay)
        steps = int(length / 10)
        nx_, ny_ = -math.sin(ang), math.cos(ang)
        half = (HALF + 6) / 100
        for s_ in range(steps + 1):
            t = s_ / max(steps, 1)
            x, y = ax + (bx - ax) * t, ay + (by - ay) * t
            q = wp(x, y, 0.02)
            box(0.09, 2 * half * rnd.uniform(0.97, 1.03), 0.04, q, plank,
                rot=(0, 0, ang + rnd.uniform(-0.03, 0.03)), bevel=0.008)
            if s_ % 3 == 0:
                for side in (-1, 1):
                    cyl(0.03, 0.5, (q[0] + nx_ * side * half, q[1] + ny_ * side * half, -0.3), "timber_dark", n=6)
        for side in (-1, 1):
            a3, b3 = wp(ax, ay, 0.15), wp(bx, by, 0.15)
            beam((a3[0] + nx_ * side * half, a3[1] + ny_ * side * half, 0.15),
                 (b3[0] + nx_ * side * half, b3[1] + ny_ * side * half, 0.15), 0.035, material=wood)
        for end in ((ax, ay), (bx, by)):
            for side in (-1, 1):
                q = wp(*end, 0.0)
                box(0.12, 0.12, 0.08, (q[0] + nx_ * side * (half + 0.04), q[1] + ny_ * side * (half + 0.04), -0.02),
                    "stone", bevel=0.015)


# MARK: Cinder Abbey: the burnt abbey, its graves and braziers, ash and fallen leaves.

def dress_abbey():
    leaf = [colour("a_leaf0", 0xB4582E), colour("a_leaf1", 0xC98A3B), colour("a_leaf2", 0x8E3F27)]
    leaf_top = colour("a_leaf3", 0xE0A548)
    trunk = colour("a_trunk", 0x4F3A2C, "grain")
    burnt = colour("a_burnt", 0x2E2624, "grain")
    stone = colour("a_stone", 0xABA392, "masonry")
    sooty = colour("a_sooty", 0x6E665C, "masonry")
    grave_s = colour("a_grave", 0x9C978C, "organic")
    earth = colour("a_earth", 0x5A4636, "organic")
    iron = colour("a_iron", 0x2E2D36, "metal")
    coal = colour("a_coal", 0x3A1A12, "organic", glow=0xFF5A20, strength=2.0)
    rockm = colour("a_rock", 0x4A3E3A, "organic")
    ivy = colour("a_ivy", 0x8E4A2A)

    def tree(x, y, r):
        q = G(x, y)
        if sample(chasm, x, y) < 160 or rnd.random() < 0.2:
            P.dead_tree(q, r / 50, burnt)
        else:
            P.oak(q, r / 58, leaf, trunk, top=leaf_top)

    # The nave: four burnt wall corners framing the flagged floor. The south pair are the tall gables,
    # windows open to the sky; the north pair stay low so they never hide the road behind them.
    corners = {(425, 330): (1, 1), (660, 330): (-1, 1), (420, 590): (1, -1), (665, 590): (-1, -1)}
    leafy = [colour("a_ivy0", 0x9A3E24), colour("a_ivy1", 0xC2602E), colour("a_ivy2", 0x7A4A2A)]
    for kind, x, y, r in L["obstacles"]:
        if kind == "ruin" and (round(x), round(y)) in corners:
            sx, sy = corners[(round(x), round(y))]
            south = sy < 0
            cx_, cy_ = x - sx * 22, y + (24 if south else -12)  # the outer corner of the nave
            q = G(cx_, cy_)
            seed = int(x * 7 + y)
            P.abbey_wall(G(cx_ + sx * 38, cy_), 0.78, 1.05 if south else 0.5, stone, sooty, 0.0,
                         windows=2 if south else 1, broken=0.55, seed=seed)
            P.abbey_wall(G(cx_, cy_ - sy * 30), 0.6, 0.62 if south else 0.42, stone, sooty, math.pi / 2,
                         windows=0, broken=0.6, seed=seed + 1)
            box(0.2, 0.2, 1.15 if south else 0.6, off(q, 0, 0, 0), sooty, bevel=0.02, taper=0.8)  # corner buttress
            for k in range(3):
                beam(G(cx_ + sx * (14 + 16 * k), cy_ + sy * (18 + 6 * k), 0.02),
                     G(cx_ + sx * (40 + 14 * k), cy_ + sy * (40 + 10 * k), 0.12 + 0.12 * (k == 0)),
                     0.04, material=burnt)
            kit.rubble(G(cx_ + sx * 30, cy_ + sy * 26), 0.22, 12, seed=seed, material="stone_dark")
            P.leaves([G(cx_ + sx * 6, cy_ + 2, z) for z in (0.15, 0.32, 0.5, 0.7)][:4 if south else 2], leafy, 0.045)
        elif kind == "ruin":
            # A burnt chapel gable at the top of the road, graves in its lee.
            q = G(x, y)
            P.arch_wall(q, 0.7, 0.85, sooty, broken=0.2)
            box(0.12, 0.12, 0.5, off(q, -0.38, 0, 0), stone, bevel=0.015)
            kit.rubble(off(q, 0, -0.15, 0), 0.35, 8, seed=7)
            for k, (dx, dy) in enumerate(((-60, 40), (-25, 52), (20, 50), (58, 35))):
                if low_ok(x + dx, y + dy):
                    P.grave(G(x + dx, y + dy), grave_s, earth, k % 3)
        elif kind == "column":
            q = G(x, y)
            rr = r / 100
            if r > 20:
                # The abbey bell lies where it fell, its broken arch above.
                for side in (-1, 1):
                    box(0.13, 0.13, 0.75 if side < 0 else 0.45, off(q, side * 0.22, 0, 0), stone, bevel=0.015)
                P.bell(off(q, 0.05, -0.12, 0), 0.13, "bronze")
                beam(off(q, -0.3, 0.02, 0.72), off(q, 0.1, 0.06, 0.5), 0.05, material=burnt)
            else:
                cyl(rr * 1.25, 0.07, q, stone, n=8)
                hh = rnd.uniform(0.6, 0.85)
                cyl(rr * 0.8, hh, off(q, 0, 0, 0.07), stone, n=12, top=rr * 0.72)
                cone(rr * 0.75, 0.12, off(q, 0, 0, 0.07 + hh - 0.02), sooty, n=12, rot=(0.5, 0.2, 0))  # snapped top
                out = -1 if x < 543 else 1
                cyl(rr * 0.8, 0.22, G(x + out * 20, y + 14, rr * 0.8), stone, n=12, rot=(0, math.pi / 2, 0.4 * out))
                kit.rubble(q, rr * 1.6, 6, seed=int(x), material="stone_dark")
        elif kind == "tree":
            tree(x, y, r)
            for px, py in clustered(x, y, r * 0.75, 2, lambda a, b: tall_ok(a, b, 14)):
                tree(px, py, r * rnd.uniform(0.5, 0.7))
        elif kind == "rock":
            q = G(x, y)
            P.boulder(q, r / 140, rockm)
            for k in range(4):
                a = k * 1.6 + 0.4
                P.boulder(G(x + math.cos(a) * r * 0.6, y + math.sin(a) * r * 0.45), r / 400, rockm)
            kit.gem(0.03, 0.12, off(q, 0.05, -0.12, 0.02), "fire", n=4, rot=(0.4, 0.2, 0))
    # The graveyard between the two gates, its stones in loose rows, and a few by the chapel.
    for gy_ in np.arange(1352, 1446, 22):
        for gx_ in np.arange(412, 676, 24):
            x, y = gx_ + rnd.uniform(-5, 5) + (gy_ % 44) * 0.25, gy_ + rnd.uniform(-3, 3)
            if low_ok(x, y) and room(x, y) > 10 and sample(chasm, x, y) > 14 and rnd.random() < 0.75 \
                    and math.hypot(x - 543, y - 1420) > 26:
                P.grave(G(x, y), grave_s, earth, rnd.choice((0, 0, 1, 1, 2)), rot=rnd.uniform(-0.12, 0.12))
    for x, y in ((150, 40), (205, 28), (110, 160), (1050, 300), (985, 330)):
        if low_ok(x, y) and room(x, y) > 6:
            P.grave(G(x, y), grave_s, earth, rnd.choice((0, 1)))
    # Braziers mark the abbey door, the crossing and each gate, always on blocked ground.
    pts = lane_points(10, HALF + 16)
    for ax_, ay_, n in ((543, 300, 2), (543, 770, 2), (L["gatehouses"][0][0], L["gatehouses"][0][1] - 120, 2),
                        (L["gatehouses"][1][0], L["gatehouses"][1][1] - 120, 2)):
        near = sorted((math.hypot(x - ax_, y - ay_), x, y) for x, y, a_ in pts if low_ok(x, y) and room(x, y) > 10)
        chosen = []
        for d_, x, y in near:
            if d_ > 120 or len(chosen) >= n:
                break
            if all(math.hypot(x - u, y - v) > 90 for u, v in chosen):
                chosen.append((x, y))
        for x, y in chosen:
            P.brazier(G(x, y), iron, coal)
    shrub = [colour("a_shrub0", 0x9A4A28), colour("a_shrub1", 0xB86A30), colour("a_shrub2", 0x6E4A2A)]
    for x, y in edge_points(14, 26, 8):
        if rnd.random() < 0.45 and tall_ok(x, y, 14, 24):
            if rnd.random() < 0.12:
                P.dead_tree(G(x, y), rnd.uniform(0.5, 0.8), burnt)
            else:
                P.bush(G(x, y), rnd.uniform(0.9, 1.4), shrub)
    for k in range(70):
        x, y = rnd.uniform(380, 710), rnd.uniform(270, 660)
        if low_ok(x, y):
            sphere(rnd.uniform(0.005, 0.011), G(x, y, rnd.uniform(0.15, 1.3)), "fire_core" if k % 3 else "fire", sub=1)
    # Broken boundary walls along the top and sides.
    for x0, y0, x1, y1 in ((0, 12, W, 12), (14, 0, 14, 800), (W - 14, 0, W - 14, 800)):
        n = int(math.hypot(x1 - x0, y1 - y0) / 12)
        cur = []
        for k in range(n + 1):
            x, y = x0 + (x1 - x0) * k / n, y0 + (y1 - y0) * k / n
            good = sample(road, min(max(x, 0), W - 1), min(max(y, 0), H - 1)) > HALF + 20 and room(x, y) > 10 \
                and rnd.random() > 0.04
            if good:
                cur.append(G(x, y))
            elif cur:
                if len(cur) > 2:
                    P.drystone(cur[0], cur[-1], sooty, 0.1)
                cur = []
        if len(cur) > 2:
            P.drystone(cur[0], cur[-1], sooty, 0.1)
    # Rock teeth just inside each fissure's rim, and embers rising out of it.
    for pts in L["chasms"]:
        cxm, cym = np.mean([p[0] for p in pts]), np.mean([p[1] for p in pts])
        for k in range(26):
            x, y = cxm + rnd.uniform(-60, 60), cym + rnd.uniform(-120, 120)
            if sample(chasm, x, y) < -6:
                sphere(rnd.uniform(0.006, 0.012), wp(x, y, rnd.uniform(0.05, 0.6)), "fire_core", sub=1)
        light(wp(cxm, cym, -0.7), 0xFF6A2A, 40 if len(pts) > 5 else 10, 0.5)
    gatehouses(0xB2AC9F, 0x8A4A35, 0x2F4F5E)


# MARK: The Deep Choir: a cavern of stone and moss, crystals, glowing fungus and choir pipes.

def dress_vault():
    rock_d = colour("c_rock", 0x2E333F, "organic")
    rock_m = colour("c_rock2", 0x434A57, "organic")
    drip = colour("c_drip", 0x6E7684, "organic", rough=0.35)  # wet flowstone
    shard = colour("c_shard", 0x4FB8B0, "crystal", rough=0.15, glow=0x4FD8CC, strength=0.7)
    shard_v = colour("c_shard_v", 0x8A6AD0, "crystal", rough=0.15, glow=0x9A7AE8, strength=0.7)
    cap = colour("c_cap", 0x6E4E9A)
    stem = colour("c_stem", 0xC9C2D6)
    spore = colour("c_spore", 0xB8F0E0, "cloth", glow=0x9FF5E0, strength=5.0)
    gill = colour("c_gill", 0x9FE8F0, "cloth", glow=0x7FE0F0, strength=2.5)
    pipe = colour("c_pipe", 0xA07A48, "metal")
    mouth = colour("c_mouth", 0x2A1E3A, "cloth", glow=0xB9A6E0, strength=1.6)
    moss_m = colour("c_moss", 0x3F6A58)

    def stalagmites(x, y, r, n):
        for px, py in clustered(x, y, r, n, lambda a, b: tall_ok(a, b, 10)):
            P.stalagmite(G(px, py), rnd.uniform(0.22, 0.45), drip, tip="ivory")

    for kind, x, y, r in L["obstacles"]:
        q = G(x, y)
        if kind == "crystal":
            big = (round(x), round(y)) == (543, 120)
            P.crystal_cluster(q, r / 100 * (1.3 if big else 1.0), shard if rnd.random() < 0.65 else shard_v, 9 if big else 7)
            kit.rubble(q, r / 140, 7, seed=int(x), material="stone_dark")
            light(off(q, 0, -0.15, 0.45), 0x6FE0D2, 30 * r / 40 * (1.6 if big else 1.0), 0.3)
            stalagmites(x, y, r * 1.15, 4)
        elif kind == "mushroom":
            P.fungus(q, r / 30, cap, stem, gill)
            for px, py in clustered(x, y, r * 1.1, 4, lambda a, b: tall_ok(a, b, 8)):
                P.fungus(G(px, py), r / rnd.uniform(55, 80), cap, stem, gill)
            stalagmites(x, y, r * 1.2, 2)
            light(off(q, 0, -0.1, 0.3), 0x9F8AF0, 26 * r / 45, 0.25)
            light(off(q, 0.1, -0.15, 0.08), 0x7FE0D6, 10, 0.1)
        elif kind == "rock" and y < 400:
            # The choir: ranks of pipes on either side of the loft, facing the cavern.
            P.pipes(off(q, 0, 0.05, 0), 0.95, pipe, mouth, rot=0.0, count=5)
            kit.rubble(q, 0.32, 6, seed=int(x), material="stone_dark")
            light(off(q, 0, -0.3, 0.5), 0xB9A6E0, 12, 0.3)
        elif kind == "rock":
            # The gate bell hangs in a stone frame.
            for side in (-1, 1):
                box(0.08, 0.08, 0.5, off(q, side * 0.17, 0, 0), "stone", bevel=0.012)
            box(0.44, 0.1, 0.07, off(q, 0, 0, 0.5), "stone", bevel=0.012)
            P.bell(off(q, 0, 0, 0.18), 0.12, "bronze")
            light(off(q, 0, -0.25, 0.5), 0x8FE3D6, 6, 0.2)
    # Cave walls: heaped dark rock around the whole rim, stalagmites and crystals caught in it.
    for x, y, rmin, rmax in [(x, y, 0.45, 0.7) for x, y in edge_points(-26, 50, 8)] + \
            [(x, y, 0.2, 0.34) for x, y in edge_points(6, 30, 6)]:
        if sample(road, min(max(x, 0), W - 1), min(max(y, 0), H - 1)) < HALF + 30:
            continue
        if any(math.hypot(x - u, y - v) < 130 for u, v in L["gatehouses"]):
            continue
        if room(x, y) < 18 + rmax * 40:
            continue
        r = rnd.uniform(rmin, rmax)
        o = sphere(r, G(x, y, r * 0.1), rock_d if rnd.random() < 0.6 else rock_m, sub=1, scale=(1, 0.9, 1.1))
        P.lumpy(o, 0.2)
        if rnd.random() < 0.35:
            P.stalagmite(G(x + rnd.uniform(-10, 10), y + rnd.uniform(-6, 6)), rnd.uniform(0.25, 0.5), drip, tip="ivory")
        if rnd.random() < 0.12:
            P.crystal_cluster(G(x, y), 0.12, shard if rnd.random() < 0.6 else shard_v, 4)
            light(G(x, y, 0.3), 0x6FE0D2, 8, 0.2)
        if rnd.random() < 0.18:
            P.fungus(G(x + rnd.uniform(-12, 12), y + rnd.uniform(-8, 8)), 0.35, cap, stem, spore)
    for x, y in edge_points(16, 22, 8):
        if rnd.random() < 0.4 and tall_ok(x, y, 16, 30):
            P.stalagmite(G(x, y), rnd.uniform(0.25, 0.6), drip, tip="ivory")
    for pts in L["water"]:
        n = len(pts)
        for i in range(n):
            (ax, ay), (bx, by) = pts[i], pts[(i + 1) % n]
            for k in range(int(math.hypot(bx - ax, by - ay) / 26)):
                t = rnd.random()
                x, y = ax + (bx - ax) * t, ay + (by - ay) * t
                if 2 < x < W - 2 and sample(road, x, y) > HALF + 8 and rnd.random() < 0.6:
                    P.slab(G(x + rnd.uniform(-5, 5), y + rnd.uniform(-5, 5)), rnd.uniform(0.04, 0.08), rock_m,
                           rnd.uniform(0, 3), 0.03)
    pad = colour("c_pad", 0x2E6A5A, glow=0x3FC8A0, strength=0.6)
    bloom = colour("c_bloom", 0xD8F8F0, "cloth", glow=0x9FF5E0, strength=3.0)
    r2 = np.random.default_rng(5)
    for _ in range(90):
        x, y = r2.uniform(380, 700), r2.uniform(560, 860)
        if -40 < sample(water, x, y) < -10:
            P.lily(wp(x, y, -0.03), pad, bloom)
    # Stalagmite stubs and moss along the verges, glowing toadstools here and there.
    for x, y, ang in lane_points(30, HALF + 13):
        if not low_ok(x, y) or sample(water, x, y) < 6:
            continue
        roll = rnd.random()
        if roll < 0.18 and room(x, y) > 8:
            P.stalagmite(G(x, y), rnd.uniform(0.08, 0.14), rock_m)
        elif roll < 0.3:
            P.fungus(G(x, y), 0.22, cap, stem, spore)
        elif roll < 0.5:
            kit.moss(G(x, y, 0.005), 0.05, "moss")
    # Small crystals catching the light around the pools (only on blocked ground).
    for pts in L["water"]:
        for x, y in pts:
            if low_ok(x, y) and room(x, y) > 6:
                P.crystal_cluster(G(x, y), 0.07, shard, 4)
    gatehouses(0x8E8C98, 0x3D4257, 0x7A4A8E)


def outcrops():
    stone = colour("outcrop", {"vale": 0x9A9586, "abbey": 0x8A8070, "vault": 0x5E6672}[LAND], "organic")
    for x, y in OUTCROPS:
        for k in range(rnd.randint(2, 4)):
            q = G(x + rnd.uniform(-8, 8), y + rnd.uniform(-5, 5), -0.02)
            o = sphere(rnd.uniform(0.05, 0.09), q, stone, sub=1, scale=(1.4, 1.0, 0.55),)
            o.rotation_euler = (rnd.uniform(-0.3, 0.3), rnd.uniform(-0.3, 0.3), rnd.uniform(0, 3))
            P.lumpy(o, 0.15)


# MARK: Bake

def build():
    kit.stage(WB, H, WB / 100, H / 2, scale=SCALE, samples=160)
    scene = bpy.context.scene
    scene.render.film_transparent = False
    cam = scene.camera
    cam.data.shift_y = 0
    cam.rotation_euler = (TILT, 0, 0)
    cx, cy = W / 200, H / 200 / C
    d = 40
    cam.location = (cx, cy - math.sin(TILT) * d, math.cos(TILT) * d)
    key = bpy.data.objects["key"]
    key.data.color = LOOK["key"]
    key.data.energy = LOOK["sun"]
    key.data.angle = math.radians(5)
    bpy.data.objects["rim"].data.energy = LOOK["rim"]
    world = scene.world.node_tree.nodes["Background"]
    world.inputs["Color"].default_value = LOOK["sky"] + (1,)
    world.inputs["Strength"].default_value = LOOK["fill"]
    A, E = {"vale": paint_vale, "abbey": paint_abbey, "vault": paint_vault}[LAND]()
    rocky = np.clip(smooth(40, 0, chasm) + smooth(14, 0, water) * 0.6, 0, 1)
    ground(upload("albedo", np.clip(A, 0, 1), alpha=rocky), upload("glow", E, linear=True))
    water_surface()
    {"vale": dress_vale, "abbey": dress_abbey, "vault": dress_vault}[LAND]()
    outcrops()
    kit.render(OUT)


build()
