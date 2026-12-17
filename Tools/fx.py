"""Combat effect art for Field.swift.

  python Tools/fx.py            render the projectiles in Blender and draw every effect texture
  python Tools/fx.py textures   effect textures only (no Blender)
  python Tools/fx.py review     tinted contact sheet and a combat moment over the field in .art/review
  python Tools/fx.py chill      render the ice laid over chilled foes and review it on each land

Effect textures (fx-<shape>.png) are greyscale with alpha. Field tints them at runtime with a
hard-light blend: mid-grey takes the effect colour, light greys go white-hot and dark greys deepen,
so one texture serves every tower and path colour. Projectiles (shot-<name>.png) are full-colour
renders with the same light and ink outline as the towers.
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import art  # noqa: E402

SHOTS = {"arrow": 112, "volley": 96, "bolt": 128, "lance": 144, "ember": 72, "shell": 64, "barb": 56, "meteor": 112}


def grid(w, h):
    """Pixel centres in a [-1, 1] box (y up), plus radius and angle."""
    x = (np.arange(w) + 0.5) / w * 2 - 1
    y = 1 - (np.arange(h) + 0.5) / h * 2
    X, Y = np.meshgrid(x, y)
    return X, Y, np.hypot(X, Y), np.arctan2(Y, X)


def smooth(e0, e1, v):
    t = np.clip((v - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def band(v, centre, width):
    return np.exp(-((v - centre) / width) ** 2)


def noise(w, h, scale, seed):
    """Smooth value noise in [0, 1]."""
    rng = np.random.default_rng(seed)
    gw, gh = int(w / scale) + 2, int(h / scale) + 2
    g = rng.random((gh, gw)).astype(np.float32)
    img = Image.fromarray((g * 255).astype(np.uint8)).resize((gw * scale, gh * scale), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32)[:h, :w] / 255


def save(name, g, a):
    g, a = np.clip(g, 0, 1), np.clip(a, 0, 1)
    rgba = np.dstack([g, g, g, a])
    Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA").save(os.path.join(art.ART, f"fx-{name}.png"), optimize=True)


def mote():
    X, Y, r, _ = grid(96, 96)
    a = (1 - smooth(0, 1, r)) ** 1.6
    g = 0.5 + 0.5 * (1 - smooth(0, 0.38, r))
    save("mote", g, a)


def ring():
    # A shockwave: a crisp bright rim, a soft wake inside it and a faint outer bloom.
    X, Y, r, t = grid(128, 128)
    streaks = 0.75 + 0.25 * np.cos(t * 9) * np.cos(t * 4 + 1)
    rim = band(r, 0.84, 0.045)
    wake = smooth(0.2, 0.84, r) * (r < 0.84) * 0.28 * streaks
    bloom = band(r, 0.84, 0.13) * 0.35
    a = np.maximum(np.maximum(rim, wake), bloom)
    g = 0.5 + 0.42 * rim
    save("ring", g, a)


def frost():
    # A ring of ice: twelve faceted spikes of two lengths round a pale band, with a few glints.
    X, Y, r, t = grid(128, 128)
    a = band(r, 0.66, 0.05) * 0.9 + smooth(0.2, 0.66, r) * (r < 0.66) * 0.18
    g = 0.55 + 0.3 * band(r, 0.66, 0.05)
    for k in range(12):
        c = k / 12 * 2 * np.pi
        d = np.angle(np.exp(1j * (t - c)))  # signed angular offset
        reach = 0.97 if k % 2 == 0 else 0.84
        half = 0.13 * (1 - smooth(0.56, reach, r))  # half-width narrows to a point
        inside = (np.abs(d) < half) & (r > 0.5) & (r < reach)
        lit = np.where(d > 0, 0.95, 0.62)  # one face catches the light
        a = np.where(inside, 1.0, a)
        g = np.where(inside, lit, g)
    for gx, gy in [(0.42, 0.5), (-0.55, -0.3), (0.1, -0.7)]:
        s = np.hypot(X - gx, Y - gy)
        glint = np.exp(-(s / 0.035) ** 2) + np.exp(-(np.abs(X - gx) / 0.012) ** 2) * np.exp(-(np.abs(Y - gy) / 0.12) ** 2) \
            + np.exp(-(np.abs(Y - gy) / 0.012) ** 2) * np.exp(-(np.abs(X - gx) / 0.12) ** 2)
        a = np.maximum(a, glint)
        g = np.maximum(g, 0.5 + 0.5 * np.clip(glint, 0, 1))
    save("frost", g, a)


def rune():
    # A ward circle: two rings, sixteen ticks between them, an inner star and soft light round every line.
    X, Y, r, t = grid(128, 128)
    lines = band(r, 0.9, 0.018) + band(r, 0.74, 0.014)
    ticks = (np.abs(np.angle(np.exp(1j * t * 16))) < 0.12) & (r > 0.76) & (r < 0.88)
    lines = np.maximum(lines, ticks * 1.0)
    for k in range(8):  # diamond glyphs on the band
        c = k / 8 * 2 * np.pi + np.pi / 8
        gx, gy = np.cos(c) * 0.82, np.sin(c) * 0.82
        lines = np.maximum(lines, (np.abs(X - gx) + np.abs(Y - gy) < 0.05) * 1.0)
    for start in (np.pi / 2, -np.pi / 2):  # two triangles make a star
        pts = [(np.cos(start + k * 2 * np.pi / 3) * 0.7, np.sin(start + k * 2 * np.pi / 3) * 0.7) for k in range(3)]
        for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
            dx, dy = x1 - x0, y1 - y0
            u = np.clip(((X - x0) * dx + (Y - y0) * dy) / (dx * dx + dy * dy), 0, 1)
            d = np.hypot(X - (x0 + u * dx), Y - (y0 + u * dy))
            lines = np.maximum(lines, band(d, 0, 0.012) * 0.7)
    lines = np.clip(lines, 0, 1)
    halo = np.asarray(Image.fromarray((lines * 255).astype(np.uint8)).filter(
        __import__("PIL.ImageFilter", fromlist=["GaussianBlur"]).GaussianBlur(4)), dtype=np.float32) / 255
    a = np.clip(np.maximum(lines, halo * 1.6) * (r < 0.99), 0, 1)
    g = 0.5 + 0.38 * lines
    save("rune", g, a)


def pillar():
    # A column of light: white-hot core, coloured halo, bright at the foot and fading upwards.
    w, h = 64, 192
    X, Y, _, _ = grid(w, h)
    rise = smooth(-1.0, -0.8, Y) * (1 - smooth(-0.4, 1.0, Y) * 0.95)
    core = band(X, 0, 0.14)
    halo = band(X, 0, 0.42) * 0.7 + band(X, 0, 0.8) * 0.3
    rng = np.random.default_rng(4)
    motes = np.zeros_like(X)
    for _ in range(14):  # a few rising sparks inside the column
        mx, my = rng.normal(0, 0.3), rng.uniform(-0.7, 0.9)
        motes = np.maximum(motes, np.exp(-(((X - mx) / 0.07) ** 2 + ((Y - my) / 0.025) ** 2)))
    a = np.clip((halo * 0.85 + core * 0.5) * rise + motes * 0.9, 0, 1)
    g = np.maximum(0.5 + 0.5 * core, 0.5 + 0.45 * motes)
    save("pillar", g, a)


def beam():
    # An energy streak: thin white core, soft coloured halo, tapered at both ends.
    w, h = 128, 32
    X, Y, _, _ = grid(w, h)
    taper = smooth(-1, -0.7, X) * smooth(-1, -0.7, -X)
    core = band(Y, 0, 0.16)
    halo = band(Y, 0, 0.55)
    a = np.clip((halo * 0.8 + core) * taper, 0, 1)
    g = 0.5 + 0.5 * core
    save("beam", g, a)


def shard():
    # A faceted crystal splinter with an ink edge, lit from the upper left.
    w, h = 32, 48
    X, Y, _, _ = grid(w, h)
    inside = np.abs(X) / 0.9 + np.abs(Y) / 0.96 < 1
    edge = inside & ~(np.abs(X) / 0.72 + np.abs(Y) / 0.8 < 1)
    g = np.select([X < 0, Y > 0], [np.where(Y > 0, 0.95, 0.72), 0.55], 0.38)
    g = np.where(edge, 0.12, g)
    save("shard", g, inside * 1.0)


def spark():
    # An impact star: a hot core and uneven rays that read as a quick, bright hit.
    X, Y, r, t = grid(96, 96)
    rng = np.random.default_rng(7)
    rays = np.zeros_like(r)
    for k in range(8):
        c = k / 8 * 2 * np.pi + rng.uniform(-0.15, 0.15)
        length = rng.uniform(0.55, 1.0) if k % 2 else rng.uniform(0.8, 1.0)
        d = np.abs(np.angle(np.exp(1j * (t - c))))
        width = 0.16 * (1 - smooth(0, length, r)) + 0.01
        rays = np.maximum(rays, (d < width) * (1 - smooth(0.1, length, r)))
    core = 1 - smooth(0, 0.3, r)
    a = np.clip(np.maximum(rays, core) + (1 - smooth(0, 0.6, r)) * 0.3, 0, 1)
    g = 0.5 + 0.5 * np.clip(core + rays * 0.6, 0, 1)
    save("spark", g, a)


def puff():
    # A lumpy smoke cloud, lit from the upper left, with a ragged soft edge.
    X, Y, r, _ = grid(96, 96)
    field = np.zeros_like(r)
    for cx, cy, cr in [(0, 0.05, 0.5), (-0.38, -0.12, 0.36), (0.4, -0.1, 0.38), (-0.12, 0.42, 0.34), (0.25, 0.32, 0.3), (0.05, -0.38, 0.34)]:
        field = np.maximum(field, 1 - np.hypot(X - cx, Y - cy) / cr)
    edge = noise(96, 96, 8, 2) * 0.35
    a = smooth(0.0, 0.25, field - edge * 0.5) * 0.9
    light = np.clip(0.5 + (Y - X) * 0.22 + field * 0.15, 0, 1)
    save("puff", 0.3 + light * 0.4, a)


def swirl():
    # The portal's vortex: three arms winding into a white-hot heart. Field turns it slowly inside
    # each road-start portal.
    X, Y, r, t = grid(128, 128)
    arms = (0.5 + 0.5 * np.cos(t * 3 + 9 * r)) ** 3
    streaks = 0.75 + 0.25 * noise(128, 128, 6, 5)
    core = 1 - smooth(0, 0.32, r)
    edge = 1 - smooth(0.72, 0.98, r)
    a = np.clip((arms * streaks * 0.85 * smooth(0.05, 0.3, r) + core) * edge, 0, 1)
    g = 0.5 + 0.3 * arms * (1 - r) + 0.5 * core
    save("swirl", g, a)


def portal():
    # A floating oval of light: a white-hot rim licked by flickering tongues, falling inward to a deep,
    # nearly opaque heart that hides a foe until it steps through.
    w, h = 96, 128
    X, Y, r, t = grid(w, h)  # r is elliptical: 1 on the oval that fills the image
    flick = noise(w, h, 16, 9)
    edge = 0.8 + 0.035 * np.sin(t * 5 + flick * 3) + 0.02 * np.sin(t * 11 - flick * 2)
    rim = band(r, edge, 0.04)
    inside = smooth(edge + 0.02, edge - 0.05, r)
    bloom = band(r, edge, 0.2) * (0.4 + 0.3 * flick)
    a = np.clip(np.maximum(inside * 0.94, np.maximum(rim, bloom)), 0, 1)
    depth = np.clip(r / edge, 0, 1)
    g = np.where(r < edge, 0.16 + 0.26 * depth ** 2.5 + 0.1 * (1 - depth) ** 4, 0.5)
    k = smooth(0.1, 0.6, rim)
    g = g * (1 - k) + (0.5 + 0.48 * rim) * k
    save("portal", g, a)


def textures():
    for make in (mote, ring, frost, rune, pillar, beam, shard, spark, puff, swirl, portal):
        make()
    print("drew effect textures")


def shots():
    raw = art.blender("shots", "shots")
    for k, name in enumerate(SHOTS):
        img = Image.open(os.path.join(raw, f"shots-{k:02d}.png")).convert("RGBA")
        img = art.crop(art.outline(img, 2.0), margin=3)
        w = SHOTS[name]
        art.shrink(img, (w, max(1, round(w * img.height / img.width)))).save(
            os.path.join(art.ART, f"shot-{name}.png"), optimize=True)
    print("rendered projectiles")


def chill():
    """Ice for chilled foes (Tools/Blender/foes/chill.py): three tiers side by side in Game/Art/chill.png,
    outlined like the foes, with a few frost glints on the brightest ice facets."""
    raw = art.blender("foes", "chill")
    frames = []
    for tier, glints in enumerate((3, 4, 6)):
        img = art.outline(Image.open(os.path.join(raw, f"chill-{tier:02d}.png")).convert("RGBA"))
        a = np.asarray(img, dtype=np.float32) / 255
        lum = a[..., :3].mean(axis=2) * (a[..., 3] > 0.95)
        X, Y, _, _ = grid(37, 37)
        star = np.clip(np.exp(-(np.hypot(X, Y) / 0.16) ** 2)
                       + np.exp(-(np.abs(X) / 0.05) ** 2) * np.exp(-(np.abs(Y) / 0.7) ** 2)
                       + np.exp(-(np.abs(Y) / 0.05) ** 2) * np.exp(-(np.abs(X) / 0.7) ** 2), 0, 1)
        for _ in range(glints):  # brightest facet, then the next one well away from it
            y, x = np.unravel_index(np.argmax(lum), lum.shape)
            lum[max(0, y - 30):y + 30, max(0, x - 30):x + 30] = 0
            region = a[y - 18:y + 19, x - 18:x + 19]
            if region.shape[:2] != star.shape:
                continue
            k = star[..., None]
            region[..., :3] = region[..., :3] * (1 - k) + np.array([0.94, 0.99, 1.0]) * k
            region[..., 3] = np.maximum(region[..., 3], star)
        img = Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")
        frames.append(art.shrink(img, (img.width // 2, img.height // 2)))
    w, h = frames[0].size
    strip = Image.new("RGBA", (w * len(frames), h))
    for k, f in enumerate(frames):
        strip.alpha_composite(f, (k * w, 0))
    strip.save(os.path.join(art.ART, "chill.png"), optimize=True)
    print("rendered chill ice")


# Field.actor widths for each foe, and the walk strips' ground line (12% of the frame).
FOE_WIDTH = {"goblin": 82, "wolf": 82, "golem": 96, "shade": 82, "boss": 150, "warden": 92, "mender": 82, "ram": 124}
CHILL_GROUND = 26 / 112  # Field.chillGround


def chilled():
    """Every foe at gameplay scale on each land, plain and at each chill tier, as Field draws them:
    the body tinted toward fxFrost at 0.45 and the ice over it. Board size and a 390-point phone's 1x."""
    out = os.path.join(art.WORK, "review")
    os.makedirs(out, exist_ok=True)
    strip = Image.open(os.path.join(art.ART, "chill.png")).convert("RGBA")
    fw = strip.width // 3
    ice = [strip.crop((k * fw, 0, (k + 1) * fw, strip.height)) for k in range(3)]
    frost = np.array([0.64, 0.86, 0.94], dtype=np.float32)  # UIColor.fxFrost
    for land in ("vale", "abbey", "vault"):
        scene = Image.open(os.path.join(art.ART, f"land-{land}.jpg")).convert("RGBA")
        bleed = (scene.width - 1086) // 2
        scene = scene.crop((bleed, 300, bleed + 1086, 300 + 4 * 190 + 40))
        for row, (name, width) in enumerate(FOE_WIDTH.items()):
            walk = Image.open(os.path.join(art.ART, f"walk-{name}.png")).convert("RGBA")
            body = walk.crop((0, 0, walk.height, walk.height)).resize((width, width), Image.LANCZOS)
            b = np.asarray(body, dtype=np.float32) / 255
            tinted = b.copy()
            tinted[..., :3] = b[..., :3] * 0.55 + frost * 0.45  # SpriteKit colorBlendFactor lerps to the colour
            tinted = Image.fromarray((tinted * 255 + 0.5).astype(np.uint8), "RGBA")
            for tier in range(4):
                x = 70 + (row % 2) * 540 + tier * 130
                y = 170 + (row // 2) * 190
                scene.alpha_composite(tinted if tier else body, (x - width // 2, y - round(width * 0.88)))
                if tier:
                    sheet = ice[tier - 1].resize((width, round(width * strip.height / fw)), Image.LANCZOS)
                    scene.alpha_composite(sheet, (x - width // 2, y - round(sheet.height * (1 - CHILL_GROUND))))
        scene.save(os.path.join(out, f"chill-{land}.png"))
        scene.resize((390, round(390 * scene.height / scene.width)), Image.LANCZOS).save(
            os.path.join(out, f"chill-{land}-phone-1x.png"))
    print("wrote chill-<land>.png")


def tint(name, colour):
    """Python twin of Field.glow: hard-light the greyscale art over the colour, keep its alpha."""
    a = np.asarray(Image.open(os.path.join(art.ART, f"fx-{name}.png")).convert("RGBA"), dtype=np.float32) / 255
    g, c = a[..., :1], np.array(colour, dtype=np.float32) / 255
    rgb = np.where(g <= 0.5, 2 * g * c, 1 - 2 * (1 - g) * (1 - c))
    return Image.fromarray((np.dstack([rgb, a[..., 3:]]) * 255 + 0.5).astype(np.uint8), "RGBA")


FX = {"sun": (255, 232, 163), "ember": (245, 143, 71), "frost": (163, 219, 240), "arc": (184, 153, 245),
      "leaf": (153, 217, 168), "blight": (168, 128, 219), "bronze": (235, 168, 92), "smoke": (77, 66, 61)}


def add(base, sprite, at, alpha=1.0):
    """Additive blend, as SpriteKit's .add."""
    s = np.asarray(sprite, dtype=np.float32) / 255
    x, y = round(at[0] - sprite.width / 2), round(at[1] - sprite.height / 2)
    b = np.asarray(base, dtype=np.float32) / 255
    h, w = s.shape[:2]
    region = b[y:y + h, x:x + w, :3]
    region += s[..., :3] * s[..., 3:] * alpha
    b[y:y + h, x:x + w, :3] = np.clip(region, 0, 1)
    return Image.fromarray((b * 255 + 0.5).astype(np.uint8), "RGBA")


def over(base, sprite, at, alpha=1.0):
    s = sprite.copy()
    if alpha < 1:
        s.putalpha(s.getchannel("A").point(lambda v: int(v * alpha)))
    base.alpha_composite(s, (round(at[0] - s.width / 2), round(at[1] - s.height / 2)))
    return base


def review():
    out = os.path.join(art.WORK, "review")
    os.makedirs(out, exist_ok=True)
    # 1. Every texture in three colours on dark and light ground, and every projectile.
    names = ["mote", "ring", "frost", "rune", "pillar", "beam", "shard", "spark", "puff", "swirl", "portal"]
    colours = ["ember", "frost", "blight"]
    sheet = Image.new("RGBA", (len(names) * 140, len(colours) * 2 * 200 + 120), (58, 82, 48, 255))
    for row, ground in enumerate([(58, 82, 48), (30, 28, 40)]):
        for j, cname in enumerate(colours):
            y0 = (row * len(colours) + j) * 200
            sheet.paste(Image.new("RGBA", (sheet.width, 200), ground + (255,)), (0, y0))
            for i, n in enumerate(names):
                t = tint(n, FX["smoke"] if n == "puff" and j == 0 else FX[cname])
                scale = min(120 / t.width, 180 / t.height)
                t = t.resize((round(t.width * scale), round(t.height * scale)), Image.LANCZOS)
                at = (i * 140 + 70, y0 + 100)
                sheet = over(sheet, t, at) if n in ("ring", "shard", "puff", "frost") else add(sheet, t, at)
    for i, name in enumerate(SHOTS):
        s = Image.open(os.path.join(art.ART, f"shot-{name}.png")).convert("RGBA")
        sheet = over(sheet, s, (i * 140 + 70, sheet.height - 60))
    sheet.save(os.path.join(out, "fx-sheet.png"))

    # 2. A late-wave moment at gameplay scale: arrows with trails, an ember arc and blast, a chain of
    # lightning, a dawn pillar, a frost pulse, a bolt and its wake, hits and smoke.
    base = os.path.join(out, "field.png")
    if not os.path.exists(base):
        art.review()
    scene = Image.open(base).convert("RGBA")

    def put(name, size, at, angle=0, colour=None, mode="add", alpha=1.0):
        nonlocal scene
        img = tint(name, colour) if colour else Image.open(os.path.join(art.ART, f"shot-{name}.png")).convert("RGBA")
        img = img.resize((round(size[0]), round(size[1])), Image.LANCZOS).rotate(angle, expand=True, resample=Image.BICUBIC)
        scene = add(scene, img, at, alpha) if mode == "add" else over(scene, img, at, alpha)

    for (x, y, ang) in [(260, 520, -25), (330, 600, -38), (820, 520, -150)]:  # arrows with trails
        rad = np.radians(ang)
        put("beam", (60, 10), (x - np.cos(rad) * 40, y + np.sin(rad) * 40), ang, FX["leaf"], alpha=0.6)
        put("arrow", (55, 55 * 14 / 112), (x, y), ang, mode="over")
    put("spark", (34, 34), (380, 690), 20, FX["sun"])
    put("mote", (70, 70), (470, 560), 0, FX["ember"])  # ember in flight
    put("ember", (34, 34 * 1.0), (470, 560), 0, mode="over")
    put("ring", (130, 100), (560, 1160), 0, FX["ember"], mode="over", alpha=0.8)  # blast landing
    put("spark", (110, 110), (560, 1160), 10, FX["sun"])
    put("puff", (70, 70), (540, 1120), 0, FX["smoke"], mode="over", alpha=0.75)
    put("puff", (55, 55), (590, 1110), 0, FX["smoke"], mode="over", alpha=0.6)
    pts = [(960, 300), (900, 520), (760, 760), (640, 1150)]  # lightning chain
    rng = np.random.default_rng(3)
    path = [pts[0]]
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        nx, ny = -(by - ay), bx - ax
        ln = np.hypot(nx, ny)
        for k in range(1, 5):
            j = rng.uniform(-16, 16)
            path.append((ax + (bx - ax) * k / 5 + nx / ln * j, ay + (by - ay) * k / 5 + ny / ln * j))
        path.append((bx, by))
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        length = np.hypot(bx - ax, by - ay)
        put("beam", (length + 15, 24), ((ax + bx) / 2, (ay + by) / 2), -np.degrees(np.arctan2(by - ay, bx - ax)), FX["arc"])
    for p in pts[1:]:
        put("ring", (60, 47), p, 0, FX["arc"], mode="over", alpha=0.7)
    put("pillar", (56, 330), (230, 1180 - 165), 0, FX["sun"])  # dawn pillar on the goblin
    put("ring", (110, 86), (230, 1180), 0, FX["sun"], mode="over", alpha=0.8)
    put("frost", (260, 203), (700, 620), 0, FX["frost"], mode="over", alpha=0.85)  # frost pulse
    put("beam", (380, 12), (760, 1000), 15, FX["frost"], alpha=0.45)  # ballista wake
    put("bolt", (70, 70 * 0.2), (900, 950), 15, mode="over")
    put("rune", (180, 140), (150, 760), 0, FX["leaf"], mode="over", alpha=0.8)  # heal ward
    scene.save(os.path.join(out, "fx-field.png"))
    phone = scene.resize((390, round(390 * scene.height / scene.width)), Image.LANCZOS)
    phone.save(os.path.join(out, "fx-field-phone-1x.png"))
    print("wrote fx-sheet.png and fx-field.png")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "all"
    if cmd in ("all", "textures"):
        textures()
    if cmd == "all":
        shots()
    if cmd in ("all", "chill"):
        chill()
        chilled()
    if cmd in ("all", "review"):
        review()
