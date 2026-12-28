"""The First Risen. The hero is a skeleton that got up. So was he, long before,
and he took the core for himself. A tall king of bones in a cloak of night, the
core turning behind his head, with a sword made of a fallen star. In the second
half the arms of those he sent to guard the seals come out of the cloak."""
import math
import random

from mathutils import Vector

import gear
from body_kit import blade, box, limb, loft, ring, spike, turned
from boss_kit import Giant

BONE, OLD, DARK = "C6BCA6", "968C78", "15131F"
NIGHT, DEEP, GOLD, LIGHT = "23215A", "141337", "C79A45", "CFE6FF"


def build():
    who = Giant("first_risen", dark="15131F", skin=BONE, hip=0.98, hip_w=0.15, chest_w=0.26, depth=0.15, shoulder=1.60, hunch=0.04,
                reach=0.84, splay=0.05, arm=0.045, leg=0.06, stance=0.13, head=1.83, head_r=0.115)
    rig = who.body
    _ribs(who)
    who.arms(BONE, BONE, BONE, 1.0)
    who.legs(OLD, GOLD, BONE, 1.0)
    who.begin_head(OLD)
    who.skull(BONE, eyes=LIGHT, glow=1.0)
    c, r = who.head, who.head_r
    # The crown is a ring of blades, each a star.
    rig.add("head", loft([ring((0, c.y - r * 0.05, c.z + r * 0.52), r * 1.12, r * 1.18, 9), ring((0, c.y - r * 0.08, c.z + r * 0.82), r * 1.16, r * 1.22, 9)]), GOLD, glow=0.15)
    for n in range(9):
        a = math.tau * (n + 0.25) / 9
        out = Vector((math.cos(a), math.sin(a), 0))
        foot = Vector((0, c.y - r * 0.08, c.z + r * 0.8)) + out * r * 1.12
        rig.add("head", spike(foot, foot + out * r * 0.45 + Vector((0, 0, r * (2.1 if n % 2 == 0 else 1.2))), r * 0.17), GOLD, glow=0.15)
    _armor(who)
    _cloak(who)
    _core(rig, c)
    _sword(who)
    _spirit_arms(who)
    return rig


def _ribs(who):
    rig = who.body
    rig.part("pelvis", (0, 0, who.hip))
    rig.part("chest", (0, 0, 1.1))
    rig.add("pelvis", loft([ring((0, 0, 0.86), 0.08, 0.08), ring((0, 0, 0.96), 0.17, 0.12), ring((0, -0.01, 1.05), 0.13, 0.09)]), OLD)
    rig.add("pelvis", loft([ring((0, 0, 1.0), 0.19, 0.145, 9), ring((0, 0, 1.07), 0.185, 0.14, 9)]), GOLD)
    for n in range(8):
        z = 1.06 + n * 0.068
        rig.add("chest", box((0, who.lean(z) - 0.07, z), (0.06, 0.06, 0.045)), OLD if n % 2 else BONE)
    for n in range(5):
        z = 1.24 + n * 0.072
        w = 0.20 + 0.035 * math.sin(n * 0.8)
        y = who.lean(z)
        rig.add_pair("chest", limb([((0.03, y - 0.09, z + 0.02), 0.014), ((w, y - 0.03, z + 0.01), 0.018), ((w * 0.85, y + 0.11, z - 0.02), 0.016), ((0.035, y + 0.15, z - 0.03), 0.012)], 4), BONE)
    rig.add("chest", box((0, who.lean(1.4) + 0.155, 1.38), (0.05, 0.025, 0.32)), OLD)
    heart = Vector((0, who.lean(1.38) + 0.03, 1.38))
    rig.joint("heart", heart, "chest")
    rig.add("heart", loft([ring(heart + Vector((0, 0, -0.09)), 0.01, 0.01, 6), ring(heart, 0.075, 0.075, 6), ring(heart + Vector((0, 0, 0.09)), 0.01, 0.01, 6)]), LIGHT, glow=1.0)


def _armor(who):
    rig, s, e = who.body, who.shoulder, who.elbow
    for side in ("right", "left"):
        flip = side == "left"
        for lift, wide in ((0.07, 0.7), (-0.01, 1.0)):
            rig.add("arm_" + side, loft([ring((s.x + 0.03, s.y, s.z + lift - 0.05), 0.135 * wide, 0.14 * wide, 7), ring((s.x, s.y, s.z + lift + 0.06), 0.07 * wide, 0.08 * wide, 7)]), NIGHT if lift < 0 else GOLD, mirror=flip)
        rig.add("arm_" + side, spike((s.x + 0.08, s.y, s.z + 0.08), (s.x + 0.24, s.y - 0.03, s.z + 0.30), 0.03), GOLD, mirror=flip)
        rig.add("fore_" + side, loft([ring((e.x + 0.005, e.y + 0.01, e.z - 0.05), 0.066, 0.07, 7), ring((who.hand.x - 0.005, who.hand.y, who.hand.z + 0.12), 0.055, 0.058, 7)]), GOLD, mirror=flip)
        k = who.knee
        rig.add("shin_" + side, loft([ring((k.x, k.y, k.z + 0.05), 0.075, 0.08, 7), ring((k.x, k.y - 0.02, k.z - 0.24), 0.06, 0.062, 7)]), NIGHT, mirror=flip)
        rig.add("shin_" + side, spike((k.x, k.y + 0.05, k.z + 0.0), (k.x, k.y + 0.10, k.z + 0.17), 0.03), GOLD, mirror=flip)
    for n in range(7):
        a = -0.9 + n * 0.3
        foot = Vector((math.sin(a) * 0.18, math.cos(a) * 0.13, 1.02))
        rig.add("pelvis", blade([foot + Vector((-0.045, 0, 0)), foot + Vector((0.045, 0, 0)), foot + Vector((0.03, 0.02, -0.36)), foot + Vector((0, 0.03, -0.44)), foot + Vector((-0.03, 0.02, -0.36))], foot + Vector((0, 0.03, -0.2)), 0.012), NIGHT if n % 2 else DEEP)


def _cloak(who):
    """Night, with stars in it."""
    rig = who.body
    rig.joint("cape", (0, -0.10, 1.60), "chest")
    rig.joint("train", (0, -0.30, 0.85), "cape")
    rng = random.Random(12)
    for n in range(8):
        x = -0.35 + n * 0.10
        a, b = Vector((x * 0.8, -0.11, 1.62)), Vector((x * 1.25, -0.31 + abs(x) * 0.25, 0.83))
        end = Vector((x * 1.75, -0.62 + abs(x) * 0.35, 0.05 + rng.uniform(0, 0.12)))
        color = NIGHT if n % 2 else DEEP
        w = 0.062
        rig.add("cape", blade([a + Vector((-w, 0, 0)), a + Vector((w, 0, 0)), b + Vector((w * 1.5, 0, 0)), b + Vector((-w * 1.5, 0, 0))], (a + b) / 2 + Vector((0, -0.03, 0)), 0.014), color)
        rig.add("train", blade([b + Vector((-w * 1.5, 0, 0.03)), b + Vector((w * 1.5, 0, 0.03)), end + Vector((w * 1.6, 0, 0.12)), end, end + Vector((-w * 1.6, 0, 0.1))], (b + end) / 2 + Vector((0, -0.04, 0)), 0.014), color)
        for _ in range(2):
            t = rng.uniform(0.15, 0.9)
            for joint, p, q in (("cape", a, b), ("train", b, end)):
                spot = p.lerp(q, t) + Vector((rng.uniform(-0.04, 0.04), -0.045, 0))
                rig.add(joint, box(spot, (0.018,) * 3, turned(45, 45)), LIGHT, glow=0.9)
    rig.add("chest", loft([ring((0, -0.03, 1.56), 0.25, 0.17, 9), ring((0, -0.05, 1.66), 0.20, 0.15, 9), ring((0, -0.08, 1.74), 0.21, 0.13, 9)]), DEEP)


def _core(rig, c):
    """The dungeon core as a halo: two rings and the pieces that hold them."""
    middle = Vector((0, c.y - 0.24, c.z + 0.06))
    rig.joint("halo", middle, "head")
    rig.joint("halo_2", middle, "head")
    count = 20
    for joint, radius, thick, step in (("halo", 0.42, 0.013, 1), ("halo_2", 0.29, 0.010, 1)):
        path = [middle + Vector((math.cos(math.tau * n / count) * radius, 0, math.sin(math.tau * n / count) * radius)) for n in range(count + 1)]
        for a, b in zip(path, path[1:]):
            rig.add(joint, limb([(a, thick), (b, thick)], 4), LIGHT, glow=0.75)
    for n in range(8):
        way = Vector((math.cos(math.tau * n / 8), 0, math.sin(math.tau * n / 8)))
        gear.crystal(rig, "halo", middle + way * 0.44, middle + way * (0.66 if n % 2 == 0 else 0.56), 0.026, LIGHT, 0.9, 4)
    for n in range(5):
        way = Vector((math.cos(math.tau * n / 5), 0, math.sin(math.tau * n / 5)))
        rig.add("halo_2", box(middle + way * 0.29, (0.05,) * 3, turned(45, 45)), GOLD, glow=0.3)


def _sword(who):
    hand = who.hold()
    rig = who.body
    rig.add("weapon", limb([(hand + Vector((0, -0.26, 0)), 0.018), (hand + Vector((0, 0.12, 0)), 0.018)], 6), DARK)
    rig.add("weapon", box(hand + Vector((0, -0.28, 0)), (0.055,) * 3, turned(45, 45)), LIGHT, glow=0.8)
    for side in (1, -1):
        rig.add("weapon", limb([(hand + Vector((0, 0.12, 0)), 0.026), (hand + Vector((0, 0.15, side * 0.12)), 0.02), (hand + Vector((0, 0.26, side * 0.20)), 0.004)], 5), GOLD)
    y = hand.y + 0.14
    edge = [(hand.x, y, hand.z - 0.05), (hand.x, y + 0.95, hand.z - 0.065), (hand.x, y + 1.48, hand.z), (hand.x, y + 0.95, hand.z + 0.065), (hand.x, y, hand.z + 0.05)]
    rig.add("weapon", blade(edge, (hand.x, y + 0.6, hand.z), 0.022), LIGHT, glow=0.7)


def _spirit_arms(who):
    """Hidden until the second half."""
    rig = who.body
    for side, name in ((1, "right"), (-1, "left")):
        rig.joint("spirit_" + name, (side * 0.16, -0.08, 1.50), "chest")
        shoulder, elbow, hand = Vector((side * 0.16, -0.10, 1.50)), Vector((side * 0.62, -0.24, 1.72)), Vector((side * 0.92, 0.10, 1.42))
        rig.add("spirit_" + name, limb([(shoulder, 0.03), (elbow, 0.024), (hand, 0.02)], 5), LIGHT, glow=0.6)
        for n in range(4):
            way = Vector((side * (0.02 + n * 0.035), 0.16 + 0.03 * (n % 2), -0.05 + n * 0.035))
            rig.add("spirit_" + name, limb([(hand, 0.016), (hand + way * 0.7 + Vector((0, 0, 0.05)), 0.013), (hand + way * 1.35, 0.002)], 4), LIGHT, glow=0.8)


BOSSES = [build]
