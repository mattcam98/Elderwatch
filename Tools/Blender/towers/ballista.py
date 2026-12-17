# Ballista: a low square stone redoubt with a slate-roofed stair turret, a siege ballista on a
# turntable aimed down the lane. Piercer (path A) grows longer iron-shod arms and a giant lance.
# Winch (path B) adds a windlass, a second rail and finally a sled racked with five bolts in a fan.
import math
from mathutils import Vector
from kit import (box, cyl, cone, beam, poly, group, rivets, lantern, moss, rubble, barrel, crate, banner)

WALL = 0.98  # top of the redoubt's stone
PLAT = 1.04  # plank deck the turret turns on
YAW = math.radians(-34)  # aim down the lane, a little to the left
PITCH = math.radians(-6)  # nose up


def seg(a, b, r0, r1=None, material="timber_dark", n=8):
    """Round rod from point a to point b."""
    a, b = Vector(a), Vector(b)
    ob = cyl(r0, (b - a).length, (0, 0, 0), material, n=n, top=r0 if r1 is None else r1,
             bevel=min(0.015, r0 * 0.3))
    ob.rotation_mode = "QUATERNION"
    ob.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
    ob.location = a
    return ob


def wheel(r, at, material="iron", hub="timber_dark", spokes=6, w=0.06):
    """A spoked wheel standing in the YZ plane, turning about X."""
    x, y, z = at
    parts = [seg((x - 0.06, y, z), (x + 0.06, y, z), r * 0.22, material=hub)]
    rim = [(x, y + math.cos(2 * math.pi * k / 8) * r, z + math.sin(2 * math.pi * k / 8) * r) for k in range(8)]
    for k in range(8):
        parts.append(beam(rim[k], rim[(k + 1) % 8], w, material=material))
    for k in range(spokes):
        a = 2 * math.pi * k / spokes + 0.3
        parts.append(beam((x, y, z), (x, y + math.cos(a) * r * 0.95, z + math.sin(a) * r * 0.95), w * 0.6,
                          material="timber"))
    return parts


def rail(z=0.0, span=0.62, metal="iron", heavy=False, head=1.0, fletch="bone", length=1.0, arm="timber", frame=True):
    """One firing rail in local space aiming −Y: stock, torsion frame, swept arms, string and a loaded bolt."""
    p = [box(0.22, 1.36, 0.14, (0, 0.12, z - 0.07), "plank"),
         box(0.07, 1.2, 0.02, (0, 0.06, z + 0.065), "timber_dark", bevel=0.005),
         box(0.66, 0.18, 0.36, (0, -0.42, z - 0.15), "timber_dark") if frame else
         box(0.56, 0.14, 0.12, (0, -0.42, z - 0.06), metal)]
    for s in (-1, 1):
        if frame:
            p.append(cyl(0.075, 0.44, (s * 0.24, -0.42, z - 0.18), "leather", n=8))
            for cz in (z - 0.2, z + 0.22):
                p.append(cyl(0.095, 0.05, (s * 0.24, -0.42, cz), metal, n=8, bevel=0.01))
        root = Vector((s * 0.24, -0.44, z + 0.05))
        mid = Vector((s * (0.24 + span * 0.55), -0.38, z + 0.07))
        tip = Vector((s * (0.24 + span), -0.16, z + 0.05))
        p.append(beam(root, mid, 0.11 if heavy else 0.095, material=arm))
        p.append(beam(mid, tip, 0.095 if heavy else 0.08, material=arm))
        if heavy:
            # Iron shoes along each arm.
            p.append(beam(root.lerp(mid, 0.25), root.lerp(mid, 0.85), 0.115, material=metal))
            p.append(beam(mid.lerp(tip, 0.2), mid.lerp(tip, 0.6), 0.1, material=metal))
        p.append(cone(0.06, 0.14, tuple(tip), metal, n=4, rot=(0, -s * 1.2, 0)))
        p.append(beam(tip, (0, 0.42, z + 0.07), 0.022, material="bone"))
    # The bolt: shaft, iron head and fletching.
    front = -0.8 * length
    p.append(beam((0, 0.4, z + 0.1), (0, front, z + 0.1), 0.055 * head, material="plank"))
    p.append(cone(0.07 * head, 0.22 * head, (0, front, z + 0.1), metal, n=4, rot=(math.pi / 2, 0, 0)))
    for s in (-1, 1):
        p.append(poly([(0, 0), (s * 0.09, 0.02), (s * 0.09, 0.14), (0, 0.2)], 0.015, (0, 0.18, z + 0.1), fletch,
                      rot=(-math.pi / 2, 0, 0)))
    p.append(box(0.12, 0.12, 0.09, (0, 0.44, z + 0.03), metal, bevel=0.01))  # trigger claw
    return p


def winch(z=0.0, metal="iron"):
    p = [seg((-0.24, 0.7, z), (0.24, 0.7, z), 0.09, material="timber_dark")]
    for s in (-1, 1):
        p.append(cyl(0.11, 0.04, (s * 0.24, 0.7, z), metal, n=8, rot=(0, math.pi / 2, 0), bevel=0.008))
        p.append(beam((s * 0.27, 0.7, z), (s * 0.27, 0.7 + 0.12, z + 0.2), 0.04, material=metal))
    return p


def turret(parts, lift=0.0, post=0.34):
    """Turntable, pedestal and a pitched weapon group, turned to aim down the lane."""
    t = [cyl(0.4, 0.08, (0, 0, 0), "stone_cool", n=12),
         cyl(0.42, 0.04, (0, 0, 0.02), "iron", n=12, bevel=0.01),
         box(0.34, 0.4, post + lift, (0, 0.06, 0.1), "timber", taper=0.8 if lift else 1.0)]
    if lift:
        for z in (0.2, 0.2 + lift * 0.6):
            t.append(box(0.36 - z * 0.08, 0.42 - z * 0.08, 0.05, (0, 0.06, z), "iron_dark", bevel=0.01))
    t += rivets([(math.cos(a) * 0.43, math.sin(a) * 0.43, 0.04) for a in (0.4, 1.6, 2.8, 4.0, 5.2)], 0.025)
    for s in (-1, 1):
        t.append(beam((s * 0.3, 0.06, 0.08), (s * 0.15, 0.06, 0.08 + post + lift), 0.07, material="timber_dark"))
    t.append(group(parts, (0, 0.06, 0.1 + post + lift + 0.07), (PITCH, 0, 0)))
    return group(t, (0, -0.12, PLAT), (0, 0, YAW), 1.3)


def base():
    # Square footing and a battered stone redoubt with quoins.
    box(1.86, 1.86, 0.18, (0, 0, 0), "stone_dark", taper=0.95)
    box(1.76, 1.76, 0.05, (0, 0, 0.18), "moss", bevel=0.01)
    box(1.56, 1.56, WALL - 0.16, (0, 0, 0.16), "stone", taper=0.9)
    box(1.52, 1.52, 0.1, (0, 0, WALL - 0.04), "stone_dark", bevel=0.02)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for k, z in enumerate((0.2, 0.44, 0.68)):
                w = 0.26 if k % 2 == 0 else 0.18
                f = 1 - 0.1 * (z - 0.16) / (WALL - 0.16)
                box(w, w, 0.22, (sx * 0.74 * f, sy * 0.74 * f, z), "stone_dark", bevel=0.03)
    # Merlons: corners and flanks, the front left open as the embrasure.
    for x, y in ((-0.64, -0.64), (0.64, -0.64), (-0.64, 0.0), (0.64, 0.0), (0.0, 0.64), (0.64, 0.64)):
        box(0.28, 0.28, 0.26, (x, y, WALL + 0.04), "stone")
        cone(0.23, 0.12, (x, y, WALL + 0.3), "roof_slate", n=4)  # slate caps carry the family roof colour
    box(1.34, 1.34, 0.06, (0, 0, WALL), "plank", bevel=0.01)
    # Iron-strapped gate with rivets, a lantern and a slate banner.
    y = -0.78 * (1 - 0.1 * 0.3 / (WALL - 0.16))
    box(0.46, 0.06, 0.52, (0, y + 0.02, 0.18), "timber_dark", bevel=0.01)
    box(0.36, 0.07, 0.44, (0, y, 0.2), "timber", bevel=0.01)
    for z in (0.3, 0.5):
        box(0.38, 0.02, 0.04, (0, y - 0.04, z), "iron_dark", bevel=0.005)
    rivets([(x, y - 0.05, z + 0.02) for z in (0.3, 0.5) for x in (-0.13, 0, 0.13)], 0.018)
    box(0.5, 0.1, 0.08, (0, y, 0.68), "stone_dark", bevel=0.02)  # lintel
    # A slate hood over the gate on two iron brackets.
    poly([(-0.3, 0), (0.3, 0), (0, 0.22)], 0.3, (0, y - 0.12, 0.77), "roof_slate", bevel=0.015)
    for s in (-1, 1):
        beam((s * 0.2, y - 0.02, 0.66), (s * 0.2, y - 0.2, 0.78), 0.03, material="iron_dark")
    lantern((0.36, y - 0.1, 0.56), scale=0.9)
    box(0.04, 0.14, 0.03, (0.36, y - 0.04, 0.78), "iron_dark", bevel=0.005)
    # Arrow slits on the flanks.
    for s in (-1, 1):
        box(0.05, 0.14, 0.2, (s * 0.74, -0.25, 0.5), "iron_dark", bevel=0.01)
    # Stair turret at the back left under a slate roof with a finial.
    tx, ty = -0.6, 0.62
    # Kept low so every weapon, even the raised rank-3 ones, swings clear above it.
    box(0.6, 0.6, 1.2, (tx, ty, 0.14), "stone", taper=0.96)
    box(0.68, 0.68, 0.08, (tx, ty, 1.3), "stone_dark", bevel=0.02)
    box(0.06, 0.04, 0.14, (tx, ty - 0.3, 1.12), "iron_dark", bevel=0.01)
    cone(0.56, 0.4, (tx, ty, 1.38), "roof_slate", n=4)
    cyl(0.025, 0.12, (tx, ty, 1.72), "iron_dark", n=6)
    cone(0.045, 0.06, (tx, ty, 1.82), "iron", n=4)
    # Clutter: a barrel and a crate of spare staves by the gate, moss and rubble.
    barrel((-0.62, -1.02, 0.0), 0.12, 0.28)
    crate((0.42, -1.04, 0.0), 0.2, 0.3)
    for a in (-2.4, -0.5, 1.2, 2.6):
        moss((math.cos(a) * 0.86, math.sin(a) * 0.86, 0.2), 0.12)
    rubble((0, 0, 0), 1.0, 6, seed=11)


def build(a, b):
    base()
    metal = "brass" if a >= 2 and b < 2 else "iron"
    cloth = "cloth_red" if a >= 2 else "cloth_blue" if b >= 2 else "slate"
    y = -0.78 * (1 - 0.1 * 0.3 / (WALL - 0.16))
    banner((-0.4, y - 0.03, 0.88), 0.2, 0.28, cloth, "brass" if a >= 2 else "iron")
    # Weapon: the rank-3 pieces replace the standard ballista.
    if b >= 3:
        turret(barrage(a), lift=0.4, post=0.3)
    elif a >= 3:
        turret(lance(), lift=0.42)
    else:
        parts = rail(span=0.84 if a >= 2 else 0.62, metal=metal, heavy=a >= 2, head=1.35 if a >= 1 else 1.0,
                     fletch="cloth_red" if a >= 2 else "bone")
        parts += winch(0.0, metal)
        if b >= 2:
            # Twin Rails: a second rail above the first on iron uprights.
            parts += rail(0.34, span=0.6, metal="iron", fletch="cloth_blue", arm="iron", frame=False)
            for y in (-0.42, 0.3):
                for s in (-1, 1):
                    parts.append(box(0.05, 0.05, 0.3, (s * 0.15, y, 0.06), "iron"))
        turret(parts)
    if a >= 1:
        forge()
    if b >= 1:
        windlass()


def forge():
    """Iron Heads: a smith's anvil on a stump and a glowing brazier at the left flank, new heads cooling."""
    x, y = -1.08, -0.22
    cyl(0.14, 0.24, (x + 0.02, y + 0.26, 0), "iron_dark", n=8, top=0.17)
    cyl(0.1, 0.03, (x + 0.02, y + 0.26, 0.22), "fire", n=8, bevel=0)
    for k in range(3):
        cone(0.045, 0.16, (x + 0.05 * (k - 1), y + 0.26, 0.2), "iron", n=4, rot=(0.35 * (k - 1), 0.3, 0))
    cyl(0.15, 0.26, (x, y - 0.26, 0), "bark", n=8)
    box(0.14, 0.28, 0.08, (x, y - 0.26, 0.26), "iron_dark", bevel=0.015)
    box(0.24, 0.32, 0.07, (x, y - 0.26, 0.34), "iron", bevel=0.015)
    cone(0.05, 0.14, (x, y - 0.42, 0.37), "iron", n=4, rot=(math.pi / 2, 0, 0))


def windlass():
    """Windlass: a great spoked crane wheel at the right corner, roped up to the deck."""
    x, y, z = 1.0, -0.7, 0.5
    for s in (-1, 1):
        beam((x + s * 0.2, y + 0.12, 0), (x, y + 0.12, z + 0.05), 0.07, material="timber_dark")
    seg((x, y + 0.16, z), (x, y - 0.1, z), 0.045, material="iron")
    parts = wheel(0.36, (0, 0, 0), "iron", spokes=6, w=0.065)
    parts.append(cyl(0.06, 0.05, (0.06, 0, 0), "cloth_blue", n=8, rot=(0, math.pi / 2, 0), bevel=0.01))
    group(parts, (x, y - 0.02, z), (0, 0, math.pi / 2))
    beam((x - 0.1, y + 0.02, z + 0.1), (0.64, -0.5, PLAT + 0.08), 0.02, material="thatch")


def lance():
    """Lance: a great siege ballista with iron-plated arms and a lance-headed bolt."""
    p = rail(span=1.0, metal="brass", heavy=True, head=1.9, fletch="cloth_red", length=1.2)
    p += winch(0.0, "brass")
    p.append(poly([(0, 0), (0.22, 0), (0.2, -0.34), (0.11, -0.28), (0, -0.36)], 0.02, (0.11, -0.3, 0.0),
                  "cloth_red"))
    return p


def barrage(a):
    """Barrage: a raised sled racked with five heavy bolts in a shallow fan behind one wide iron bow."""
    p = [box(0.96, 1.0, 0.06, (0, 0.1, -0.12), "timber_dark"),
         box(1.1, 0.12, 0.14, (0, -0.42, -0.12), "iron"),
         box(1.1, 0.1, 0.12, (0, 0.62, -0.12), "iron")]
    for s in (-1, 1):
        p.append(box(0.1, 1.14, 0.12, (s * 0.52, 0.1, -0.12), "iron"))
    p += rivets([(x, -0.49, -0.05) for x in (-0.44, -0.22, 0, 0.22, 0.44)], 0.022)
    for k in range(5):
        ang = math.radians(-18 + 9 * k)
        d = Vector((math.sin(ang), -math.cos(ang), 0))
        back = Vector((0, 0.58, 0.04)) + Vector((-d.y, d.x, 0)) * 0.0 + Vector(((k - 2) * 0.06, 0, 0))
        tip = back + d * 1.22
        p.append(beam(back, tip, 0.065, material="plank"))
        head = cone(0.085, 0.26, (0, 0, 0), "iron", n=4)
        head.rotation_mode = "QUATERNION"
        head.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(d)
        head.location = tip
        p.append(head)
        for s in (-1, 1):
            p.append(poly([(0, 0), (s * 0.08, 0.02), (s * 0.08, 0.12), (0, 0.16)], 0.015,
                          tuple(back + d * 0.04 + Vector((0, 0, 0.03))), "cloth_blue", rot=(-math.pi / 2, 0, ang)))
    # One wide iron bow spans the rack, drums at its flanks.
    for s in (-1, 1):
        p.append(beam((s * 0.1, -0.5, 0.1), (s * 0.6, -0.4, 0.12), 0.1, material="iron"))
        p.append(beam((s * 0.6, -0.4, 0.12), (s * 0.84, -0.12, 0.1), 0.08, material="iron"))
        p.append(cone(0.06, 0.14, (s * 0.84, -0.12, 0.1), "iron_dark", n=4, rot=(0, -s * 1.2, 0)))
        p.append(beam((s * 0.84, -0.12, 0.1), (0, 0.6, 0.1), 0.022, material="bone"))
        p.append(seg((s * 0.52, 0.3, 0.02), (s * 0.66, 0.3, 0.02), 0.14, material="timber_dark"))
        p.append(cyl(0.16, 0.04, (s * 0.66, 0.3, 0.02), "iron", n=8, rot=(0, math.pi / 2, 0), bevel=0.008))
    p.append(box(0.3, 0.22, 0.24, (0, -0.52, -0.08), "iron_dark"))
    p.append(poly([(0, 0), (0.24, 0), (0.22, -0.32), (0.12, -0.26), (0, -0.34)], 0.02, (-0.12, 0.68, 0.0), "cloth_blue"))
    return p
