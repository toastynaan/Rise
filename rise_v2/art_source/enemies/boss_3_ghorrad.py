"""Ghorrad, the Vein Eater. It ate its way down along the crystal until the
crystal grew back out of it. Four legs like pillars, a mouth like a mine, and a
back full of light."""
import math
import random

from mathutils import Vector

import gear
from body_kit import box, limb, loft, ring, spike, turned
from boss_kit import Rig

HIDE, DEEP, PLATE, CLAW = "2D2A38", "1C1A25", "454258", "8C8798"
VEIN, GUM = "57D2E6", "4A2030"


def build():
    rig = Rig("ghorrad")
    rig.joint("pelvis", (0, -0.45, 1.02))
    rig.joint("chest", (0, -0.10, 1.10), "pelvis")
    rig.joint("neck", (0, 0.46, 1.22), "chest")
    rig.joint("head", (0, 0.78, 1.18), "neck")
    rig.joint("jaw", (0, 0.86, 1.06), "head")
    skin = lambda band, at: DEEP if at.z < 0.85 else (PLATE if at.z > 1.38 else HIDE)
    upright = turned(x=-90)

    def trunk(joint, rings, sides=10):
        rig.add(joint, loft([ring((0, y, z), w, h, sides, upright) for y, z, w, h in rings]), skin)

    trunk("pelvis", ((-0.92, 0.92, 0.13, 0.15), (-0.74, 0.98, 0.29, 0.30), (-0.40, 1.02, 0.34, 0.36), (-0.04, 1.06, 0.33, 0.35)))
    trunk("chest", ((-0.14, 1.06, 0.35, 0.36), (0.14, 1.16, 0.46, 0.46), (0.42, 1.18, 0.44, 0.45), (0.60, 1.18, 0.25, 0.30)))
    trunk("neck", ((0.42, 1.20, 0.30, 0.33), (0.68, 1.20, 0.27, 0.29), (0.86, 1.18, 0.20, 0.22)), 8)
    _head(rig)
    _legs(rig)
    _tail(rig)
    _crystals(rig)
    return rig


def _head(rig):
    upright = turned(x=-90)
    rig.add("head", loft([ring((0, 0.74, 1.20), 0.23, 0.20, 8, upright), ring((0, 0.98, 1.21), 0.25, 0.165, 8, upright), ring((0, 1.26, 1.15), 0.185, 0.115, 8, upright), ring((0, 1.44, 1.11), 0.10, 0.065, 8, upright)]), lambda band, at: PLATE if at.z > 1.2 else HIDE)
    rig.add("head", loft([ring((0, 0.84, 1.075), 0.185, 0.05, 6, upright), ring((0, 1.36, 1.055), 0.115, 0.035, 6, upright)]), GUM)
    rig.add("jaw", loft([ring((0, 0.80, 1.00), 0.20, 0.085, 8, upright), ring((0, 1.06, 0.95), 0.205, 0.075, 8, upright), ring((0, 1.32, 0.95), 0.13, 0.05, 8, upright), ring((0, 1.44, 0.97), 0.06, 0.03, 8, upright)]), HIDE)
    rig.add("jaw", box((0, 1.05, 1.015), (0.28, 0.50, 0.03)), GUM)
    rng = random.Random(2)
    for n in range(6):
        y = 0.96 + n * 0.09
        wide = 0.195 - n * 0.017
        rig.add_pair("head", spike((wide, y, 1.09), (wide * 0.96, y + 0.03, 1.09 - rng.uniform(0.10, 0.17)), 0.026), VEIN, glow=0.45)
        rig.add_pair("jaw", spike((wide * 0.92, y + 0.02, 0.985), (wide * 0.95, y + 0.03, 0.985 + rng.uniform(0.08, 0.14)), 0.024), VEIN, glow=0.45)
    # Four eyes, and a horn of rock.
    rig.add_pair("head", box((0.205, 1.00, 1.27), (0.05, 0.09, 0.05), turned(z=-14)), "D8FBFF", glow=1.0)
    rig.add_pair("head", box((0.175, 1.13, 1.235), (0.04, 0.055, 0.035), turned(z=-14)), "D8FBFF", glow=1.0)
    rig.add_pair("head", limb([((0.16, 0.80, 1.32), 0.07), ((0.30, 0.76, 1.44), 0.055), ((0.37, 0.92, 1.56), 0.008)], 5), CLAW)
    rig.add("head", limb([((0, 1.22, 1.22), 0.07), ((0, 1.36, 1.34), 0.045), ((0, 1.44, 1.50), 0.006)], 5), CLAW)


def _legs(rig):
    # The front ones carry it, and dig.
    rig.pair("arm", (0.40, 0.34, 1.18), "chest")
    rig.pair("fore", (0.50, 0.30, 0.64), None, "arm")
    rig.add_both("arm", limb([((0.26, 0.32, 1.22), 0.15), ((0.42, 0.34, 1.12), 0.205), ((0.50, 0.30, 0.64), 0.13)], 7), HIDE)
    rig.add_both("arm", loft([ring((0.44, 0.34, 1.16), 0.21, 0.24, 7), ring((0.40, 0.33, 1.40), 0.10, 0.12, 7)]), PLATE)
    rig.add_both("fore", limb([((0.50, 0.30, 0.70), 0.125), ((0.51, 0.32, 0.48), 0.16), ((0.50, 0.40, 0.16), 0.13), ((0.50, 0.44, 0.03), 0.17)], 7), DEEP)
    for n in range(4):
        x = 0.38 + n * 0.08
        rig.add_both("fore", limb([((x, 0.52, 0.10), 0.042), ((x + (n - 1.5) * 0.02, 0.70, 0.10), 0.034), ((x + (n - 1.5) * 0.03, 0.84, 0.0), 0.004)], 4), CLAW)
    rig.pair("leg", (0.27, -0.58, 0.98), "pelvis")
    rig.pair("shin", (0.33, -0.46, 0.55), None, "leg")
    rig.add_both("leg", limb([((0.18, -0.60, 1.02), 0.14), ((0.30, -0.56, 0.86), 0.19), ((0.33, -0.44, 0.55), 0.11)], 7), HIDE)
    rig.add_both("shin", limb([((0.33, -0.44, 0.60), 0.105), ((0.33, -0.66, 0.30), 0.085), ((0.33, -0.60, 0.10), 0.09), ((0.33, -0.56, 0.03), 0.12)], 6), DEEP)
    for n in range(3):
        x = 0.26 + n * 0.07
        rig.add_both("shin", spike((x, -0.48, 0.05), (x, -0.32, 0.0), 0.035), CLAW)


def _tail(rig):
    places = [(-0.86, 0.94, 0.15), (-1.20, 0.80, 0.115), (-1.52, 0.62, 0.085), (-1.84, 0.50, 0.055)]
    on = "pelvis"
    for n in range(3):
        name = f"tail_{n + 1}"
        (y, z, r), (y2, z2, r2) = places[n], places[n + 1]
        rig.joint(name, (0, y, z), on)
        rig.add(name, limb([((0, y + 0.04, z + 0.01), r), ((0, y2 - 0.02, z2), r2)], 7), HIDE)
        rig.add(name, spike((0, (y + y2) / 2, (z + z2) / 2 + r * 0.6), (0, (y + y2) / 2 - 0.1, (z + z2) / 2 + r + 0.16), 0.045), PLATE)
        on = name
    gear.crystals(rig, "tail_3", (0, -1.84, 0.50), (0, -1, 0.2), 7, 0.26, VEIN, 0.6, 0.8, 9)


def _crystals(rig):
    """On its back from the start. "growth" comes out in the second half."""
    for middle, out, count, size, seed in (((0, 0.18, 1.58), (0, -0.25, 1), 6, 0.36, 1), ((0.20, 0.0, 1.46), (0.5, -0.3, 1), 5, 0.28, 2), ((-0.20, 0.02, 1.46), (-0.5, -0.3, 1), 5, 0.28, 3)):
        gear.crystals(rig, "chest", middle, out, count, size, VEIN, 0.6, 0.45, seed)
    gear.crystals(rig, "pelvis", (0, -0.42, 1.34), (0, -0.4, 1), 6, 0.26, VEIN, 0.55, 0.5, 4)
    rig.joint("growth", (0, 0.05, 1.40), "chest")
    for side in (1, -1):
        gear.crystals(rig, "growth", (side * 0.30, 0.20, 1.45), (side * 0.7, 0.1, 1), 6, 0.55, "8CEBF7", 0.8, 0.4, 11 + side)
        gear.crystals(rig, "growth", (side * 0.38, -0.02, 1.20), (side * 1.0, -0.2, 0.5), 4, 0.42, "8CEBF7", 0.8, 0.4, 15 + side)
    gear.crystals(rig, "growth", (0, 0.05, 1.55), (0, -0.2, 1), 6, 0.68, "8CEBF7", 0.8, 0.35, 21)


BOSSES = [build]
