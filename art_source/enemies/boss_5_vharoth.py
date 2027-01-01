"""Vharoth, the Ashen Wyrm. The fire under the mountain, and what is left of a
dragon around it. It walks on the wrists of its wings. The cracks in its skin
get brighter as it dies."""
import math
import random

from mathutils import Vector

from body_kit import blade, box, limb, loft, ring, spike, turned
from boss_kit import Rig

ASH, COAL, SCALE, HORN = "3B3434", "231E1F", "57494A", "9A8D7C"
SKIN, EMBER, HOT = "5B1D16", "FF7424", "FFC05A"


def build():
    rig = Rig("vharoth")
    ahead = turned(x=-90)
    skin = lambda band, at: COAL if at.z < 1.0 else (SCALE if at.z > 1.42 else ASH)
    rig.joint("pelvis", (0, -0.45, 1.05))
    rig.joint("chest", (0, -0.05, 1.15), "pelvis")
    rig.add("pelvis", loft([ring((0, y, z), w, h, 9, ahead) for y, z, w, h in ((-0.95, 0.98, 0.12, 0.13), (-0.70, 1.02, 0.23, 0.24), (-0.35, 1.08, 0.27, 0.29), (0.0, 1.12, 0.29, 0.31))]), skin)
    rig.add("chest", loft([ring((0, y, z), w, h, 9, ahead) for y, z, w, h in ((-0.10, 1.12, 0.29, 0.31), (0.20, 1.20, 0.36, 0.38), (0.48, 1.26, 0.31, 0.33), (0.66, 1.32, 0.18, 0.20))]), skin)
    _cracks(rig)
    _neck(rig)
    _head(rig)
    _wings(rig)
    _legs(rig)
    _tail(rig)
    for n in range(7):
        y = 0.52 - n * 0.2
        z = 1.55 - abs(n - 1.5) * 0.045
        rig.add("chest" if n < 3 else "pelvis", spike((0, y, z - 0.05), (0, y - 0.16, z + 0.24 - n * 0.015), 0.06), HORN if n % 2 else SCALE)
    return rig


def _cracks(rig):
    """Belly plates with the fire behind them."""
    for n in range(5):
        y = 0.52 - n * 0.17
        rig.add("chest" if n < 3 else "pelvis", box((0, y, 0.90 - (0.05 if 0 < n < 3 else 0.0)), (0.34, 0.11, 0.10), turned(x=8), 1.25), EMBER, glow=0.75)
        rig.add("chest" if n < 3 else "pelvis", box((0, y - 0.085, 0.885 - (0.05 if 0 < n < 3 else 0.0)), (0.40, 0.075, 0.11), turned(x=8), 1.2), COAL)
    rng = random.Random(3)
    for n in range(9):
        y, z = rng.uniform(-0.5, 0.45), rng.uniform(1.05, 1.36)
        rig.add_pair("chest" if y > -0.05 else "pelvis", box((0.32 if y > 0 else 0.265, y, z), (0.05, 0.025, rng.uniform(0.10, 0.2)), turned(x=rng.uniform(-50, 50))), EMBER, glow=0.6)


def _neck(rig):
    places = [(0.58, 1.34, 0.19), (0.88, 1.58, 0.145), (1.14, 1.80, 0.12), (1.36, 1.92, 0.115)]
    on = "chest"
    for n in range(3):
        name = f"neck_{n + 1}"
        (y, z, r), (y2, z2, r2) = places[n], places[n + 1]
        rig.joint(name, (0, y, z), on)
        rig.add(name, limb([((0, y - 0.03, z - 0.02), r), ((0, y2 + 0.01, z2 + 0.01), r2)], 8), ASH)
        rig.add(name, limb([((0, y + 0.06, z - r * 0.85), r * 0.45), ((0, y2 + 0.05, z2 - r2 * 0.85), r2 * 0.45)], 5), EMBER, glow=0.55 + 0.1 * n)
        rig.add(name, spike((0, (y + y2) / 2 - 0.04, (z + z2) / 2 + r * 0.6), (0, (y + y2) / 2 - 0.20, (z + z2) / 2 + r + 0.14), 0.05), HORN)
        on = name


def _head(rig):
    ahead = turned(x=-90)
    rig.joint("head", (0, 1.36, 1.92), "neck_3")
    rig.joint("jaw", (0, 1.44, 1.86), "head")
    rig.add("head", loft([ring((0, 1.30, 1.94), 0.13, 0.12, 8, ahead), ring((0, 1.50, 1.96), 0.165, 0.12, 8, ahead), ring((0, 1.78, 1.90), 0.095, 0.07, 8, ahead), ring((0, 1.98, 1.88), 0.06, 0.05, 8, ahead)]), lambda band, at: SCALE if at.z > 1.93 else ASH)
    rig.add("jaw", loft([ring((0, 1.40, 1.83), 0.12, 0.05, 6, ahead), ring((0, 1.70, 1.79), 0.08, 0.035, 6, ahead), ring((0, 1.92, 1.80), 0.045, 0.022, 6, ahead)]), COAL)
    rig.add("jaw", box((0, 1.62, 1.835), (0.12, 0.42, 0.02)), HOT, glow=0.9)
    for n in range(5):
        y, wide = 1.62 + n * 0.075, 0.10 - n * 0.012
        rig.add_pair("head", spike((wide, y, 1.86), (wide, y + 0.01, 1.78), 0.014), HORN)
        rig.add_pair("jaw", spike((wide * 0.8, y - 0.02, 1.81), (wide * 0.85, y - 0.01, 1.875), 0.012), HORN)
    rig.add_pair("head", box((0.125, 1.58, 1.965), (0.05, 0.09, 0.035), turned(y=-20, z=-18)), HOT, glow=1.0)
    rig.add_pair("head", limb([((0.09, 1.34, 2.02), 0.05), ((0.17, 1.12, 2.10), 0.042), ((0.22, 0.92, 2.24), 0.028), ((0.20, 0.80, 2.42), 0.004)], 5), HORN)
    rig.add_pair("head", limb([((0.14, 1.36, 1.92), 0.036), ((0.26, 1.20, 1.90), 0.026), ((0.31, 1.06, 1.94), 0.004)], 4), HORN)
    for n in range(3):
        rig.add_pair("head", spike((0.04, 1.62 + n * 0.12, 1.95 - n * 0.02), (0.05, 1.56 + n * 0.12, 2.03 - n * 0.02), 0.022), SCALE)


def _wings(rig):
    """Shoulder, elbow, wrist, and three long fingers that point back."""
    shoulder, elbow, wrist = Vector((0.30, 0.30, 1.36)), Vector((0.78, 0.02, 1.52)), Vector((0.98, 0.42, 0.05))
    rig.pair("arm", shoulder, "chest")
    rig.pair("fore", elbow, None, "arm")
    rig.pair("wing", wrist + Vector((0, -0.02, 0.18)), None, "fore")
    rig.add_both("arm", limb([(shoulder - Vector((0.08, 0, 0)), 0.12), (shoulder + Vector((0.1, -0.06, 0.03)), 0.125), (elbow, 0.075)], 7), ASH)
    rig.add_both("fore", limb([(elbow + Vector((0, 0, 0.02)), 0.075), (elbow.lerp(wrist, 0.35), 0.085), (wrist + Vector((0, 0, 0.08)), 0.055), (wrist, 0.07)], 7), COAL)
    for x in (-0.05, 0.03, 0.10):
        rig.add_both("fore", spike(wrist + Vector((x, 0.03, 0.03)), wrist + Vector((x * 1.4, 0.24, -0.04)), 0.03), HORN)
    rig.add_both("arm", spike(elbow, elbow + Vector((0.10, -0.12, 0.26)), 0.045), HORN)
    # Skin between the body and the arm.
    back = Vector((0.24, -0.55, 1.18))
    rig.add_both("arm", blade([shoulder, elbow, elbow + Vector((0.02, -0.55, -0.25)), back], (shoulder + elbow + back) / 3 + Vector((0.05, -0.1, 0)), 0.012), SKIN)
    # And behind the forearm. This is most of the wing when it flies.
    tail = elbow + Vector((0.02, -0.80, -0.55))
    rig.add_both("fore", blade([elbow, wrist + Vector((0, -0.03, 0.18)), wrist + Vector((0.02, -0.62, 0.42)), tail], (elbow + wrist + tail) / 3, 0.010), SKIN)
    root = wrist + Vector((0, -0.02, 0.18))
    tips = [Vector((1.32, -0.35, 1.95)), Vector((1.40, -0.95, 1.55)), Vector((1.22, -1.35, 0.98)), elbow + Vector((0.02, -0.55, -0.25))]
    for n in range(3):
        a, b = tips[n], tips[n + 1]
        middle = (a + b) / 2
        dip = middle.lerp(root, 0.18)
        rig.add_both("wing", blade([root, a, dip, b], (root + a + b) / 3, 0.010), SKIN if n % 2 else "481610")
        rig.add_both("wing", limb([(root, 0.034), (root.lerp(a, 0.5) + Vector((0.05, 0, 0.03)), 0.026), (a, 0.006)], 4), COAL)
        rig.add_both("wing", box(root.lerp(middle, 0.62), (0.02, 0.05, 0.34), turned(x=30 + n * 25)), EMBER, glow=0.35)


def _legs(rig):
    rig.pair("leg", (0.22, -0.55, 1.02), "pelvis")
    rig.pair("shin", (0.32, -0.36, 0.60), None, "leg")
    rig.add_both("leg", limb([((0.13, -0.56, 1.06), 0.12), ((0.27, -0.52, 0.90), 0.16), ((0.32, -0.34, 0.60), 0.085)], 7), ASH)
    rig.add_both("shin", limb([((0.32, -0.34, 0.64), 0.08), ((0.32, -0.62, 0.32), 0.062), ((0.32, -0.54, 0.08), 0.07)], 6), COAL)
    for n in range(3):
        rig.add_both("shin", limb([((0.32, -0.54, 0.07), 0.05), ((0.25 + n * 0.07, -0.36, 0.06), 0.034), ((0.24 + n * 0.08, -0.22, 0.0), 0.004)], 4), HORN)


def _tail(rig):
    places = [(-0.86, 1.00, 0.13), (-1.22, 0.86, 0.105), (-1.60, 0.66, 0.08), (-1.98, 0.50, 0.055), (-2.36, 0.46, 0.03)]
    on = "pelvis"
    for n in range(4):
        name = f"tail_{n + 1}"
        (y, z, r), (y2, z2, r2) = places[n], places[n + 1]
        rig.joint(name, (0, y, z), on)
        rig.add(name, limb([((0, y + 0.04, z + 0.01), r), ((0, y2 - 0.02, z2), r2)], 7), ASH if n % 2 else COAL)
        rig.add(name, spike((0, (y + y2) / 2, (z + z2) / 2 + r * 0.5), (0, (y + y2) / 2 - 0.12, (z + z2) / 2 + r + 0.13), 0.045), HORN)
        on = name
    m = Vector((0, -2.42, 0.46))
    rig.add("tail_4", blade([m + Vector((0, 0.1, 0)), m + Vector((0.16, -0.12, 0)), m + Vector((0, -0.42, 0)), m + Vector((-0.16, -0.12, 0))], m + Vector((0, -0.1, 0)), 0.03), SCALE)


BOSSES = [build]
