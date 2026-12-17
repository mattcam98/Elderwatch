# Archer: a square timber watchtower on a stone footing under a green pyramid roof.
# Marksman (path A) grows one long braced bow and a lens. Volley (path B) opens a fan of short bows.
import math
from kit import box, cyl, cone, beam, poly, crenels, sphere, group, mirror_x

DECK = 1.72  # height of the shooting deck


def base(roof=True):
    cyl(0.92, 0.2, (0, 0, 0), "stone_dark", n=8, top=0.86)
    cyl(0.9, 0.06, (0, 0, 0.2), "moss", n=8, top=0.84, bevel=0.01)
    box(1.32, 1.32, 0.85, (0, 0, 0.18), "stone", taper=0.88)
    # Arched oak door in a dark frame, and quoins at the corners of the footing.
    box(0.4, 0.06, 0.46, (0, -0.665, 0.2), "timber_dark", bevel=0.01)
    cyl(0.2, 0.06, (0, -0.635, 0.66), "timber_dark", n=8, rot=(math.pi / 2, 0, 0))
    box(0.3, 0.07, 0.4, (0, -0.68, 0.22), "timber", bevel=0.01)
    cyl(0.15, 0.07, (0, -0.645, 0.62), "timber", n=8, rot=(math.pi / 2, 0, 0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k, z in enumerate((0.25, 0.55, 0.85)):
                w = 0.26 if k % 2 == 0 else 0.18
                box(w, w, 0.2, (sx * 0.56, sy * 0.56, z), "stone_dark", bevel=0.03)
    for sx in (-1, 1):
        for sy in (-1, 1):
            beam((sx * 0.52, sy * 0.52, 0.98), (sx * 0.5, sy * 0.5, DECK), 0.15, material="timber_dark")
    box(1.0, 1.0, 0.65, (0, 0, 1.0), "timber")
    for z in (1.22, 1.5):
        box(0.98, 0.98, 0.05, (0, 0, z), "timber_dark", bevel=0.01)
    box(0.16, 0.05, 0.2, (0, -0.52, 1.28), "iron_dark", bevel=0.01)  # arrow slit
    box(1.5, 1.5, 0.12, (0, 0, DECK), "plank")
    # Parapet rails and posts around the deck.
    for sx in (-1, 1):
        box(0.07, 1.4, 0.07, (sx * 0.68, 0, DECK + 0.32), "timber_dark", bevel=0.01)
        box(1.4, 0.07, 0.07, (0, sx * 0.68, DECK + 0.32), "timber_dark", bevel=0.01)
        for k in (-1, 0, 1):
            box(0.06, 0.06, 0.32, (sx * 0.68, k * 0.62, DECK + 0.1), "timber_dark", bevel=0.01)
            box(0.06, 0.06, 0.32, (k * 0.62, sx * 0.68, DECK + 0.1), "timber_dark", bevel=0.01)
    if roof:
        for sx in (-1, 1):
            for sy in (-1, 1):
                beam((sx * 0.6, sy * 0.6, DECK + 0.1), (sx * 0.56, sy * 0.56, DECK + 0.75), 0.1, material="timber_dark")
        cone(1.2, 0.8, (0, 0, DECK + 0.72), "roof_green", n=4)
        box(1.66, 1.66, 0.07, (0, 0, DECK + 0.68), "timber_dark", bevel=0.01)
        cyl(0.03, 0.45, (0, 0, DECK + 1.4), "timber_dark", n=6)
        poly([(0, 0), (0.42, -0.08), (0.36, -0.16), (0, -0.2)], 0.03, (0.02, 0, DECK + 1.82), "cloth_green")


def longbow(width, at, material="timber", string="bone", rot=(0, 0, 0)):
    """A bow drawn in the XZ plane, arms swept back, then laid flat onto the deck by `rot`."""
    parts = []
    for side in (-1, 1):
        parts.append(beam((0, 0, 0), (side * width * 0.5, 0.18, 0.05), 0.08, material=material))
        parts.append(beam((side * width * 0.5, 0.18, 0.05), (side * width, 0.45, 0.0), 0.06, material=material))
    parts.append(beam((-width, 0.45, 0), (width, 0.45, 0), 0.02, material=string))
    return group(parts, at, rot)


def marksman(rank):
    if rank >= 1:
        # Bodkin: iron-shod corners and a rack of heavy bodkin bolts on the left.
        for sx in (-1, 1):
            box(0.16, 0.16, 0.22, (sx * 0.62, -0.62, DECK - 0.08), "iron", bevel=0.02)
        rack = [box(0.3, 0.12, 0.5, (0, 0, 0), "timber_dark")]
        for k in range(4):
            rack.append(beam((-0.09 + k * 0.06, 0, 0.4), (-0.09 + k * 0.06, 0, 0.78), 0.03, material="plank"))
            rack.append(cone(0.04, 0.1, (-0.09 + k * 0.06, 0, 0.78), "iron", n=4))
        group(rack, (-0.85, -0.2, 0.2), (0, 0, 0.3))
    if rank >= 2:
        # Hawkeye: a brass lens on a mast above the roof.
        cyl(0.05, 0.5, (0.5, 0.45, DECK + 0.75), "timber_dark", n=6)
        lens = [cyl(0.11, 0.5, (0, 0, 0), "brass", n=8, top=0.08, rot=(math.radians(-75), 0, 0)),
                cyl(0.12, 0.04, (0, 0, 0), "ice_deep", n=8, rot=(math.radians(-75), 0, 0))]
        group(lens, (0.5, 0.45, DECK + 1.25), (0, 0, 0.35))
    if rank >= 3:
        # Deadshot: a great siege bow braced across the roof, gold-capped, aiming down the lane.
        bow = []
        for side in (-1, 1):
            bow.append(beam((0, 0, 0), (side * 0.75, -0.05, 0.12), 0.13, material="timber"))
            bow.append(beam((side * 0.75, -0.05, 0.12), (side * 1.25, 0.28, 0.05), 0.1, material="timber"))
            bow.append(cone(0.07, 0.16, (side * 1.25, 0.28, 0.05), "gold", n=4, rot=(0, side * 1.2, 0)))
        bow.append(beam((-1.25, 0.28, 0.05), (1.25, 0.28, 0.05), 0.025, material="bone"))
        bow.append(beam((0, 0.6, 0), (0, -0.55, 0), 0.16, material="timber_dark"))
        bow.append(cone(0.09, 0.3, (0, -0.55, 0), "gold", n=4, rot=(math.pi / 2, 0, 0)))
        bow.append(box(0.22, 0.22, 0.22, (0, 0.1, -0.12), "brass"))
        group(bow, (0, -0.05, DECK + 1.15), (math.radians(8), 0, 0))
        poly([(0, 0), (0.5, 0.05), (0.42, -0.2), (0.5, -0.45), (0, -0.4)], 0.03, (-0.62, -0.62, DECK + 0.65), "cloth_red")


def volley(rank):
    if rank >= 1:
        # Twin String: a short bow on a balcony each side.
        def balcony(side):
            parts = [box(0.42, 0.62, 0.08, (0, 0, 0), "plank"),
                     beam((0, 0, 0), (-side * 0.25, 0, -0.42), 0.08, material="timber_dark")]
            parts.append(longbow(0.32, (side * 0.05, -0.05, 0.25), rot=(math.radians(-60), 0, 0)))
            return group(parts, (side * 0.88, -0.1, DECK + 0.02))
        mirror_x(balcony)
    if rank >= 2:
        # Quickdraw: bristling quivers along the front rail and a winch drum.
        for k in (-0.4, 0, 0.4):
            cyl(0.1, 0.28, (k, -0.62, DECK + 0.08), "leather", n=6)
            for j in (-1, 0, 1):
                beam((k + j * 0.035, -0.62, DECK + 0.3), (k + j * 0.06, -0.66, DECK + 0.6), 0.025, material="plank")
                cone(0.035, 0.08, (k + j * 0.06, -0.66, DECK + 0.6), "cloth_blue", n=3)
        cyl(0.14, 0.5, (0.45, 0.62, DECK + 0.25), "timber_dark", n=8, rot=(0, math.pi / 2, 0))
    if rank >= 3:
        # Arrowstorm: a second stage carrying a fan of five launch tubes in place of the roof.
        stage_z = DECK + 0.62
        for sx in (-1, 1):
            for sy in (-1, 1):
                beam((sx * 0.55, sy * 0.55, DECK + 0.1), (sx * 0.45, sy * 0.45, stage_z), 0.12, material="timber_dark")
        box(1.25, 1.25, 0.12, (0, 0, stage_z), "plank")
        box(0.5, 0.5, 0.35, (0, 0.15, stage_z + 0.1), "timber")
        for k in range(5):
            a = math.radians(-56 + k * 28)
            tube = [cyl(0.09, 0.8, (0, 0, 0), "iron", n=6, top=0.075),
                    cyl(0.1, 0.07, (0, 0, 0.74), "iron_dark", n=6)]
            for j in (-1, 1):
                tube.append(cone(0.035, 0.12, (j * 0.04, 0, 0.82), "cloth_blue", n=3))
            group(tube, (math.sin(a) * 0.25, 0.1, stage_z + 0.3), (0, a, 0), 1.0)
        cone(0.95, 0.32, (0, 0.3, stage_z + 0.1), "roof_green", n=4)
        poly([(0, 0), (0.5, 0.05), (0.42, -0.2), (0.5, -0.45), (0, -0.4)], 0.03, (0.62, -0.62, DECK + 1.1), "cloth_blue")
        cyl(0.03, 0.5, (0.62, -0.62, DECK + 0.65), "timber_dark", n=6)


def build(a, b):
    base(roof=b < 3)
    marksman(a)
    volley(b)
