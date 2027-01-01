"""Floor 3, the Hollow Depths: kobolds who dig, and what they dug up.
See build_enemies.py."""
import math
import random

from mathutils import Vector

import gear
from biped_kit import Biped
from body_kit import MEAT, Body, blade, box, limb, loft, ring, spike, turned

SCALE, SCALE_DARK, BELLY = "6B4B38", "432E26", "8C6B4C"
IRON, IRON_EDGE, WOOD, LEATHER, WAX = "535A60", "8C99A0", "3A291D", "3B2A20", "CDBE98"
CRYSTAL, CRYSTAL_PALE, EYE = "4FC7D9", "A8F0F2", "FFC44D"


def _kobold(name, cloth="3F3A34", hunch=0.18):
    who = Biped(name, skin=SCALE, hip=0.70, hip_w=0.17, chest_w=0.20, depth=0.15, belly=0.04, shoulder=1.24, hunch=hunch, reach=0.62, splay=0.08,
                arm=0.048, leg=0.072, stance=0.15, head=1.42, head_r=0.13)
    who.torso(lambda band, at: BELLY if at.y > 0.10 and band < 3 else SCALE, lower=cloth, belt=LEATHER)
    who.arms(SCALE, SCALE, SCALE_DARK, claws="1C1512")
    who.legs(cloth, SCALE_DARK, lower=SCALE)
    who.begin_head()
    body, c, r = who.body, who.head, who.head_r
    across = turned(x=-98)
    snout = [ring((0, c.y - 0.08, c.z), r * 0.8, r * 0.85, 8, across), ring((0, c.y + 0.04, c.z + 0.01), r * 1.0, r * 0.92, 8, across), ring((0, c.y + 0.16, c.z - 0.02), r * 0.62, r * 0.52, 8, across), ring((0, c.y + 0.36, c.z - 0.06), r * 0.36, r * 0.30, 8, across)]
    body.add("head", loft(snout), SCALE)
    body.add("head", loft([ring((0, c.y + 0.02, c.z - 0.08), 0.08, 0.035, 6, across), ring((0, c.y + 0.31, c.z - 0.14), 0.035, 0.02, 6, across)]), SCALE_DARK)
    for y in (0.18, 0.25, 0.32):
        body.add_pair("head", spike((0.055 - (y - 0.18) * 0.12, c.y + y, c.z - 0.06), (0.055 - (y - 0.18) * 0.12, c.y + y, c.z - 0.115), 0.014, 3), "C9BD9C")
    body.add_pair("head", box((0.085, c.y + 0.13, c.z + 0.065), (0.04, 0.06, 0.05), turned(z=-26)), EYE, glow=0.8)
    body.add_pair("head", limb([((0.07, c.y - 0.06, c.z + 0.08), 0.03), ((0.13, c.y - 0.20, c.z + 0.16), 0.022), ((0.12, c.y - 0.32, c.z + 0.30), 0.004)], 5), "B5A988")
    body.add("pelvis", limb([((0, -0.10, 0.70), 0.075), ((0.03, -0.34, 0.50), 0.05), ((-0.04, -0.62, 0.42), 0.008)], 6), SCALE, flop=lambda at: min(max((-at.y - 0.12) / 0.5, 0.0), 1.0))
    gear.rags(who, cloth, long=0.26, seed=5, back=False)
    return who


def _hat_with_candle(who):
    c, body = who.head, who.body
    body.add("head", loft([ring((0, c.y, c.z + 0.075), 0.20, 0.20, 9), ring((0, c.y, c.z + 0.10), 0.19, 0.19, 9), ring((0, c.y - 0.01, c.z + 0.18), 0.13, 0.13, 9), ring((0, c.y - 0.01, c.z + 0.22), 0.04, 0.04, 9)]), IRON)
    gear.candle(body, "head", (0, c.y + 0.10, c.z + 0.15), 0.09, 0.026, WAX)


def kobold_digger():
    """A candle on the hat, a pick in the hand. A crowd of them is a river of lights."""
    who = _kobold("kobold_digger")
    _hat_with_candle(who)
    gear.strap(who, LEATHER)
    gear.pickaxe(who, IRON, WOOD, shaft=0.46, size=0.26)
    return who.body


def crystalback():
    """An ogre who slept too long in the dark. The cave grew into it."""
    skin, dark = "545B66", "3A3F49"
    who = Biped("crystalback", skin=skin, hip=0.66, hip_w=0.24, chest_w=0.35, depth=0.25, belly=0.14, shoulder=1.30, hunch=0.24, reach=0.42, splay=0.12, arm=0.11, leg=0.12, stance=0.19,
                head=1.36, head_r=0.13)
    who.torso(lambda band, at: "6E7480" if at.y > 0.2 and band < 3 else skin, lower="2E2A28", belt=LEATHER)
    who.arms(skin, dark, dark, bulk=1.4)
    who.legs(skin, dark, bulk=1.1)
    who.head.y += 0.14
    who.begin_head()
    who.face(jaw=1.5, brow=dark, nose=0.4)
    gear.tusks(who, "B5A988", size=0.7, apart=0.6, y=0.85)
    # It has no eyes left. Crystals grow there.
    c, body = who.head, who.body
    for side in (-1, 1):
        gear.crystal(body, "head", (0.05 * side, c.y + 0.08, c.z + 0.02), (0.09 * side, c.y + 0.24, c.z + 0.10), 0.03, CRYSTAL_PALE, 0.9)
    gear.rags(who, "2E2A28", long=0.30, seed=8)
    for x, y, z, long, r in ((0.0, -0.16, 1.32, 0.62, 0.10), (-0.20, -0.12, 1.32, 0.48, 0.085), (0.21, -0.12, 1.30, 0.52, 0.09), (-0.09, -0.22, 1.12, 0.40, 0.07), (0.11, -0.22, 1.10, 0.42, 0.07), (0.30, -0.04, 1.34, 0.30, 0.06), (-0.31, -0.02, 1.36, 0.34, 0.06)):
        way = Vector((x * 1.4, y * 2.2, 0.8)).normalized()
        gear.crystal(body, "chest", (x, y, z), Vector((x, y, z)) + way * long, r, CRYSTAL if r < 0.09 else CRYSTAL_PALE, 0.55)
    e, h = who.elbow, who.hand
    for side, name in ((-1, "left"), (1, "right")):
        gear.crystal(body, "arm_" + name, (e.x * side, e.y, e.z), ((e.x + 0.2) * side, e.y - 0.12, e.z + 0.16), 0.05, CRYSTAL, 0.5)
        # One fist is only crystal.
    for way in ((0, 0.3, -0.2), (0.2, 0.16, -0.12), (-0.12, 0.2, -0.22), (0.05, 0.26, 0.1)):
        gear.crystal(body, "arm_right", (h.x, h.y, h.z + 0.02), h + Vector(way), 0.07, CRYSTAL, 0.6)
    return body


def cave_weaver():
    """A pale spider as large as a pony. It waits on the ceiling."""
    shell, dark, joint = "7D7468", "3D3734", "A79C88"
    body = Body("cave_weaver")
    across = turned(x=-90)
    body.part("pelvis", (0, -0.42, 0.72))
    body.seam("seam_waist", (0, -0.12, 0.62))
    back = [ring((0, -0.95, 0.74), 0.10, 0.10, 9, across), ring((0, -0.80, 0.80), 0.30, 0.28, 9, across), ring((0, -0.52, 0.80), 0.38, 0.36, 9, across), ring((0, -0.24, 0.68), 0.22, 0.20, 9, across), ring((0, -0.12, 0.62), 0.09, 0.09, 9, across)]
    body.add("pelvis", loft(back), lambda band, at: MEAT if band == -2 else (dark if at.z > 0.95 else shell))
    for n in range(4):
        body.add("pelvis", blade([(0, -0.84 + n * 0.16, 1.10 + (0.04 if n in (1, 2) else 0)), (0.10, -0.76 + n * 0.16, 1.09), (0, -0.70 + n * 0.16, 1.15), (-0.10, -0.76 + n * 0.16, 1.09)], (0, -0.76 + n * 0.16, 1.14), 0.02), CRYSTAL, glow=0.45)
    body.part("chest", (0, 0.08, 0.60))
    body.seam("seam_neck", (0, 0.24, 0.60))
    body.add("chest", loft([ring((0, -0.14, 0.60), 0.10, 0.09, 8, across), ring((0, -0.02, 0.62), 0.22, 0.16, 8, across), ring((0, 0.16, 0.62), 0.22, 0.15, 8, across), ring((0, 0.28, 0.60), 0.11, 0.10, 8, across)]), lambda band, at: MEAT if band == -1 else dark)
    body.part("head", (0, 0.38, 0.60))
    body.add("head", loft([ring((0, 0.22, 0.60), 0.09, 0.08, 8, across), ring((0, 0.34, 0.62), 0.16, 0.13, 8, across), ring((0, 0.48, 0.58), 0.10, 0.08, 8, across)]), lambda band, at: MEAT if band == -1 else shell)
    for x, z, size in ((0.05, 0.66, 0.05), (0.11, 0.68, 0.035), (0.04, 0.73, 0.03), (0.09, 0.60, 0.028)):
        body.add_pair("head", box((x, 0.47 - x * 0.5, z), (size, size, size), turned(z=20)), "D7F26B", glow=1.0)
    body.add_pair("head", limb([((0.06, 0.46, 0.56), 0.035), ((0.09, 0.58, 0.50), 0.028), ((0.03, 0.62, 0.36), 0.004)], 5), dark)
    for side, name in ((-1, "left"), (1, "right")):
        for part, seam, roots in (("arm_" + name, "seam_shoulder_" + name, ((0.16, 0.62), (0.06, 0.28))), ("leg_" + name, "seam_hip_" + name, ((-0.02, -0.20), (-0.08, -0.62)))):
            body.part(part, (0.42 * side, roots[0][1] * 0.6, 0.62))
            body.seam(seam, (0.18 * side, roots[0][0], 0.62))
            for y, reach in roots:
                path = [((0.10, y, 0.60), 0.05), ((0.24, y + reach * 0.10, 0.72), 0.045), ((0.52, y + reach * 0.45, 1.06), 0.040), ((0.74, y + reach * 0.75, 0.52), 0.030), ((0.90, y + reach, 0.0), 0.006)]
                body.add(part, limb(path, 5), lambda band, at: MEAT if band == -1 else (joint if band == 1 else (shell if band == 2 else dark)), mirror=side < 0)
    return body


def shardhusk():
    """A miner the crystal swallowed. It hums, louder and louder."""
    who = Biped("shardhusk", skin="4A4A50", hip=0.80, hip_w=0.18, chest_w=0.25, depth=0.18, shoulder=1.38, hunch=0.16, reach=0.64, splay=0.10, arm=0.06, leg=0.085, head=1.56, head_r=0.13, meat=CRYSTAL)
    who.torso("4A4440", lower="332F2D", belt=LEATHER)
    who.arms("4A4440", CRYSTAL, CRYSTAL)
    who.legs("332F2D", "2A2624")
    who.begin_head()
    who.face(eyes=CRYSTAL_PALE, glow=1.0, brow="38383D")
    body, c = who.body, who.head
    gear.crystals(body, "chest", (0.06, 0.08, 1.24), (0.3, 1, 0.3), 7, 0.36, CRYSTAL_PALE, 0.9, 0.7, 3)
    gear.crystals(body, "chest", (-0.14, -0.10, 1.34), (-0.5, -0.5, 1), 7, 0.46, CRYSTAL, 0.7, 0.6, 4)
    gear.crystals(body, "head", (0.05, c.y - 0.03, c.z + 0.09), (0.5, -0.2, 1), 4, 0.28, CRYSTAL_PALE, 0.9, 0.5, 6)
    h = who.hand
    for side, name in ((-1, "left"), (1, "right")):
        gear.crystal(body, "arm_" + name, (h.x * side, h.y, h.z + 0.08), ((h.x + 0.05) * side, h.y + 0.10, h.z - 0.30), 0.06, CRYSTAL, 0.8)
        gear.crystal(body, "leg_" + name, (0.16 * side, 0.0, 0.52), (0.36 * side, 0.02, 0.70), 0.05, CRYSTAL, 0.7)
    return body


def kobold_geomancer():
    """It sings to the rock, and the rock stands up."""
    who = _kobold("kobold_geomancer", cloth="2E4A50", hunch=0.12)
    body, c = who.body, who.head
    # A cloak and a collar of bones and crystals.
    gear.cape(who, "2E4A50", long=0.86, wide=1.25)
    for n in range(7):
        angle = math.pi * (n / 6.0)
        x, y = math.cos(angle) * 0.20, who.neck.y + math.sin(angle) * 0.13
        body.add("chest", spike((x, y, 1.23), (x * 1.5, y + math.sin(angle) * 0.09, 1.14), 0.026), "C9BD9C" if n % 2 else CRYSTAL_PALE, glow=0.0 if n % 2 else 0.8)
    for x, long in ((-0.09, 0.26), (0.0, 0.38), (0.09, 0.26)):
        gear.crystal(body, "head", (x, c.y - 0.05, c.z + 0.08), (x * 1.9, c.y - 0.12, c.z + 0.10 + long), 0.034, CRYSTAL_PALE, 0.9)
    top = gear.staff(who, WOOD, up=0.86, down=0.58)
    gear.crystal(body, "carried", top + Vector((0, 0, -0.06)), top + Vector((0, 0, 0.32)), 0.075, CRYSTAL_PALE, 1.0)
    for angle in (0.4, 2.5, 4.6):
        body.add("carried", limb([(top + Vector((0, 0, -0.10)), 0.018), (top + Vector((math.cos(angle) * 0.12, math.sin(angle) * 0.12, 0.02)), 0.016), (top + Vector((math.cos(angle) * 0.07, math.sin(angle) * 0.07, 0.16)), 0.005)], 4), WOOD)
    return body


def kobold_carter():
    """It pushes its mine cart in front of it, and it does not look where."""
    who = _kobold("kobold_carter", hunch=0.26)
    _hat_with_candle(who)
    body = who.body
    y, z = 0.72, 0.52
    body.part("shield", (0, y, z))
    # An iron tub, narrow at the foot, with a heap of crystals.
    body.add("shield", box((0, y, 0.52), (0.62, 0.62, 0.56), top=1.28), IRON)
    body.add("shield", box((0, y, 0.80), (0.86, 0.86, 0.07)), IRON_EDGE)
    body.add("shield", box((0, y, 0.40), (0.72, 0.70, 0.05)), RUST)
    body.add("shield", box((0, y + 0.40, 0.56), (0.10, 0.05, 0.52), turned(x=-11)), RUST)
    for side in (-1, 1):
        for forward in (-0.2, 0.2):
            across = turned(y=90)
            body.add("shield", loft([ring((0.27 * side, y + forward, 0.15), 0.15, 0.15, 9, across), ring((0.34 * side, y + forward, 0.15), 0.15, 0.15, 9, across)]), "2B2A2C")
        body.add("shield", limb([((0.26 * side, y - 0.36, 0.74), 0.022), ((0.26 * side, y - 0.52, 0.84), 0.022)], 5), WOOD)
    rng = random.Random(11)
    for n in range(9):
        x, forward = rng.uniform(-0.26, 0.26), rng.uniform(-0.26, 0.26)
        gear.crystal(body, "shield", (x, y + forward, 0.74), (x * 1.5, y + forward * 1.5, 0.74 + rng.uniform(0.22, 0.46)), rng.uniform(0.05, 0.085), CRYSTAL if n % 3 else CRYSTAL_PALE, 0.7)
    return body


RUST = "6A432F"
BODIES = [kobold_digger, crystalback, cave_weaver, shardhusk, kobold_geomancer, kobold_carter]
