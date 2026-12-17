# Belfry: a square stone bell tower with an open arched belfry, a bronze bell and a bell-cast slate roof.
# It tolls, it never aims. Carillon (path A, left side, brass and red) gathers ever more bells.
# Knell (path B, right side, iron and blue) grows one heavy dark bell and the hammer that strikes it.
import math
from kit import box, cyl, cone, beam, poly, sphere, rivets, lantern, ivy, moss, rubble, banner, shingle_rows
from heroes._parts import bell

FLOOR = 1.22    # belfry floor
STAGE = 0.86    # height of the open belfry
TOP = FLOOR + STAGE + 0.1  # top of the entablature, where the roof sits


def arch_panel(width, height, r, at, rot=0.0, depth=0.16, material="stone"):
    """A wall panel with a round arch cut from its lower edge; its spring line sits at `at`."""
    pts = [(-width, height), (-width, 0), (-r, 0)]
    pts += [(r * math.cos(t), r * math.sin(t)) for t in (math.pi * (1 - k / 8) for k in range(1, 8))]
    pts += [(r, 0), (width, 0), (width, height)]
    return poly(pts, depth, at, material, rot=(0, 0, rot), bevel=0.015)


def door_shape(w, h):
    """Outline of an arched door `w` half-wide whose straight jambs are `h` tall."""
    return [(-w, 0), (w, 0), (w, h)] + [(w * math.cos(t), h + w * math.sin(t))
                                       for t in (math.pi * k / 8 for k in range(1, 8))] + [(-w, h)]


def base(roof="tall"):
    cyl(0.92, 0.2, (0, 0, 0), "stone_dark", n=8, top=0.86)
    cyl(0.9, 0.06, (0, 0, 0.2), "moss", n=8, top=0.84, bevel=0.01)
    box(1.16, 1.16, FLOOR - 0.28, (0, 0, 0.18), "stone", taper=0.92)
    # Door, a round window and quoins, as on every stone footing in the set.
    poly(door_shape(0.19, 0.36), 0.06, (0, -0.575, 0.18), "timber_dark", bevel=0.01)
    poly(door_shape(0.14, 0.34), 0.04, (0, -0.61, 0.2), "timber", bevel=0.008)
    for z in (0.3, 0.46):  # iron straps across the door leaf
        box(0.26, 0.015, 0.035, (0, -0.635, z), "iron_dark", bevel=0.004)
        rivets([(x, -0.645, z + 0.018) for x in (-0.09, 0.0, 0.09)], r=0.014)
    lantern((-0.3, -0.63, 0.62), glow="fire", scale=0.8)
    box(0.04, 0.1, 0.04, (-0.3, -0.58, 0.6), "iron_dark", bevel=0.0)
    cyl(0.1, 0.05, (0, -0.52, 0.86), "stone_dark", n=8, rot=(math.pi / 2, 0, 0))
    cyl(0.065, 0.05, (0, -0.535, 0.86), "iron_dark", n=8, rot=(math.pi / 2, 0, 0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k, z in enumerate((0.22, 0.48, 0.74)):
                w = 0.22 if k % 2 == 0 else 0.15
                box(w, w, 0.2, (sx * 0.5, sy * 0.5, z), "stone_dark", bevel=0.03)
    box(1.3, 1.3, 0.12, (0, 0, FLOOR - 0.12), "stone_dark")
    # Weathering: moss on the footing, ivy up the front left corner, loose stones.
    for x, y in ((-0.62, -0.55), (0.55, -0.62), (-0.7, 0.35)):
        moss((x, y, 0.24), 0.1)
    ivy([(-0.56, -0.6, z) for z in (0.3, 0.45, 0.6, 0.72)], size=0.05)
    rubble((0, 0, 0.0), 0.95, count=6, seed=7)
    # Open belfry: four piers, an arched panel on each face, a sill and the bell on its headstock.
    for sx in (-1, 1):
        for sy in (-1, 1):
            box(0.22, 0.22, STAGE, (sx * 0.5, sy * 0.5, FLOOR), "stone")
    spring = FLOOR + 0.42
    for k in range(4):
        a = k * math.pi / 2
        arch_panel(0.5, STAGE - 0.42, 0.36, (0.5 * math.sin(a), -0.5 * math.cos(a), spring), a, depth=0.14)
        box(0.8, 0.14, 0.05, (0.5 * math.sin(a), -0.5 * math.cos(a), FLOOR), "stone_dark", rot=(0, 0, a), bevel=0.015)
    # The bell hangs forward in the opening so most of it shows under the front arch.
    beam((-0.5, -0.1, FLOOR + 0.74), (0.5, -0.1, FLOOR + 0.74), 0.09, material="timber_dark")
    bell(0.6, (0, -0.1, FLOOR + 0.12), "bronze")
    box(1.36, 1.36, 0.1, (0, 0, FLOOR + STAGE), "stone_dark")
    if roof == "tall":
        # Bell-cast slate roof: a flared skirt under a steep pyramid, a brass finial.
        cyl(1.04, 0.16, (0, 0, TOP), "roof_slate", n=4, top=0.82, spin=math.pi / 4)
        cone(0.82, 0.78, (0, 0, TOP + 0.16), "roof_slate", n=4)
        shingle_rows(0.82, TOP + 0.16, 0.78, "roof_slate", n=4, rows=3)
        for sx in (-1, 1):  # ridge caps down the hips
            for sy in (-1, 1):
                beam((sx * 0.6, sy * 0.6, TOP + 0.15), (0, 0, TOP + 0.92), 0.05, material="slate", bevel=0.01)
        cyl(0.035, 0.3, (0, 0, TOP + 0.85), "brass", n=6)
        cyl(0.07, 0.04, (0, 0, TOP + 0.9), "brass", n=6)
        sphere(0.07, (0, 0, TOP + 1.17), "brass")
    elif roof == "low":
        # Rank 3 tops: a short flared skirt and a plank deck to carry the new stage.
        cyl(1.04, 0.16, (0, 0, TOP), "roof_slate", n=4, top=0.82, spin=math.pi / 4)
        box(1.12, 1.12, 0.06, (0, 0, TOP + 0.16), "plank", bevel=0.015)


DECK = TOP + 0.22  # top of the low roof's deck


def carillon(rank):
    y = -0.12
    if rank >= 1:
        # Resonance: a bracket off the left pier hung with three small brass chimes.
        beam((-0.62, y, FLOOR + 0.6), (-1.3, y, FLOOR + 0.6), 0.09, material="timber_dark")
        if rank < 2:
            beam((-0.6, y, FLOOR + 0.12), (-0.86, y, FLOOR + 0.56), 0.07, material="timber_dark")
        for k, (x, h) in enumerate(((-0.82, 0.22), (-1.02, 0.2), (-1.2, 0.18))):
            top = FLOOR + 0.56
            beam((x, y, top - 0.06), (x, y, top + 0.02), 0.025, material="iron_dark")
            bell(h, (x, y, top - 0.06 - h * 0.92), "brass", n=8, clapper=None)
        banner((-1.3, y - 0.06, FLOOR + 0.58), 0.16, 0.34, "cloth_red", "gold")
    if rank >= 2:
        # Vespers: the bracket becomes a carillon rack on two posts, a lower beam carrying a pair of bells.
        box(0.26, 0.26, 0.1, (-1.25, y, 0.0), "stone_dark")
        for x in (-0.74, -1.25):
            beam((x, y, 0.08), (x, y, FLOOR + 0.66), 0.1, material="timber")
            box(0.14, 0.14, 0.06, (x, y, FLOOR + 0.66), "brass", bevel=0.015)
        beam((-0.68, y, 1.02), (-1.32, y, 1.02), 0.09, material="timber_dark")
        for x in (-0.86, -1.13):
            bell(0.27, (x, y, 1.0 - 0.27 * 0.92 - 0.02), "brass", n=8, clapper=None)
        beam((-1.25, y, 0.6), (-0.74, y, 0.98), 0.05, material="timber_dark")
    if rank >= 3:
        # Grand Peal: an open lantern with a gold grand bell under a needle spire, small bells at its corners.
        for sx in (-1, 1):
            for sy in (-1, 1):
                box(0.12, 0.12, 0.46, (sx * 0.4, sy * 0.4, DECK), "timber")
                beam((sx * 0.4, sy * 0.4, DECK + 0.4), (sx * 0.6, sy * 0.6, DECK + 0.4), 0.04, material="timber_dark")
                bell(0.15, (sx * 0.6, sy * 0.6, DECK + 0.4 - 0.15 * 0.92 - 0.04), "brass", n=8, clapper=None)
        box(0.98, 0.98, 0.07, (0, 0, DECK + 0.46), "brass")
        bell(0.38, (0, 0, DECK + 0.04), "gold", n=10)
        cone(0.7, 0.6, (0, 0, DECK + 0.53), "roof_slate", n=4)
        shingle_rows(0.7, DECK + 0.53, 0.6, "roof_slate", n=4, rows=2)
        sphere(0.06, (0, 0, DECK + 1.14), "gold")
        rivets([(x, -0.5, DECK + 0.495) for x in (-0.3, -0.1, 0.1, 0.3)], r=0.02, material="gold")


def knell(rank):
    if rank >= 1:
        # Heavy Clapper: a great iron maul leaning on the right wall, its haft bound in blue.
        y, tilt = -0.36, math.radians(-9)
        beam((0.94, y, 0.2), (0.8, y, 1.0), 0.09, material="timber")
        box(0.13, 0.12, 0.22, (0.9, y, 0.4), "cloth_blue", rot=(0, tilt, 0), bevel=0.015)
        box(0.42, 0.28, 0.26, (0.79, y, 0.94), "iron", rot=(0, tilt, 0))
        for dx in (-0.22, 0.22):  # striking faces
            box(0.05, 0.31, 0.29, (0.79 + dx, y, 0.94 + dx * 0.16), "iron_dark", rot=(0, tilt, 0), bevel=0.01)
        rivets([(0.79 + dx, y - 0.145, 1.07 + dx * 0.16) for dx in (-0.1, 0.1)], r=0.018)
    if rank >= 2:
        # Dirge: an iron arm out of the right arch, a dark bell hung beneath it on chains.
        y = 0.02
        beam((0.6, y, FLOOR + 0.62), (1.32, y, FLOOR + 0.62), 0.11, material="iron")
        beam((0.6, y, FLOOR + 0.24), (0.86, y, FLOOR + 0.58), 0.08, material="iron")
        box(0.16, 0.16, 0.16, (1.3, y, FLOOR + 0.57), "iron_dark", bevel=0.015)
        for dx in (-0.08, 0.08):
            beam((1.12 + dx, y, FLOOR + 0.6), (1.12, y, FLOOR + 0.42), 0.03, material="iron_dark")
        bell(0.4, (1.12, y, FLOOR + 0.42 - 0.4 * 0.92), "iron_dark", n=10, clapper="iron")
        rivets([(x, y - 0.06, FLOOR + 0.66) for x in (0.72, 0.9, 1.08)], r=0.02)
        banner((1.33, y - 0.1, FLOOR + 0.52), 0.12, 0.3, "cloth_blue", "iron")
    if rank >= 3:
        # Requiem: a black funeral bell in a massive iron frame with a striking hammer.
        for sx in (-1, 1):
            beam((sx * 0.6, -0.3, DECK), (sx * 0.5, 0, DECK + 1.0), 0.13, material="timber_dark")
            beam((sx * 0.6, 0.3, DECK), (sx * 0.5, 0, DECK + 1.0), 0.13, material="timber_dark")
            box(0.2, 0.2, 0.2, (sx * 0.5, 0, DECK + 0.92), "iron")
        beam((-0.7, 0, DECK + 1.02), (0.7, 0, DECK + 1.02), 0.16, material="iron")
        rivets([(x, -0.085, DECK + 1.02) for x in (-0.3, -0.15, 0.15, 0.3)], r=0.022)
        bell(0.86, (0, 0, DECK + 0.1), "iron_dark", n=12, clapper="iron")
        # Hammer on the right leg, its head against the bell's flank.
        beam((0.56, -0.16, DECK + 0.78), (0.46, -0.24, DECK + 0.36), 0.06, material="timber_dark")
        box(0.16, 0.22, 0.16, (0.46, -0.24, DECK + 0.28), "iron", bevel=0.02)
        banner((-0.6, -0.26, DECK + 0.86), 0.14, 0.4, "cloth_blue", "iron")


def build(a, b):
    base("low" if max(a, b) >= 3 else "tall")
    carillon(a)
    knell(b)
