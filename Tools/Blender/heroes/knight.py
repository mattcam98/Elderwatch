# Mara, the Warden (the only hero portrait): blue and gold plate, a lion shield on her left arm, a raised sword, a blue plume.
import math
from kit import box, cyl, sphere, poly, beam, rivets, group, gem
from heroes._parts import lathe, limb, plinth, figure, collect, tone

FRAME = (176, 192, 1.7, 18)
FRAMES = 1
SHADOW = 0.6

STEEL = "hero_steel"
SKIN = "hero_skin"


def head():
    sphere(0.22, (0, -0.02, 1.06), SKIN, sub=2, scale=(1, 0.95, 0.95))
    for sx in (-1, 1):
        box(0.05, 0.03, 0.07, (sx * 0.08, -0.21, 1.03), "iron_dark", bevel=0.008)   # eyes
        box(0.08, 0.02, 0.022, (sx * 0.085, -0.215, 1.1), "timber_dark", rot=(0, sx * 0.3, 0), bevel=0.004)  # brows
        box(0.05, 0.14, 0.18, (sx * 0.21, -0.06, 0.92), STEEL, bevel=0.015)  # cheek guards
    box(0.06, 0.02, 0.015, (0, -0.215, 0.94), "timber_dark", bevel=0.0)  # a set mouth
    # Open-faced helm: a dome with a gold brim and crest, the face left clear for a chibi read.
    lathe([(0.255, 0), (0.26, 0.08), (0.235, 0.18), (0.15, 0.28), (0, 0.32)], (0, 0.01, 1.14), STEEL, n=10)
    cyl(0.267, 0.045, (0, 0.01, 1.12), "gold", n=10, bevel=0.01)
    box(0.05, 0.42, 0.06, (0, 0.02, 1.41), "gold", bevel=0.015)
    rivets([(sx * 0.19, -0.17, 1.145) for sx in (-1, 1)], r=0.02, material="gold")
    # Horsehair plume streaming back and to the left.
    for root, tip, r in (((0, 0.08, 1.44), (-0.06, 0.42, 1.6), 0.085), ((0, 0.12, 1.42), (-0.16, 0.5, 1.44), 0.08),
                         ((0, 0.16, 1.38), (-0.2, 0.46, 1.26), 0.07), ((0, 0.04, 1.44), (0.06, 0.34, 1.62), 0.06)):
        limb(root, tip, r, 0.015, "cloth_blue", n=6)


def body():
    # Legs, armoured boots and gold knee cops.
    for sx, fy in ((-1, -0.06), (1, 0.06)):
        foot = (sx * 0.19, fy, 0.12)
        limb((sx * 0.1, 0, 0.44), (foot[0], fy, 0.2), 0.08, 0.07, STEEL)
        box(0.15, 0.24, 0.1, (foot[0], fy - 0.03, 0.11), STEEL, bevel=0.03)
        sphere(0.045, (sx * 0.145, fy - 0.075, 0.33), "gold")
    # Blue skirt, tassets with a gold hem, belt, buckle, pouch.
    cyl(0.2, 0.08, (0, 0, 0.36), "cloth_blue", n=10, top=0.19)
    cyl(0.24, 0.15, (0, 0, 0.4), STEEL, n=10, top=0.19)
    cyl(0.245, 0.03, (0, 0, 0.4), "gold", n=10, top=0.24, bevel=0.005)
    cyl(0.205, 0.05, (0, 0, 0.54), "leather", n=10, bevel=0.01)
    box(0.07, 0.03, 0.06, (0, -0.205, 0.535), "gold", bevel=0.008)
    box(0.1, 0.07, 0.1, (0.15, -0.14, 0.45), "leather", rot=(0, 0, 0.5), bevel=0.015)
    # Breastplate with a gold gorget and a lion-gold boss.
    lathe([(0.18, 0), (0.22, 0.1), (0.235, 0.21), (0.2, 0.31)], (0, 0, 0.56), STEEL, n=10)
    cyl(0.16, 0.06, (0, 0, 0.84), "gold", n=10, top=0.13)
    gem(0.05, 0.1, (0, -0.225, 0.66), "gold", n=4, rot=(math.pi / 2, 0, 0))
    # Cape behind the shoulders.
    poly([(-0.22, 0.86), (0.22, 0.86), (0.34, 0.26), (0.12, 0.3), (-0.06, 0.24), (-0.32, 0.3)], 0.04,
         (0, 0.2, 0), "cloth_blue", rot=(-0.12, 0, 0), bevel=0.01)
    # Empty scabbard on the left hip.
    limb((-0.2, 0.06, 0.52), (-0.3, 0.22, 0.2), 0.035, 0.03, "leather", n=6)
    sphere(0.035, (-0.3, 0.22, 0.2), "gold")


def arms():
    # Pauldrons with gold rims and rivets.
    for sx in (-1, 1):
        sphere(0.135, (sx * 0.26, 0, 0.82), STEEL, sub=2, scale=(1, 1, 0.8))
        cyl(0.14, 0.03, (sx * 0.26, 0, 0.76), "gold", n=10, bevel=0.005)
        rivets([(sx * 0.26, -0.12, 0.85), (sx * 0.34, -0.08, 0.83)], r=0.017, material="gold")
    # Sword arm (right) raised; shield arm (left) braced forward.
    r_sh, r_el, r_ha = (0.28, 0, 0.78), (0.42, -0.06, 0.64), (0.42, -0.2, 0.72)
    limb(r_sh, r_el, 0.07, 0.065, STEEL)
    limb(r_el, r_ha, 0.065, 0.06, STEEL)
    sphere(0.08, r_ha, STEEL, sub=1)
    l_sh, l_el, l_ha = (-0.28, 0, 0.78), (-0.38, -0.1, 0.62), (-0.3, -0.24, 0.62)
    limb(l_sh, l_el, 0.07, 0.065, STEEL)
    limb(l_el, l_ha, 0.065, 0.06, STEEL)
    sphere(0.08, l_ha, STEEL, sub=1)
    sword(r_ha)
    shield((-0.34, -0.33, 0.6))


def sword(hand):
    parts = [limb((0, 0, -0.1), (0, 0, 0.05), 0.032, 0.03, "leather", n=6),
             sphere(0.045, (0, 0, -0.12), "gold"),
             box(0.28, 0.06, 0.05, (0, 0, 0.05), "gold", bevel=0.012),
             sphere(0.03, (0, -0.03, 0.075), "cloth_blue"),
             poly([(-0.045, 0), (0.045, 0), (0.04, 0.56), (0, 0.66), (-0.04, 0.56)], 0.025, (0, 0, 0.09), STEEL,
                  bevel=0.006),
             box(0.012, 0.03, 0.46, (0, 0, 0.13), "iron", bevel=0.0)]  # fuller
    group(parts, hand, rot=(0.25, 0.45, 0))


def shield(at):
    heater = [(-0.22, 0.24), (0.22, 0.24), (0.22, 0.02), (0.13, -0.16), (0, -0.27), (-0.13, -0.16), (-0.22, 0.02)]
    parts = [poly([(x * 1.12, z * 1.1) for x, z in heater], 0.05, (0, 0.02, 0), "gold", bevel=0.01),
             poly(heater, 0.05, (0, -0.005, 0), "cloth_blue", bevel=0.008),
             # Lion: a gold mane, a brass face, dark eyes.
             cyl(0.09, 0.03, (0, -0.03, 0.03), "gold", n=10, rot=(math.pi / 2, 0, 0), bevel=0.006),
             sphere(0.065, (0, -0.06, 0.03), "brass", sub=1, scale=(1, 0.6, 1.1)),
             box(0.025, 0.02, 0.025, (-0.025, -0.095, 0.05), "iron_dark", bevel=0.0),
             box(0.025, 0.02, 0.025, (0.025, -0.095, 0.05), "iron_dark", bevel=0.0),
             box(0.03, 0.02, 0.02, (0, -0.1, 0.01), "timber_dark", bevel=0.0)]
    for k in range(9):  # spiky mane
        a = 2 * math.pi * k / 9
        parts.append(limb((math.cos(a) * 0.07, -0.05, 0.03 + math.sin(a) * 0.07),
                          (math.cos(a) * 0.15, -0.05, 0.03 + math.sin(a) * 0.15), 0.035, 0.0, "gold", n=4))
    parts += rivets([(x, -0.04, z) for x, z in ((-0.2, 0.22), (0.2, 0.22), (0, -0.24))], r=0.02, material="gold")
    group(parts, at, rot=(0.1, 0, -0.45))


def build(frame):
    tone(STEEL, 0xB4BCC8, "metal", metal=True)
    tone(SKIN, 0xE8B48E, "cloth")
    plinth()
    figure(collect(lambda: (head(), body(), arms())))
