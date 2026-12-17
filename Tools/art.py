"""Elderwatch art pipeline. Renders with Blender, then outlines, downsamples and packs sprites.

  python Tools/art.py towers archer [cells]   render a family and write Game/Art/ranks-<kind>.png and <kind>.png
  python Tools/art.py foes goblin             render a foe's walk frames and write Game/Art/<name>.png and walk-<name>.png
  python Tools/art.py heroes knight           render a hero portrait to Game/Art/<name>.png
  python Tools/art.py portals                 render the road-start gates to Game/Art/portal-<land>[-side].png
  python Tools/art.py pack towers archer      repack from the last raw render without Blender
  python Tools/art.py review                  contact sheets, greyscale checks and field composites in .art/review

Needs Blender 5.2 (BLENDER env var or the default Windows path) and `pip install pillow numpy`.
"""
import os
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.join(ROOT, "Game", "Art")
WORK = os.path.join(ROOT, ".art")
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe")
INK = (27, 22, 34)
CELL = (192, 224)
TOWERS = ["archer", "kiln", "rime", "storm", "sun", "thorn", "ballista", "belfry"]
FOES = ["goblin", "wolf", "golem", "shade", "boss", "warden", "mender", "ram"]
HEROES = ["knight", "ranger", "mage"] + ["gear-" + n for n in ("bell", "bow", "staff", "helm", "gloves", "mantle")] \
    + ["mat-" + n for n in ("vale", "abbey", "vault")]


def blender(group, name, cells=None):
    out = os.path.join(WORK, "raw", group)
    cmd = [BLENDER, "-b", "--factory-startup", "-P", os.path.join(ROOT, "Tools", "Blender", "render.py"),
           "--", group, name, out]
    if cells:
        cmd.append(cells)
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0 or "Error" in r.stdout:
        print(r.stdout[-4000:], r.stderr[-4000:])
        sys.exit("Blender failed")
    return out


def outline(img, radius=3.0):
    """Dark ink silhouette behind the sprite. Radius in raw (2×) pixels."""
    a = np.asarray(img, dtype=np.float32) / 255
    alpha = a[..., 3]
    grown = np.zeros_like(alpha)
    r = int(np.ceil(radius))
    # Outline solid geometry only. The contact shadow from the catcher stays soft and unlined.
    solid = np.clip((alpha - 0.82) / 0.18, 0, 1)
    padded = np.pad(solid, r)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d = (dx * dx + dy * dy) ** 0.5
            if d > radius + 0.5:
                continue
            w = min(1.0, radius + 0.5 - d)
            grown = np.maximum(grown, padded[r + dy:r + dy + alpha.shape[0], r + dx:r + dx + alpha.shape[1]] * w)
    ink = np.array(INK, dtype=np.float32) / 255
    # Sprite over ink, straight alpha.
    out_a = alpha + grown * (1 - alpha)
    rgb = (a[..., :3] * alpha[..., None] + ink * grown[..., None] * (1 - alpha[..., None]))
    rgb = np.where(out_a[..., None] > 1e-5, rgb / np.maximum(out_a[..., None], 1e-5), 0)
    out = np.dstack([rgb, out_a])
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def shrink(img, size):
    """Downsample in premultiplied space so edges do not fringe."""
    a = np.asarray(img, dtype=np.float32) / 255
    pre = np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]])
    chans = [Image.fromarray(pre[..., k]).resize(size, Image.LANCZOS) for k in range(4)]
    p = np.dstack([np.asarray(c) for c in chans])
    p = np.clip(p, 0, 1)
    p[p[..., 3] < 0.05] = 0  # denoise leaves faint specks across the transparent background
    rgb = np.where(p[..., 3:] > 1e-4, p[..., :3] / np.maximum(p[..., 3:], 1e-4), 0)
    return Image.fromarray((np.clip(np.dstack([rgb, p[..., 3:]]), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def crop(img, margin=6):
    box = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    l, t, r, b = box
    return img.crop((max(0, l - margin), max(0, t - margin), min(img.width, r + margin), min(img.height, b + margin)))


def icon(raw, width=256):
    """A cropped portrait for SwiftUI cards, at most `width` pixels wide and 320 tall."""
    img = crop(outline(raw, 4))
    s = min(width / img.width, 320 / img.height, 1.0)
    return shrink(img, (round(img.width * s), round(img.height * s)))


def pack_towers(name):
    raw = os.path.join(WORK, "raw", "towers")
    sheet = Image.new("RGBA", (CELL[0] * 4, CELL[1] * 3))
    for cell in range(12):
        img = Image.open(os.path.join(raw, f"{name}-{cell:02d}.png")).convert("RGBA")
        sheet.alpha_composite(shrink(outline(img), CELL), ((cell % 4) * CELL[0], (cell // 4) * CELL[1]))
    sheet.save(os.path.join(ART, f"ranks-{name}.png"), optimize=True)
    icon(Image.open(os.path.join(raw, f"{name}-00.png")).convert("RGBA")).save(
        os.path.join(ART, f"{name}.png"), optimize=True)


def frames(group, name):
    raw = os.path.join(WORK, "raw", group)
    return sorted(f for f in os.listdir(raw) if f.startswith(name + "-") and f[len(name) + 1:-4].isdigit())


def pack_foe(name):
    raw = os.path.join(WORK, "raw", "foes")
    names = frames("foes", name)
    imgs = [outline(Image.open(os.path.join(raw, f)).convert("RGBA")) for f in names]
    w, h = imgs[0].width // 2, imgs[0].height // 2
    strip = Image.new("RGBA", (w * len(imgs), h))
    for k, img in enumerate(imgs):
        strip.alpha_composite(shrink(img, (w, h)), (k * w, 0))
    strip.save(os.path.join(ART, f"walk-{name}.png"), optimize=True)
    icon(Image.open(os.path.join(raw, names[0])).convert("RGBA"), 300).save(
        os.path.join(ART, f"{name}.png"), optimize=True)


def pack_hero(name):
    raw = os.path.join(WORK, "raw", "heroes")
    icon(Image.open(os.path.join(raw, frames("heroes", name)[0])).convert("RGBA"), 300).save(
        os.path.join(ART, f"{name}.png"), optimize=True)


def portals():
    """The gate at each road start: per land, a view facing the camera and one turned to the right."""
    raw = blender("lands", "portal")
    for k in range(6):
        land, side = ("vale", "abbey", "vault")[k % 3], "-side" if k >= 3 else ""
        img = outline(Image.open(os.path.join(raw, f"portal-{k:02d}.png")).convert("RGBA"))
        shrink(img, (img.width // 2, img.height // 2)).save(os.path.join(ART, f"portal-{land}{side}.png"), optimize=True)
    portal_review()


# Field.portalWidth / 224, and where the vortex sits in the sprite: its centre above the ground
# point and its width, in sprite pixels (1 world unit is 80 px).
PORTAL_SCALE, PORTAL_HEART, PORTAL_WELL = 200 / 224, 0.99 * 80 * np.cos(np.radians(32)), 1.24 * 80


def portal_spots(paths):
    """Python twin of Field.drawPortals: the first point of each distinct road far enough inside the
    board for the whole gate to show, and whether the road there runs more across than down."""
    spots = []
    for path in paths:
        pts = [(ax + (bx - ax) * k / n, ay + (by - ay) * k / n)
               for (ax, ay), (bx, by) in zip(path, path[1:])
               for n in [max(1, int(np.hypot(bx - ax, by - ay) / 4))] for k in range(n)]
        i = next((i for i, (x, y) in enumerate(pts) if 85 <= x <= 1001 and 150 <= y <= 1298), None)
        if i is None or any(np.hypot(pts[i][0] - x, pts[i][1] - y) < 1 for x, y, _ in spots):
            continue
        (x, y), (nx, ny) = pts[i], pts[min(i + 6, len(pts) - 1)]
        spots.append((x, y, (1 if nx > x else -1) if abs(nx - x) > abs(ny - y) else 0))
    return spots


def portal_review():
    """Each land with its gates, the swirl and glow composited as Field draws them, one goblin still
    behind the vortex and one stepping out, at board size and at a 390-point phone's 1x."""
    import json
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import fx
    out = os.path.join(WORK, "review")
    os.makedirs(out, exist_ok=True)
    maps = json.load(open(os.path.join(WORK, "maps.json")))["lands"]
    goblin = Image.open(os.path.join(ART, "walk-goblin.png")).convert("RGBA")
    goblin = goblin.crop((0, 0, goblin.height, goblin.height)).resize((82, 82), Image.LANCZOS)
    for land in ("vale", "abbey", "vault"):
        land_img = Image.open(os.path.join(ART, f"land-{land}.jpg")).convert("RGBA")
        bleed = (land_img.width - 1086) // 2  # the painting runs past each side of the board
        land_img = land_img.crop((bleed, 0, bleed + 1086, land_img.height))
        pad = 200  # room for fx.add, which does not clip at the edges
        scene = Image.new("RGBA", (land_img.width + 2 * pad, land_img.height + 2 * pad), (13, 10, 13, 255))
        scene.alpha_composite(land_img, (pad, pad))
        for x, y, across in portal_spots(maps[land]["paths"]):
            x, y = x + pad, y + pad
            art = Image.open(os.path.join(ART, f"portal-{land}{'-side' if across else ''}.png")).convert("RGBA")
            if across < 0:
                art = art.transpose(Image.FLIP_LEFT_RIGHT)
            art = art.resize((round(art.width * PORTAL_SCALE), round(art.height * PORTAL_SCALE)), Image.LANCZOS)
            dx, dy = (across * 60, 0) if across else (0, 60)
            foe = goblin.transpose(Image.FLIP_LEFT_RIGHT) if across < 0 else goblin
            scene.alpha_composite(foe, (round(x - dx - 41), round(y - dy - 82 * 0.88)))  # behind: hidden
            scene.alpha_composite(art, (round(x - art.width / 2), round(y - art.height + 64 * PORTAL_SCALE)))
            w = PORTAL_WELL * PORTAL_SCALE * 0.9
            sx = 0.5 if across else 1
            heart = (x, y - PORTAL_HEART * PORTAL_SCALE)
            swirl = fx.tint("swirl", (184, 115, 255)).rotate(40).resize((round(w * sx), round(w)), Image.LANCZOS)
            halo = fx.tint("mote", (150, 90, 240)).resize((round(w * 1.5 * sx), round(w * 1.7)), Image.LANCZOS)
            scene = fx.add(scene, swirl, heart)
            scene = fx.add(scene, halo, heart, 0.4)
            scene.alpha_composite(foe, (round(x + dx * 0.8 - 41), round(y + dy * 0.8 - 82 * 0.88)))  # stepping out
        scene = scene.crop((pad, pad, pad + land_img.width, pad + land_img.height))
        scene.save(os.path.join(out, f"portals-{land}.png"))
        scene.resize((390, round(390 * scene.height / scene.width)), Image.LANCZOS).save(
            os.path.join(out, f"portals-{land}-phone-1x.png"))


# MARK: Review

def font(size):
    for f in (os.path.join(ROOT, "Game", "Fonts", "AlegreyaSans-Bold.ttf"), "arial.ttf"):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default()


def review(only=None):
    out = os.path.join(WORK, "review")
    os.makedirs(out, exist_ok=True)
    labels = ["base", "A1", "A2", "A3", "A1 B1", "B1", "B2", "B3", "A2 B1", "A3 B1", "A1 B2", "A1 B3"]
    order = [0, 1, 2, 3, 5, 6, 7, 4, 8, 9, 10, 11]  # read as: path A, path B, then the mixed builds
    ground = (88, 112, 66)
    for name in TOWERS:
        path = os.path.join(ART, f"ranks-{name}.png")
        if not os.path.exists(path) or (only and name != only):
            continue
        sheet = Image.open(path).convert("RGBA")
        board = Image.new("RGBA", (CELL[0] * 4, CELL[1] * 6 + 40), ground + (255,))
        d = ImageDraw.Draw(board)
        for k, cell in enumerate(order):
            tile = sheet.crop(((cell % 4) * CELL[0], (cell // 4) * CELL[1], (cell % 4 + 1) * CELL[0], (cell // 4 + 1) * CELL[1]))
            x, y = (k % 4) * CELL[0], (k // 4) * CELL[1]
            board.alpha_composite(tile, (x, y))
            grey = tile.convert("LA").convert("RGBA")
            board.alpha_composite(grey, (x, y + CELL[1] * 3 + 40))
            d.text((x + 6, y + 4), labels[cell], fill=(255, 255, 255), font=font(18))
        d.text((8, CELL[1] * 3 + 8), name + "  •  greyscale check below", fill=(255, 255, 255), font=font(22))
        board.save(os.path.join(out, f"towers-{name}.png"))
    for name in FOES + HEROES:
        if only and name != only:
            continue
        strip = os.path.join(ART, f"walk-{name}.png")
        still = os.path.join(ART, f"{name}.png")
        if os.path.exists(strip):
            img = Image.open(strip).convert("RGBA")
            board = Image.new("RGBA", (img.width * 2, img.height * 4), ground + (255,))
            big = img.resize((img.width * 2, img.height * 2), Image.LANCZOS)
            board.alpha_composite(big, (0, 0))
            board.alpha_composite(big.convert("LA").convert("RGBA"), (0, img.height * 2))
            board.save(os.path.join(out, f"foe-{name}.png"))
        elif os.path.exists(still) and name in HEROES:
            img = Image.open(still).convert("RGBA")
            board = Image.new("RGBA", (img.width, img.height), (40, 34, 30, 255))
            board.alpha_composite(img)
            board.save(os.path.join(out, f"hero-{name}.png"))
    if not only:
        field(out)


def field(out):
    """Place every tower family on the Thornvale painting at gameplay scale, then shrink to phone size."""
    base = os.path.join(ART, "land-vale.jpg")
    if not os.path.exists(base):
        base = os.path.join(ROOT, "Docs", "Preview", "Maps", "vale.png")
    if not os.path.exists(base):
        return
    scene = Image.open(base).convert("RGBA")
    scale = 116 / 132  # Field.towerWidth / 132
    w, h = round(CELL[0] * scale), round(CELL[1] * scale)
    spots = [(150, 330), (420, 330), (700, 330), (950, 330), (150, 760), (420, 760), (700, 760), (950, 760)]
    picks = [0, 3, 7, 9, 11, 2, 4, 6]
    for k, name in enumerate(TOWERS):
        path = os.path.join(ART, f"ranks-{name}.png")
        if not os.path.exists(path):
            continue
        sheet = Image.open(path).convert("RGBA")
        cell = picks[k]
        tile = sheet.crop(((cell % 4) * CELL[0], (cell // 4) * CELL[1], (cell % 4 + 1) * CELL[0], (cell // 4 + 1) * CELL[1]))
        tile = tile.resize((w, h), Image.LANCZOS)
        x, y = spots[k]
        scene.alpha_composite(tile, (round(x - w / 2), round(y - h + 40 * scale)))
    for k, name in enumerate(FOES):
        path = os.path.join(ART, f"walk-{name}.png")
        if not os.path.exists(path):
            continue
        strip = Image.open(path).convert("RGBA")
        fw = strip.height  # frames are square or near-square; width per frame recorded by count
        count = max(1, round(strip.width / fw))
        frame = strip.crop((0, 0, strip.width // count, strip.height))
        width = {"boss": 150, "golem": 96, "warden": 92, "ram": 124}.get(name, 82)
        frame = frame.resize((width, round(width * frame.height / frame.width)), Image.LANCZOS)
        x, y = 120 + k * 135, 1180
        scene.alpha_composite(frame, (x - width // 2, y - round(frame.height * 0.88)))
    scene.save(os.path.join(out, "field.png"))
    # A 390-point phone shows the map 390 wide; at @1x that is the harshest readability check.
    phone = scene.resize((390, round(390 * scene.height / scene.width)), Image.LANCZOS)
    phone.save(os.path.join(out, "field-phone-1x.png"))


PORTAL = {"vale": (26, 34, 22), "abbey": (42, 22, 13), "vault": (36, 20, 49)}
VIGNETTE = {"vale": 0.35, "abbey": 0.45, "vault": 0.55}
GRADE = {"vale": ((1.03, 1.01, 0.96), (0.97, 0.98, 1.0)),   # warm late morning
         "abbey": ((1.06, 0.96, 0.84), (0.8, 0.72, 0.88)),  # amber dusk sliding to violet
         "vault": ((0.96, 1.02, 1.06), (0.84, 0.86, 1.0))}  # cool, falling off towards the gate


def lands(name):
    """Bake a battlefield in Blender, then add entry fog and a vignette and save a JPEG."""
    maps = os.path.join(WORK, "maps.json")
    exe = os.path.join(ROOT, ".build", "check", "MapExport.exe")
    if not os.path.exists(maps):
        sys.exit(f"Export the layouts first: swiftc -O Core/*.swift Tools/MapExport.swift -o {exe} && {exe} {maps}")
    raw = os.path.join(WORK, "raw", "lands")
    os.makedirs(raw, exist_ok=True)
    png = os.path.join(raw, f"{name}.png")
    r = subprocess.run([BLENDER, "-b", "--factory-startup", "-P",
                        os.path.join(ROOT, "Tools", "Blender", "lands", "land.py"), "--", name, maps, png],
                       capture_output=True, text=True)
    if r.returncode != 0 or not os.path.exists(png):
        print(r.stdout[-4000:], r.stderr[-4000:])
        sys.exit("Blender failed")
    import json
    layout = json.load(open(maps))["lands"][name]
    raw_img = Image.open(png).convert("RGB")
    # land.py bakes real terrain past the side edges; map x = pixel x - bleed.
    wide = round(raw_img.width * 1448 / raw_img.height)
    bleed = (wide - 1086) // 2
    img = raw_img.resize((wide, 1448), Image.LANCZOS)
    a = np.asarray(img, dtype=np.float32) / 255
    yy, xx = np.mgrid[0:1448, 0:wide].astype(np.float32)
    xx -= bleed
    portal = np.array(PORTAL[name], dtype=np.float32) / 255
    for ex, ey in layout["entries"]:
        ex, ey = min(max(ex, 0), 1086), min(max(ey, 0), 1448)
        f = np.clip(1 - np.hypot(xx - ex, yy - ey) / 170, 0, 1) ** 1.6 * 0.75
        a = a * (1 - f[..., None]) + portal * f[..., None]
    v = np.clip((np.hypot(xx - 543, yy - 724) / 1000 - 0.62) / 0.4, 0, 1) * VIGNETTE[name]
    a = a * (1 - v[..., None]) + portal * v[..., None]
    # Grade: the sun's side (top left) a little warmer, the far side cooler, per land.
    lit, dusk = (np.array(c, dtype=np.float32) for c in GRADE[name])
    t = np.clip((xx / 1086 + yy / 1448) / 2, 0, 1)[..., None]
    a = a * (lit * (1 - t) + dusk * t)
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(
        os.path.join(ART, f"land-{name}.jpg"), quality=90, optimize=True, progressive=False)


def main():
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    if a[0] == "lands":
        for name in (a[1:] or ["vale", "abbey", "vault"]):
            lands(name)
            print("baked", name)
        return
    if a[0] == "portals":
        portals()
        print("rendered portals")
        return
    if a[0] == "review":
        review(a[1] if len(a) > 1 else None)
    elif a[0] == "pack":
        {"towers": pack_towers, "foes": pack_foe, "heroes": pack_hero}[a[1]](a[2])
    else:
        group, names = a[0], (a[1:2] if len(a) > 1 and a[1] != "all" else {"towers": TOWERS, "foes": FOES, "heroes": HEROES}[a[0]])
        cells = a[2] if len(a) > 2 else None
        for name in names:
            blender(group, name, cells)
            if cells is None:
                {"towers": pack_towers, "foes": pack_foe, "heroes": pack_hero}[group](name)
            print("rendered", group, name)


if __name__ == "__main__":
    main()
