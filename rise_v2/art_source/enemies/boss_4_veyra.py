"""Saint Veyra, Toller of the Last Bell. She rang the dead to rest until nobody
rang for her. A veiled giant that glides, with a wheel of candles behind her
head, two hands that never stop praying, and a church bell on a chain."""
import math

from mathutils import Vector

import gear
from body_kit import blade, box, limb, loft, ring, spike, turned
from boss_kit import Giant

SHROUD, FOLD, SHADE = "8B8878", "6A685C", "45443E"
BONE, BRONZE, GREEN, FLAME, IRON = "B3A585", "7A6230", "4F6A55", "FFC062", "33322F"


def build():
    who = Giant("veyra", dark="2A2824", skin=BONE, hip=1.00, hip_w=0.15, chest_w=0.23, depth=0.14, shoulder=1.62, hunch=0.05,
                reach=0.86, splay=0.05, arm=0.045, leg=0.06, stance=0.11, head=1.86, head_r=0.115)
    rig = who.body
    who.torso(lambda band, at: SHROUD if band % 2 else FOLD, lower=FOLD, belt=BRONZE)
    who.arms(SHROUD, BONE, BONE, 1.0, claws=BONE)
    _sleeves(who)
    who.begin_head(BONE)
    who.skull(BONE, eyes=FLAME, glow=0.9)
    c, r = who.head, who.head_r
    # The veil: a cowl, and a cloth over the eyes' upper half.
    rig.add("head", loft([ring((0, c.y - r * 0.25, c.z - r * 2.0), r * 1.7, r * 1.25, 9), ring((0, c.y - r * 0.15, c.z - r * 0.4), r * 1.32, r * 1.1, 9), ring((0, c.y - r * 0.15, c.z + r * 0.6), r * 1.22, r * 1.2, 9), ring((0, c.y - r * 0.3, c.z + r * 1.35), r * 0.7, r * 0.8, 9)]), SHROUD)
    rig.add("head", loft([ring((0, c.y - r * 0.05, c.z + r * 0.42), r * 1.32, r * 1.3, 9), ring((0, c.y - r * 0.07, c.z + r * 0.62), r * 1.3, r * 1.28, 9)]), BRONZE)
    _candle_wheel(rig, c)
    _robe(rig)
    _praying(rig, who)
    _bell(who)
    return rig


def _sleeves(who):
    rig, s, e = who.body, who.shoulder, who.elbow
    for side in ("right", "left"):
        flip = side == "left"
        rig.add("arm_" + side, loft([ring((s.x - 0.02, s.y, s.z + 0.05), 0.06, 0.07, 7), ring((s.x + 0.015, s.y, s.z - 0.05), 0.105, 0.11, 7), ring((e.x, e.y, e.z - 0.02), 0.10, 0.12, 7)]), SHROUD, mirror=flip)
        rig.add("fore_" + side, loft([ring((e.x, e.y, e.z + 0.03), 0.07, 0.08, 7), ring((e.x + 0.01, e.y - 0.05, e.z - 0.24), 0.12, 0.17, 7)]), FOLD, mirror=flip)


def _candle_wheel(rig, c):
    """The halo. It turns on its own."""
    middle = Vector((0, c.y - 0.20, c.z + 0.10))
    rig.joint("halo", middle, "head")
    for radius, thick in ((0.36, 0.016), (0.20, 0.010)):
        count = 18
        path = [middle + Vector((math.cos(math.tau * n / count) * radius, 0, math.sin(math.tau * n / count) * radius)) for n in range(count + 1)]
        for a, b in zip(path, path[1:]):
            rig.add("halo", limb([(a, thick), (b, thick)], 4), BRONZE)
    for n in range(12):
        way = Vector((math.cos(math.tau * n / 12), 0, math.sin(math.tau * n / 12)))
        rig.add("halo", limb([(middle + way * 0.19, 0.008), (middle + way * 0.37, 0.008)], 4), BRONZE)
        foot = middle + way * 0.37
        rig.add("halo", limb([(foot, 0.024), (foot + way * (0.10 + 0.03 * (n % 3)), 0.02)], 5), "C9BC9A")
        tip = foot + way * (0.10 + 0.03 * (n % 3))
        rig.add("halo", spike(tip, tip + way * 0.09, 0.019), FLAME, glow=1.0)


def _robe(rig):
    """One long skirt in three joints, so that it swings behind her."""
    rig.joint("robe", (0, 0, 1.02), "pelvis")
    rig.joint("hem", (0, -0.04, 0.50), "robe")
    paint = lambda band, at: SHROUD if int((math.atan2(at.x, at.y) / math.tau + 0.5) * 14) % 2 else FOLD
    rig.add("robe", loft([ring((0, 0, 1.10), 0.16, 0.15, 14), ring((0, -0.01, 0.92), 0.23, 0.21, 14), ring((0, -0.03, 0.48), 0.32, 0.33, 14)]), paint)
    rig.add("hem", loft([ring((0, -0.03, 0.54), 0.30, 0.31, 14), ring((0, -0.06, 0.22), 0.38, 0.42, 14), ring((0, -0.09, 0.07), 0.44, 0.50, 14)]), paint)
    for n in range(14):
        a = math.tau * n / 14
        foot = Vector((math.cos(a) * 0.43, -0.09 + math.sin(a) * 0.49, 0.10))
        rig.add("hem", spike(foot, foot * 1.0 + Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, -0.11)), 0.07, 3), SHADE)
    # A stole with the signs of the dead.
    for side in (1, -1):
        rig.add("robe", box((side * 0.09, 0.265, 0.70), (0.085, 0.02, 0.52), turned(x=-13)), GREEN)
        for n in range(3):
            rig.add("robe", box((side * 0.09, 0.255 + 0.037 * n, 0.86 - 0.16 * n), (0.045, 0.03, 0.045), turned(x=-13, y=45)), BRONZE)


def _praying(rig, who):
    """A second, small pair of arms, folded on her chest."""
    f = who.front(1.36)
    rig.joint("prayer", f, "chest")
    for side in (1, -1):
        elbow = Vector((side * 0.17, f.y + 0.04, 1.26))
        rig.add("prayer", limb([((side * 0.20, f.y - 0.10, 1.48), 0.03), (elbow, 0.026), ((side * 0.018, f.y + 0.13, 1.42), 0.018)], 5), BONE)
        rig.add("prayer", box((side * 0.013, f.y + 0.14, 1.48), (0.018, 0.045, 0.12), turned(x=-8)), BONE)


def _bell(who):
    hand = who.hold()
    rig = who.body
    rig.add("weapon", limb([(hand + Vector((0, -0.28, 0)), 0.02), (hand + Vector((0, 0.50, 0)), 0.022)], 6), IRON)
    rig.add("weapon", box(hand + Vector((0, 0.50, 0)), (0.07, 0.07, 0.07)), BRONZE)
    hook = hand + Vector((0, 0.50, 0))
    rig.joint("chain", hook, "weapon")
    gear.chain(rig, "chain", hook, hook + Vector((0, 0.34, 0)), IRON, 6, 0.022)
    top = hook + Vector((0, 0.34, 0))
    rig.joint("bell", top, "chain")
    ahead = turned(x=-90)
    rings = ((0.0, 0.05), (0.06, 0.14), (0.24, 0.18), (0.38, 0.23), (0.45, 0.29), (0.49, 0.29))
    rig.add("bell", loft([ring(top + Vector((0, y, 0)), r, r, 12, ahead) for y, r in rings]), lambda band, at: BRONZE if band % 2 else "8D7338")
    rig.add("bell", loft([ring(top + Vector((0, 0.485, 0)), 0.24, 0.24, 12, ahead), ring(top + Vector((0, 0.50, 0)), 0.235, 0.235, 12, ahead)]), "15120C")
    rig.add("bell", limb([(top + Vector((0, 0.35, 0)), 0.03), (top + Vector((0, 0.60, 0)), 0.065)], 6), IRON)
    for n in range(6):
        a = math.tau * n / 6
        rig.add("bell", box(top + Vector((math.cos(a) * 0.205, 0.29, math.sin(a) * 0.205)), (0.05, 0.11, 0.05)), "B9F58C", glow=0.6)


BOSSES = [build]
