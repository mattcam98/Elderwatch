# Projectiles, one per frame, pointing +X (the game rotates them to the flight direction).
# Tools/fx.py crops, outlines and saves each as Game/Art/shot-<name>.png.
import math
import random

import kit

FRAME = (192, 192, 1.4, 96)  # origin in the middle of the frame
NAMES = ["arrow", "volley", "bolt", "lance", "ember", "shell", "barb", "meteor"]
FRAMES = len(NAMES)
SHADOW = 0
Z = 0.0  # flight height; the camera sees each shot from the gameplay angle


def _fins(x, colours, length=0.16, height=0.05, n=3):
    """Fletching: thin vanes round the shaft near the tail."""
    parts = []
    for k in range(n):
        a = k / n * 2 * math.pi + 0.4
        vane = kit.poly([(0, 0), (length, 0), (length * 0.35, height)], 0.006, material=colours[k % len(colours)])
        # Turn each vane round the shaft axis (X).
        parts.append(kit.group([vane], at=(x, 0, Z), rot=(a, 0, 0)))
    return parts


def _shaft(x0, x1, r, material="plank"):
    return kit.beam((x0, 0, Z), (x1, 0, Z), w=r * 2, material=material, bevel=0.004)


def arrow():
    _shaft(-0.48, 0.36, 0.024)
    kit.cone(0.05, 0.15, (0.36, 0, Z), "iron", n=4, rot=(0, math.pi / 2, 0), bevel=0.004)
    kit.cyl(0.02, 0.02, (0.35, 0, Z), "brass", n=6, rot=(0, math.pi / 2, 0), bevel=0.0)
    _fins(-0.46, ["cloth_green", "ivory"], length=0.22, height=0.1)
    kit.cyl(0.018, 0.025, (-0.5, 0, Z), "timber_dark", n=6, rot=(0, math.pi / 2, 0), bevel=0.0)


def volley():
    # Shorter and darker, with a flat broadhead and blue fletching.
    _shaft(-0.4, 0.3, 0.026, "timber_dark")
    kit.poly([(0, -0.07), (0.18, 0), (0, 0.07), (0.04, 0)], 0.012, at=(0.3, 0, Z), material="iron")
    for x in (0.27, -0.28):
        kit.cyl(0.021, 0.018, (x, 0, Z), "brass", n=6, rot=(0, math.pi / 2, 0), bevel=0.0)
    _fins(-0.38, ["cloth_blue", "bone"], length=0.2, height=0.1)


def bolt():
    _shaft(-0.5, 0.34, 0.032, "plank")
    kit.cone(0.06, 0.16, (0.34, 0, Z), "iron", n=4, rot=(0, math.pi / 2, 0), bevel=0.006)
    for x in (0.3, 0.0, -0.3):
        kit.cyl(0.038, 0.03, (x, 0, Z), "iron_dark", n=8, rot=(0, math.pi / 2, 0), bevel=0.0)
    for k in range(4):
        fin = kit.poly([(0, 0), (0.22, 0), (0.05, 0.08)], 0.01, material="timber")
        kit.group([fin], at=(-0.5, 0, Z), rot=(k * math.pi / 2 + math.pi / 4, 0, 0))


def lance():
    _shaft(-0.55, 0.22, 0.045, "timber_dark")
    kit.gem(0.075, 0.36, (0.22, 0, Z), "iron", n=4, rot=(0, math.pi / 2, 0))
    kit.cyl(0.06, 0.06, (0.2, 0, Z), "brass", n=8, rot=(0, math.pi / 2, 0), bevel=0.006)
    for x in (-0.05, -0.32):
        kit.cyl(0.052, 0.04, (x, 0, Z), "brass", n=8, rot=(0, math.pi / 2, 0), bevel=0.0)
    kit.rivets([(0.2, -0.06, Z), (-0.05, -0.052, Z)], r=0.012, material="gold")
    streamer = kit.poly([(0, 0), (-0.28, 0.03), (-0.22, -0.04), (-0.34, -0.09), (-0.02, -0.05)], 0.008,
                        material="cloth_red")
    kit.group([streamer], at=(0.12, -0.05, Z))


def _molten_rock(r, seed, glow="fire"):
    """A dark craggy rock; a slightly smaller molten core turned the other way glows through its seams."""
    random.seed(seed)
    rock = kit.sphere(r, (0, 0, Z), "ember_rock", sub=1)
    for v in rock.data.vertices:
        v.co *= random.uniform(0.9, 1.12)
    core = kit.sphere(r * 0.96, (0, 0, Z), glow, sub=1)
    # Tower fire is tuned for small windows; on a whole face it clips to flat yellow, so dim it here.
    core.data.materials[0].node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = 1.7
    core.rotation_euler = (0.6, 0.35, 0.9)


def ember():
    _molten_rock(0.24, 3)


def meteor():
    _molten_rock(0.42, 11)


def shell():
    kit.sphere(0.22, (0, 0, Z), "iron_dark", sub=2)
    kit.cyl(0.226, 0.06, (0, 0, Z - 0.03), "brass", n=12, bevel=0.0)
    kit.rivets([(math.cos(a) * 0.226, math.sin(a) * 0.226, Z) for a in (4.4, 4.9, 5.4)], r=0.018, material="gold")
    kit.cyl(0.035, 0.1, (0.05, 0, Z + 0.2), "timber_dark", n=6, rot=(0, 0.3, 0), bevel=0.0)
    kit.sphere(0.045, (0.09, 0, Z + 0.31), "fire_core", sub=1)


def barb():
    # A hooked briar thorn: dark bark base, bone tip, one curled leaf and a bead of blight.
    kit.cone(0.12, 0.42, (-0.26, 0, Z), "bark", n=5, rot=(0, math.pi / 2, 0), bevel=0.006)
    kit.cone(0.05, 0.2, (0.1, 0, Z), "bone", n=5, rot=(0, math.pi / 2 - 0.25, 0), bevel=0.003)
    leaf = kit.poly([(0, 0), (0.1, 0.04), (0.18, 0), (0.1, -0.03)], 0.006, material="leaf_light")
    kit.group([leaf], at=(-0.12, -0.04, Z + 0.05), rot=(0.4, 0, 0.6))
    kit.sphere(0.03, (-0.02, -0.05, Z + 0.04), "blight", sub=1)


def build(f):
    globals()[NAMES[f]]()
