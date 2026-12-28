"""Floor 6, the Astral Sanctum: those who prayed to the core until it answered.
See build_enemies.py."""
import math
import random

from mathutils import Vector

import gear
from biped_kit import Biped
from body_kit import Body, blade, box, limb, loft, ring, spike, turned

ROBE, ROBE_DARK, NIGHT = "3B3560", "231F3E", "0D0B1C"
GOLD, GOLD_DARK, MARBLE, MARBLE_DARK = "D1A552", "7D5F30", "A9A6B8", "6C6A80"
STAR, STAR_PALE, RUNE, VOID = "9FD8FF", "F3FAFF", "7FB6FF", "15122B"


def _floating(name, **kw):
    """Robes with nobody's feet under them."""
    measures = dict(skin=NIGHT, hip=1.00, hip_w=0.16, chest_w=0.22, depth=0.15, shoulder=1.52, hunch=0.06, reach=0.90, splay=0.10, arm=0.050, leg=0.045, stance=0.07, head=1.70, head_r=0.12, meat=STAR)
    measures.update(kw)
    who = Biped(name, **measures)
    return who


def _tail(who, cloth, trim):
    """Torn ends of cloth in place of legs, one for each leg of the rig."""
    body, hip = who.body, who.hip
    for side, name in ((-1, "left"), (1, "right")):
        body.part("leg_" + name, (0.08 * side, 0.0, hip * 0.55))
        body.seam("seam_hip_" + name, (0.07 * side, 0, hip - 0.05))
        for n, (x, y, low, r) in enumerate(((0.10, 0.05, 0.22, 0.095), (0.05, -0.08, 0.10, 0.10), (0.15, -0.04, 0.34, 0.075))):
            body.add("leg_" + name, limb([((0.06, y * 0.5, hip - 0.02), r * 1.1), ((x, y, hip * 0.62), r * 1.15), ((x * 1.15, y - 0.10, low + 0.16), r * 0.7), ((x * 1.2, y - 0.18, low), 0.005)], 5), cloth if n != 1 else trim, flop=lambda at: min(max((hip * 0.7 - at.z) * 1.2, 0.0), 0.95), mirror=side < 0)


def star_zealot():
    """It gave the core its face. It got a golden one back."""
    who = _floating("star_zealot")
    body = who.body
    who.torso(ROBE, belt=GOLD_DARK)
    who.arms(ROBE, ROBE_DARK, GOLD_DARK, bulk=1.5)
    _tail(who, ROBE, ROBE_DARK)
    who.begin_head()
    gear.hood(who, ROBE, inside=NIGHT, point=0.4)
    c, r = who.head, who.head_r
    y = c.y + r * 1.22
    # The mask: smooth, with one eye down the middle.
    body.add("head", loft([ring((0, y, c.z - r * 0.85), r * 0.28, r * 0.12, 7), ring((0, y + 0.015, c.z - r * 0.2), r * 0.56, r * 0.24, 7), ring((0, y + 0.01, c.z + r * 0.45), r * 0.52, r * 0.2, 7), ring((0, y, c.z + r * 0.75), r * 0.2, r * 0.1, 7)]), GOLD)
    body.add("head", box((0, y + r * 0.27, c.z + r * 0.05), (0.018, 0.02, r * 0.75)), STAR_PALE, glow=1.0)
    gear.halo(who, GOLD, r=0.23, back=0.16, up=0.03, rays=11, glow=0.45)
    gear.rags(who, GOLD_DARK, long=0.5, wide=0.45, seed=40, back=False)
    gear.sword(who, GOLD, GOLD_DARK, long=0.60, wide=0.04, edge=STAR_PALE, curve=0.24, guard=False)
    return body


def rune_colossus():
    """Blocks of a temple that hold each other in the air. Nothing joins them."""
    body = Body("rune_colossus")
    body.part("pelvis", (0, 0, 0.72))
    body.seam("seam_waist", (0, 0, 0.90))
    body.add("pelvis", box((0, 0, 0.72), (0.40, 0.28, 0.20), top=1.2), MARBLE_DARK)
    body.add("pelvis", spike((0, 0, 0.92), (0, 0, 1.06), 0.10, 5), RUNE, glow=0.9)
    body.part("chest", (0, 0.03, 1.32))
    body.seam("seam_neck", (0, 0.04, 1.66))
    body.add("chest", box((0, 0.03, 1.32), (0.78, 0.42, 0.52), turned(x=-6), top=1.12), MARBLE)
    body.add("chest", box((0, 0.03, 1.60), (0.62, 0.34, 0.07), turned(x=-6)), MARBLE_DARK)
    body.add("chest", box((0, 0.26, 1.30), (0.34, 0.05, 0.34), turned(y=45)), GOLD_DARK)
    body.add("chest", box((0, 0.285, 1.30), (0.20, 0.05, 0.20), turned(y=45)), STAR_PALE, glow=1.0)
    for x, z, high in ((-0.29, 1.34, 0.26), (0.29, 1.34, 0.26)):
        body.add("chest", box((x, 0.255, z), (0.035, 0.03, high)), RUNE, glow=0.9)
        body.add("chest", box((x * 0.92, 0.255, z + 0.10), (0.10, 0.03, 0.03)), RUNE, glow=0.9)
    body.part("head", (0, 0.06, 1.86))
    body.add("head", box((0, 0.06, 1.86), (0.26, 0.28, 0.26), top=0.85), MARBLE)
    body.add("head", box((0, 0.21, 1.86), (0.20, 0.03, 0.045)), STAR_PALE, glow=1.0)
    for side in (-1, 1):
        body.add("head", spike((0.13 * side, 0.04, 1.92), (0.26 * side, -0.02, 2.14), 0.05), GOLD)
    for side, name in ((-1, "left"), (1, "right")):
        flip = side < 0
        body.part("arm_" + name, (0.62 * side, 0.03, 1.10))
        body.seam("seam_shoulder_" + name, (0.54 * side, 0.03, 1.48))
        body.add("arm_" + name, box((0.60, 0.03, 1.46), (0.30, 0.34, 0.30), turned(y=14), 0.8), MARBLE, mirror=flip)
        body.add("arm_" + name, box((0.62, 0.03, 1.16), (0.17, 0.19, 0.22)), MARBLE_DARK, mirror=flip)
        body.add("arm_" + name, box((0.64, 0.07, 0.76), (0.32, 0.34, 0.42), top=0.75), MARBLE, mirror=flip)
        body.add("arm_" + name, box((0.64, 0.07, 0.94), (0.30, 0.32, 0.04)), RUNE, mirror=flip, glow=0.8)
        body.add("arm_" + name, box((0.64, 0.24, 0.72), (0.05, 0.03, 0.20)), RUNE, mirror=flip, glow=0.9)
        body.part("leg_" + name, (0.20 * side, 0.02, 0.34))
        body.seam("seam_hip_" + name, (0.18 * side, 0, 0.62))
        body.add("leg_" + name, box((0.20, 0.0, 0.46), (0.22, 0.24, 0.20)), MARBLE_DARK, mirror=flip)
        body.add("leg_" + name, box((0.21, 0.04, 0.16), (0.30, 0.38, 0.28), top=0.78), MARBLE, mirror=flip)
        body.add("leg_" + name, box((0.21, 0.04, 0.33), (0.22, 0.26, 0.035)), RUNE, mirror=flip, glow=0.8)
    # Splinters that circle it.
    for x, y, z in ((0.40, -0.28, 1.70), (-0.46, -0.24, 1.62), (0.10, -0.38, 1.44)):
        body.add("chest", box((x, y, z), (0.09, 0.09, 0.15), turned(x=30, y=25, z=20)), MARBLE_DARK, flop=0.8)
    return body


def blade_wraith():
    """A swordsman who was cut out of the world. Only the edge is left."""
    who = _floating("blade_wraith", chest_w=0.19, depth=0.12, shoulder=1.44, hunch=0.24, reach=0.80, head=1.58, arm=0.040)
    body = who.body
    who.torso(VOID, lower=ROBE_DARK)
    who.arms(VOID, VOID, STAR, bulk=0.9)
    _tail(who, ROBE_DARK, VOID)
    who.begin_head()
    gear.hood(who, VOID, inside=NIGHT, eyes=STAR_PALE, point=1.6)
    gear.cape(who, ROBE_DARK, long=0.80, wide=1.1, seed=44)
    e, h = who.elbow, who.hand
    for side, name in ((-1, "left"), (1, "right")):
        part = "arm_" + name
        x = h.x * side
        # The forearm is a sword.
        outline = [(x, h.y - 0.04, h.z + 0.16), (x, h.y + 0.08, h.z + 0.14), (x, h.y + 0.20, h.z - 0.24), (x, h.y + 0.10, h.z - 0.64), (x, h.y + 0.01, h.z - 0.30)]
        body.add(part, blade(outline, (x, h.y + 0.07, h.z - 0.18), 0.02), lambda band, at: STAR_PALE if at.y > h.y + 0.09 else STAR, glow=0.65)
        body.add(part, blade([(e.x * side, e.y - 0.02, e.z + 0.03), (e.x * side, e.y + 0.03, e.z - 0.04), (e.x * side, e.y - 0.26, e.z + 0.14)], (e.x * side, e.y - 0.07, e.z + 0.05), 0.012), STAR, glow=0.5)
    for n in range(4):
        z = who.top - 0.06 - n * 0.10
        body.add("chest", spike((0, who.lean(z) - who.depth * 0.8, z), (0, who.lean(z) - who.depth - 0.16, z + 0.10), 0.025, 3), STAR, glow=0.5)
    return body


def dying_star():
    """A saint with a star locked in its ribs. When the cage breaks, everything
    falls towards it first."""
    who = Biped("dying_star", skin=MARBLE_DARK, hip=0.78, hip_w=0.20, chest_w=0.29, depth=0.24, shoulder=1.42, hunch=0.16, reach=0.62, splay=0.14, arm=0.060, leg=0.085, stance=0.16, head=1.64, head_r=0.12, meat=STAR)
    body, hip, top = who.body, who.hip, who.top
    body.part("pelvis", (0, 0, hip))
    body.seam("seam_waist", (0, 0, hip + 0.10))
    body.add("pelvis", loft([ring((0, 0, hip - 0.12), 0.13, 0.11), ring((0, 0, hip), 0.21, 0.17), ring((0, 0, hip + 0.10), 0.17, 0.14)]), ROBE_DARK)
    body.part("chest", (0, 0.06, 1.16))
    body.seam("seam_neck", who.neck)
    middle = Vector((0, 0.07, 1.16))
    # The star.
    body.add("chest", loft([ring(middle + Vector((0, 0, -0.17)), 0.05, 0.05, 7), ring(middle + Vector((0, 0, -0.08)), 0.15, 0.15, 7), ring(middle + Vector((0, 0, 0.08)), 0.15, 0.15, 7), ring(middle + Vector((0, 0, 0.17)), 0.05, 0.05, 7)]), STAR_PALE, glow=1.0)
    for n in range(8):
        angle = math.tau * n / 8
        way = Vector((math.cos(angle), math.sin(angle), 0))
        body.add("chest", limb([(middle + way * 0.10 + Vector((0, 0, -0.30)), 0.022), (middle + way * 0.28 + Vector((0, 0, -0.04)), 0.026), (middle + way * 0.24 + Vector((0, 0, 0.15)), 0.026), (Vector((0, who.lean(top), top)) + way * 0.10, 0.022)], 5), GOLD_DARK)
    body.add("chest", loft([ring((0, who.lean(top), top - 0.07), 0.27, 0.17), ring((0, who.lean(top), top + 0.03), 0.16, 0.12)]), MARBLE_DARK)
    body.add("chest", loft([ring((0, 0.0, hip + 0.04), 0.13, 0.11), ring((0, 0.03, hip + 0.14), 0.16, 0.14)]), ROBE_DARK)
    who.arms(MARBLE_DARK, MARBLE, MARBLE)
    who.legs(ROBE_DARK, MARBLE_DARK)
    gear.rags(who, ROBE, long=0.52, seed=46)
    who.begin_head()
    who.face(skin=MARBLE)
    c, r = who.head, who.head_r
    # Its eyes are bound.
    body.add("head", loft([ring((0, c.y + 0.005, c.z - 0.01), r * 1.10, r * 1.16), ring((0, c.y + 0.0, c.z + 0.05), r * 1.12, r * 1.18)]), GOLD)
    gear.halo(who, GOLD, r=0.26, back=0.13, up=0.06, rays=7, glow=0.6)
    for n in range(4):
        way = Vector((math.cos(n * 1.7 + 0.4), math.sin(n * 1.7 + 0.4), 0))
        at = middle + way * 0.50 + Vector((0, 0, 0.12 * (n % 2) - 0.05))
        body.add("chest", box(at, (0.07, 0.07, 0.10), turned(x=40 * n, y=30, z=20 * n)), MARBLE_DARK, flop=0.7)
    return body


def astromancer():
    """It drew the map of the sky, and now it corrects the sky."""
    who = Biped("astromancer", skin="8D8598", hip=0.92, hip_w=0.16, chest_w=0.20, depth=0.14, shoulder=1.44, hunch=0.14, reach=0.84, splay=0.12, arm=0.045, leg=0.06, head=1.58, head_r=0.115)
    body = who.body
    who.torso(ROBE, belt=GOLD)
    who.arms(ROBE, ROBE_DARK, who.skin, bulk=1.8)
    who.legs(ROBE_DARK, ROBE_DARK)
    gear.robe(who, ROBE, trim=ROBE_DARK, wide=2.2, bottom=0.03, ragged=0.05)
    gear.cape(who, ROBE_DARK, long=1.20, wide=1.2)
    who.begin_head()
    who.face(eyes=STAR_PALE, glow=1.0, nose=0.7)
    c, r = who.head, who.head_r
    # The hat bends under its own height.
    body.add("head", loft([ring((0, c.y, c.z + 0.05), 0.33, 0.33, 11), ring((0, c.y, c.z + 0.075), 0.31, 0.31, 11), ring((0, c.y - 0.01, c.z + 0.09), 0.145, 0.15, 11), ring((0, c.y - 0.03, c.z + 0.26), 0.10, 0.105, 11), ring((0.03, c.y - 0.09, c.z + 0.42), 0.055, 0.06, 11, turned(x=30)), ring((0.08, c.y - 0.22, c.z + 0.50), 0.006, 0.006, 11, turned(x=70))]), lambda band, at: ROBE if band != 2 else GOLD, flop=lambda at: min(max((at.z - c.z - 0.2) * 1.6, 0.0), 0.7))
    for x, z in ((-0.06, 0.19), (0.05, 0.27), (0.0, 0.14)):
        body.add("head", box((x, c.y + 0.115 - (z - 0.14) * 0.35, c.z + z), (0.03, 0.03, 0.03), turned(y=45)), STAR_PALE, glow=1.0)
    beard = [(-0.09, c.y + 0.09, c.z - 0.05), (0.09, c.y + 0.09, c.z - 0.05), (0.06, c.y + 0.14, c.z - 0.28), (0.0, c.y + 0.15, c.z - 0.50), (-0.06, c.y + 0.14, c.z - 0.28)]
    body.add("head", blade(beard, (0, c.y + 0.17, c.z - 0.18), 0.03), "B9BED6", flop=lambda at: min(max((c.z - 0.1 - at.z) * 1.5, 0.0), 0.6))
    top = gear.staff(who, GOLD_DARK, up=0.86, down=0.80)
    at = top + Vector((0, 0, 0.16))
    # An armillary sphere: two rings around a small star.
    for turn in (turned(x=90), turned(x=60, y=70)):
        for n in range(10):
            a, b = (at + turn @ Vector((math.cos(math.tau * k / 10) * 0.16, math.sin(math.tau * k / 10) * 0.16, 0)) for k in (n, n + 1))
            body.add("carried", limb([(a, 0.012), (b, 0.012)], 3), GOLD)
    body.add("carried", loft([ring(at + Vector((0, 0, -0.07)), 0.012, 0.012, 5), ring(at, 0.06, 0.06, 5), ring(at + Vector((0, 0, 0.07)), 0.012, 0.012, 5)]), STAR_PALE, glow=1.0)
    return body


def mirror_squire():
    """It polishes the mirror. You are the only one who sees yourself in it."""
    who = Biped("mirror_squire", skin=MARBLE, hip=0.86, hip_w=0.17, chest_w=0.24, depth=0.16, shoulder=1.46, hunch=0.06, arm=0.055, leg=0.078, head=1.66, head_r=0.12, meat=STAR)
    body = who.body
    who.torso(MARBLE_DARK, lower=ROBE_DARK, belt=GOLD)
    who.arms(MARBLE_DARK, MARBLE, GOLD_DARK)
    who.legs(MARBLE_DARK, GOLD_DARK, lower=MARBLE)
    who.begin_head()
    gear.great_helm(who, MARBLE, slit=NIGHT, eyes=STAR, cross=GOLD)
    c = who.head
    for side in (-1, 1):
        body.add("head", blade([(0.13 * side, c.y - 0.02, c.z + 0.02), (0.15 * side, c.y - 0.06, c.z + 0.14), (0.27 * side, c.y - 0.20, c.z + 0.34), (0.22 * side, c.y - 0.16, c.z + 0.10)], (0.18 * side, c.y - 0.09, c.z + 0.13), 0.012), GOLD)
    gear.breastplate(who, MARBLE, GOLD)
    gear.pauldrons(who, MARBLE, 1.1)
    gear.cape(who, ROBE, long=1.05, wide=1.0)
    gear.rags(who, ROBE, long=0.44, seed=48)
    gear.sword(who, STAR, GOLD, long=0.72, wide=0.035, edge=STAR_PALE, glow=0.45)
    y, z = 0.46, 0.92
    body.part("shield", (0, y, z))
    def oval(size, depth):
        return [(math.cos(math.tau * n / 12) * 0.40 * size, y + depth, z + math.sin(math.tau * n / 12) * 0.68 * size) for n in range(12)]
    body.add("shield", blade(oval(1.0, 0.0), (0, y, z), 0.045), GOLD)
    body.add("shield", blade(oval(0.84, 0.035), (0, y + 0.035, z), 0.03), lambda band, at: STAR if at.x + at.z < z else "C9E6F7", glow=0.35)
    for n in range(12):
        angle = math.tau * n / 12
        foot = Vector((math.cos(angle) * 0.39, y, z + math.sin(angle) * 0.67))
        body.add("shield", spike(foot, foot + Vector((math.cos(angle) * 0.09, 0, math.sin(angle) * (0.18 if n in (3, 9) else 0.09))), 0.035), GOLD)
    return body


BODIES = [star_zealot, rune_colossus, blade_wraith, dying_star, astromancer, mirror_squire]
