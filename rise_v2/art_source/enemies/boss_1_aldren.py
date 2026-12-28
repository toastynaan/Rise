"""Aldren, the Rootbound. The first of the six who hold a seal: a knight who
knelt so long that the forest grew through him. His left arm is all root by
now, the seal burns where his heart was, and in the second half antlers of
wood break out of his helmet."""
import math
import random

from mathutils import Vector

import gear
from body_kit import blade, box, limb, loft, ring, spike, turned
from boss_kit import Giant

STEEL, WORN, DARK = "545A54", "3E443F", "24261F"
MOSS, ROOT, BARK, LEAF = "4E6129", "4B3626", "33251B", "B0632A"
SEAL, GOLD = "FFCF6B", "8C6C35"


def build():
    who = Giant("aldren", dark="1C1712", skin=WORN, hip=0.90, hip_w=0.21, chest_w=0.33, depth=0.21, shoulder=1.50, hunch=0.09,
                reach=0.74, splay=0.05, arm=0.078, leg=0.105, stance=0.17, head=1.72, head_r=0.135)
    rig = who.body
    who.torso(lambda band, at: WORN if band < 2 else STEEL, lower=DARK, belt=BARK)
    who.arm(1, "right", WORN, STEEL, DARK, 1.15)
    who.legs(WORN, DARK, STEEL, 1.15)
    who.begin_head(DARK)
    gear.great_helm(who, STEEL, eyes=SEAL, glow=0.9)
    c, r = who.head, who.head_r
    rig.add("head", box((0, c.y + r * 1.22, c.z - r * 0.35), (r * 0.2, r * 0.3, r * 1.3), turned(x=-6)), WORN)
    for n in range(3):
        rig.add_pair("head", box((r * 0.5, c.y + r * 1.16, c.z - r * (0.35 + n * 0.24)), (r * 0.36, r * 0.1, r * 0.08)), DARK)
    rig.add("head", loft([ring((0.03, c.y - r * 0.2, c.z + r * 1.05), r * 0.95, r * 0.95, 7), ring((0.02, c.y - r * 0.25, c.z + r * 1.45), r * 0.55, r * 0.55, 7)]), MOSS)

    # The chest, with the seal in it.
    front = who.front(1.30)
    rig.joint("seal", front, "chest")
    rig.add("chest", loft([ring((0, front.y - 0.05, 1.30), 0.155, 0.155, 8, turned(x=-90)), ring((0, front.y + 0.015, 1.30), 0.135, 0.135, 8, turned(x=-90))]), BARK)
    rig.add("seal", loft([ring((0, front.y + 0.0, 1.30), 0.10, 0.10, 6, turned(x=-90)), ring((0, front.y + 0.035, 1.30), 0.075, 0.075, 6, turned(x=-90))]), SEAL, glow=1.0)
    for n in range(7):
        angle = math.tau * n / 7 + 0.2
        out = Vector((math.cos(angle), 0, math.sin(angle)))
        rig.add("chest", limb([(front + out * 0.10 + Vector((0, 0.03, 0)), 0.022), (front + out * 0.2 + Vector((0, 0.0, 0)), 0.03), (front + out * 0.3 + Vector((0, -0.10, 0)), 0.02)], 5), ROOT)
    _shoulders(who)

    # The arm that is no arm any more.
    s, e, h = who.shoulder, who.elbow, who.hand
    rig.part("arm_left", s)
    rig.part("fore_left", e)
    rig.joint("claw", (-e.x - 0.03, e.y + 0.05, 0.62), "fore_left")
    rng = random.Random(4)
    for n in range(4):
        off = Vector((rng.uniform(-0.05, 0.05), rng.uniform(-0.06, 0.06), 0))
        rig.add("arm_left", limb([(Vector((-s.x * 0.7, s.y, s.z)) + off, 0.07), (Vector((-s.x - 0.05, s.y, s.z - 0.05)) + off * 1.4, 0.085), (Vector((-e.x - 0.03, e.y, e.z)) + off, 0.06)], 5), BARK if n % 2 else ROOT)
        rig.add("fore_left", limb([(Vector((-e.x - 0.03, e.y, e.z + 0.05)) + off, 0.062), (Vector((-e.x - 0.09, e.y + 0.04, 0.88)) + off * 1.7, 0.085), (Vector((-e.x - 0.03, e.y + 0.05, 0.60)) + off, 0.06)], 5), ROOT if n % 2 else BARK)
    for n in range(5):
        angle = math.tau * n / 5
        out = Vector((math.cos(angle) * 0.13, math.sin(angle) * 0.13, 0))
        root = Vector((-e.x - 0.03, e.y + 0.05, 0.64))
        rig.add("claw", limb([(root, 0.05), (root + out + Vector((0, 0, -0.13)), 0.04), (root + out * 1.1 + Vector((0, 0, -0.30)), 0.026), (root + out * 0.5 + Vector((0, 0, -0.44)), 0.004)], 5), BARK)
    rig.add("fore_left", box((-e.x - 0.15, e.y + 0.05, 0.92), (0.05, 0.05, 0.05), turned(20, 30)), SEAL, glow=0.7)

    # What hangs on him.
    rig.joint("cape", (0, -0.16, 1.50), "chest")
    for n in range(9):
        x = -0.30 + n * 0.075
        long = 1.05 + 0.25 * math.sin(n * 2.1)
        rig.add("cape", limb([((x, -0.17, 1.50), 0.035), ((x * 1.15, -0.27, 1.15), 0.032), ((x * 1.3 + 0.03, -0.30, 0.8), 0.024), ((x * 1.35, -0.36, 1.50 - long), 0.005)], 4), ROOT if n % 3 else MOSS)
    gear.rags(who, "3E4526", long=0.42, wide=0.95, seed=6)
    for place, up, size in (((0.18, -0.16, 1.58), (0.2, -0.5, 1), 0.16), ((0.06, -0.2, 1.62), (0, -0.4, 1), 0.12), ((-0.25, -0.12, 1.60), (-0.4, -0.3, 1), 0.14)):
        gear.mushroom(rig, "chest", place, up, size, "A34A2A", "9A8D70")
    _sword(who)
    _antlers(who)
    return rig


def _shoulders(who):
    rig, s = who.body, who.shoulder
    for level, wide in ((0.10, 0.75), (0.02, 1.0), (-0.07, 0.92)):
        rig.add("arm_right", loft([ring((s.x + 0.03, s.y, s.z + level - 0.05), 0.15 * wide, 0.17 * wide, 7), ring((s.x + 0.02, s.y, s.z + level + 0.05), 0.10 * wide, 0.12 * wide, 7)]), STEEL if level != 0.02 else WORN)
    rig.add("arm_right", limb([((s.x - 0.02, s.y - 0.1, s.z + 0.12), 0.018), ((s.x + 0.16, s.y, s.z + 0.05), 0.02), ((s.x + 0.08, s.y + 0.15, s.z - 0.12), 0.012)], 4), ROOT)
    rig.add("chest", loft([ring((-s.x + 0.02, s.y, s.z + 0.03), 0.17, 0.18, 7), ring((-s.x + 0.05, s.y, s.z + 0.15), 0.09, 0.1, 7)]), MOSS)


def _sword(who):
    """A slab of a greatsword. The blade points forward from the hand."""
    hand = who.hold()
    rig = who.body
    rig.add("weapon", limb([(hand + Vector((0, -0.30, 0)), 0.024), (hand + Vector((0, 0.16, 0)), 0.024)], 6), BARK)
    rig.add("weapon", box(hand + Vector((0, -0.33, 0)), (0.07, 0.07, 0.07), turned(45, 0, 0)), GOLD)
    rig.add("weapon", box(hand + Vector((0, 0.18, 0)), (0.075, 0.06, 0.40)), GOLD)
    y = hand.y + 0.2
    edge = [(hand.x, y, hand.z - 0.095), (hand.x, y + 0.6, hand.z - 0.115), (hand.x, y + 1.18, hand.z - 0.10), (hand.x, y + 1.42, hand.z + 0.02),
            (hand.x, y + 1.15, hand.z + 0.115), (hand.x, y + 0.72, hand.z + 0.10), (hand.x, y + 0.62, hand.z + 0.06), (hand.x, y + 0.5, hand.z + 0.11), (hand.x, y, hand.z + 0.095)]
    rig.add("weapon", blade(edge, (hand.x, y + 0.6, hand.z), 0.034), lambda band, at: "6D746E" if at.z > hand.z else "4C524D")
    for n in range(3):
        at = y + 0.12 + n * 0.3
        rig.add("weapon", limb([((hand.x - 0.05, at, hand.z - 0.12), 0.014), ((hand.x + 0.055, at + 0.08, hand.z), 0.017), ((hand.x - 0.05, at + 0.2, hand.z + 0.12), 0.012)], 4), ROOT if n % 2 else MOSS)


def _antlers(who):
    rig, c, r = who.body, who.head, who.head_r
    rig.joint("antlers", (0, c.y - 0.02, c.z + r * 0.8), "head")
    for side in (1, -1):
        def at(x, y, z):
            return (x * side, c.y + y, c.z + z)
        rig.add("antlers", limb([(at(0.06, -0.02, 0.12), 0.03), (at(0.20, -0.06, 0.24), 0.027), (at(0.33, -0.04, 0.42), 0.02), (at(0.30, 0.02, 0.62), 0.005)], 5), BARK)
        for start, end in (((0.18, -0.06, 0.22), (0.27, 0.10, 0.30)), ((0.28, -0.05, 0.34), (0.48, -0.06, 0.42)), ((0.32, -0.04, 0.42), (0.43, 0.0, 0.60)), ((0.24, -0.05, 0.28), (0.20, -0.1, 0.52))):
            rig.add("antlers", spike(at(*start), at(*end), 0.017), BARK)
        for x, y, z in ((0.48, -0.06, 0.42), (0.43, 0.0, 0.60), (0.30, 0.02, 0.62), (0.20, -0.1, 0.52), (0.27, 0.1, 0.30), (0.37, -0.05, 0.48)):
            m = Vector(at(x, y, z))
            rig.add("antlers", blade([m + Vector((-0.05, 0, 0)), m + Vector((0, 0.01, -0.05)), m + Vector((0.05, 0, 0.01)), m + Vector((0, 0, 0.06))], m, 0.012), LEAF)


BOSSES = [build]
