"""Floor 1, the Verdant Wilds: goblins, and what the wood itself sends.
The Goblin is in goblin.py. See build_enemies.py for how to run this."""
import random

from mathutils import Vector

import gear
from beast_kit import Beast
from biped_kit import Biped
from body_kit import START, blade, box, limb, loft, ring, spike, turned

LEATHER, IRON, IRON_EDGE, WOOD = "3C2B1F", "59636A", "8E9DA3", "3A291D"
SKIN, SKIN_DARK, GOBLIN_EYE = "4C4630", "332F20", "8F7E3C"


def moss_troll():
    """A walking hill with arms down to its ankles."""
    stone, moss, pale = "4A4B3A", "4C6130", "6A6A4E"
    who = Biped("moss_troll", skin=stone, hip=0.62, hip_w=0.25, chest_w=0.36, depth=0.27, belly=0.16, shoulder=1.32, hunch=0.24,
                reach=0.40, splay=0.12, arm=0.105, leg=0.125, stance=0.20, head=1.34, head_r=0.135)
    who.torso(lambda band, at: moss if at.y < -0.02 and band >= 2 else (pale if at.y > 0.2 and band < 3 else stone), lower="3B2F22", belt=LEATHER)
    who.arms(stone, stone, stone, bulk=1.35)
    who.legs(stone, "3B3C2E", bulk=1.15)
    who.head.y += 0.16
    who.begin_head()
    who.face(eyes="F2C14E", glow=0.9, jaw=1.5, brow="3B3C2E", nose=0.55)
    gear.tusks(who, "B5A988", size=0.75, apart=0.62, y=0.85)
    gear.rags(who, "3B2F22", long=0.30, seed=7)
    # The hill on its back.
    who.body.add("chest", loft([ring((0, -0.12, 1.02), 0.34, 0.22, 8), ring((0, -0.14, 1.28), 0.40, 0.30, 8), ring((0, -0.08, 1.50), 0.27, 0.22, 8), ring((0, -0.06, 1.60), 0.08, 0.08, 8)]), lambda band, at: moss if at.z > 1.2 else "3E4F28")
    for foot, up, size, cap in (((-0.20, -0.12, 1.50), (-0.4, -0.2, 1), 0.24, "A8512F"), ((0.02, -0.20, 1.56), (0.1, -0.5, 1), 0.17, "B8743A"), ((0.24, -0.14, 1.46), (0.5, 0, 1), 0.28, "A8512F")):
        gear.mushroom(who.body, "chest", foot, up, size, cap, "B9AC8C")
    # A young tree grows on it.
    who.body.add("chest", limb([((-0.02, -0.06, 1.55), 0.032), ((0.03, -0.10, 1.80), 0.022), ((0.0, -0.06, 1.98), 0.01)], 5), WOOD)
    for at, size in (((0.03, -0.10, 1.90), 0.15), ((-0.09, -0.06, 2.0), 0.11), ((0.1, -0.07, 2.02), 0.10)):
        who.body.add("chest", loft([ring(Vector(at) + Vector((0, 0, -size * 0.6)), size * 0.6, size * 0.6, 6), ring(at, size, size, 6), ring(Vector(at) + Vector((0, 0, size * 0.75)), size * 0.35, size * 0.35, 6)]), "5F7D33", flop=0.5)
    gear.club(who, WOOD, long=0.85, r=0.12, bark="4A3626")
    return who.body


def briar_wolf():
    """A lean wolf with a hedge of thorns for a mane."""
    who = Beast("briar_wolf", hide="37332E", under="5A5245", back=0.84, length=0.42, wide=0.15, deep=0.20)
    who.trunk(waist=0.62, hump=0.05)
    who.legs()
    who.tail(0.5, 0.10, 0.055)
    who.wolf_head(eye="F4B63C", glow=1.0)
    rng = random.Random(3)
    for n in range(17):
        y = 0.52 - n * 0.058
        x = rng.uniform(-0.09, 0.09)
        z = 1.02 + max(0.0, y) * 0.18
        long = 0.24 if y > 0.1 else 0.15
        who.body.add("chest" if y > -0.03 else "pelvis", spike((x, y, z - 0.03), (x * 2.6, y - long * 0.75, z + long), 0.022, 3), "5E3B2A" if n % 3 else "6E4A30")
    for y in (0.40, 0.18, -0.05, -0.28):
        part = "chest" if y > -0.03 else "pelvis"
        who.body.add_pair(part, blade([(0.08, y, 1.03), (0.17, y - 0.04, 1.06), (0.19, y - 0.13, 1.10), (0.10, y - 0.09, 1.06)], (0.135, y - 0.06, 1.075), 0.01), "55702E", flop=0.4)
    return who.body


def sporecap():
    """A fat mushroom that learned to walk. It is full to bursting."""
    stem, cap, spot = "9C8E70", "8E3B2C", "9BE8C8"
    who = Biped("sporecap", skin=stem, hip=0.42, hip_w=0.25, chest_w=0.27, depth=0.25, belly=0.17, shoulder=1.12, hunch=0.02,
                reach=0.50, splay=0.14, arm=0.05, leg=0.10, stance=0.16, head=1.36, head_r=0.16, meat="C9B98E")
    who.torso(lambda band, at: "B3A47F" if at.y > 0.15 else stem)
    who.arms(stem, stem, stem)
    who.legs(stem, "7A6D55")
    who.begin_head()
    c = who.head
    who.body.add("head", loft([ring((0, 0.03, c.z - 0.20), 0.17, 0.16), ring((0, 0.03, c.z + 0.02), 0.19, 0.18)]), stem)
    who.eyes("120E0C", 0.0, c.z - 0.07, 0.45, 0.32, 0.20)
    who.body.add("head", box((0, 0.195, c.z - 0.17), (0.13, 0.04, 0.03)), "120E0C")
    who.body.add("head", loft([ring((0, 0.02, c.z - 0.03), 0.34, 0.34, 11), ring((0, 0.02, c.z - 0.01), 0.60, 0.58, 11), ring((0, 0.0, c.z + 0.10), 0.62, 0.60, 11), ring((0, -0.02, c.z + 0.32), 0.42, 0.41, 11), ring((0, -0.03, c.z + 0.45), 0.12, 0.12, 11)]), lambda band, at: "C7B68C" if band <= 0 else cap, flop=lambda at: max(0.0, abs(at.x) - 0.3))
    for x, y, z, size in ((0.3, 0.34, 0.20, 0.11), (-0.22, 0.42, 0.18, 0.14), (0.02, 0.24, 0.38, 0.12), (-0.42, 0.05, 0.22, 0.10), (0.40, -0.12, 0.24, 0.13), (-0.1, -0.3, 0.33, 0.13), (0.46, 0.18, 0.12, 0.08)):
        who.body.add("head", box((x, y, c.z + z), (size, size, size * 0.6), turned(x=-y * 60, y=x * 60), 0.7), spot, glow=0.7)
    for x, y, z in ((0.26, 0.2, 0.86), (-0.29, 0.14, 0.74), (0.12, 0.38, 0.72), (-0.14, 0.36, 0.92)):
        who.body.add("chest", spike((x * 0.85, y * 0.85, z), (x * 1.12, y * 1.12, z + 0.02), 0.055, 6), spot, glow=0.8)
    for x, y in ((-0.31, -0.05), (0.28, -0.14)):
        gear.mushroom(who.body, "chest", (x * 0.8, y, 0.96), (x * 2, y, 0.8), 0.16, cap, stem)
    return who.body


def _goblin(name, hood=None):
    who = Biped(name, skin=SKIN, hip=0.74, hip_w=0.20, chest_w=0.22, depth=0.17, belly=0.06, shoulder=1.32, hunch=0.16,
                reach=0.66, splay=0.08, arm=0.05, leg=0.075, stance=0.16, head=1.50, head_r=0.19)
    who.torso("262026" if not hood else hood, lower="262026", belt=LEATHER)
    who.arms(SKIN, SKIN, SKIN, claws=SKIN_DARK)
    who.legs("262026", SKIN_DARK, lower=SKIN)
    who.begin_head()
    who.face(eyes=GOBLIN_EYE, glow=0.35, jaw=1.1, brow=SKIN_DARK, nose=1.0)
    c = who.head
    ear = [(0.16, c.y, c.z - 0.04), (0.55, c.y - 0.12, c.z + 0.08), (0.74, c.y - 0.20, c.z + 0.22), (0.50, c.y - 0.12, c.z + 0.20), (0.17, c.y - 0.03, c.z + 0.13)]
    who.body.add_pair("head", blade(ear, (0.38, c.y - 0.08, c.z + 0.09), 0.03), lambda band, at: "4C2F28" if band == 1 else SKIN, flop=lambda at: max(0.0, (abs(at.x) - 0.2) / 0.7))
    gear.tusks(who, "8F866A", size=0.4)
    gear.rags(who, "1C181D", long=0.30, seed=9)
    return who


def goblin_slinger():
    """It keeps away and throws stones. The sling is as long as it is tall."""
    who = _goblin("goblin_slinger", "3E3326")
    c, r = who.head, who.head_r
    # A leather cap with goggles pushed up, and a bag of stones.
    who.body.add("head", loft([ring((0, c.y - 0.01, c.z + r * 0.42), r * 1.12, r * 1.16), ring((0, c.y - 0.03, c.z + r * 0.95), r * 0.86, r * 0.94), ring((0, c.y - 0.04, c.z + r * 1.25), r * 0.3, r * 0.34)]), "5A3B22")
    who.body.add_pair("head", box((0.075, c.y + r * 1.08, c.z + r * 0.72), (0.09, 0.05, 0.08)), "C99A3F", glow=0.25)
    who.body.add("pelvis", box((-0.22, 0.05, 0.70), (0.16, 0.18, 0.20), turned(z=10)), "5A3B22")
    for n, (x, y) in enumerate(((-0.24, 0.04), (-0.19, 0.10), (-0.22, 0.0))):
        who.body.add("pelvis", box((x, y, 0.82), (0.08, 0.08, 0.07), turned(x=20 * n, z=30 * n)), "77766C")
    gear.strap(who, LEATHER)
    gear.begin_carried(who, 0.4)
    h = who.hand
    end = Vector((h.x, h.y + 0.62, h.z - 0.05))
    for x in (-0.03, 0.03):
        who.body.add("carried", limb([(h, 0.010), ((h.x + x, h.y + 0.34, h.z + 0.03), 0.008), (end, 0.008)], 4), "8A6B45", flop=0.3)
    who.body.add("carried", loft([ring(end + Vector((0, 0, -0.08)), 0.05, 0.05, 6), ring(end, 0.10, 0.10, 6), ring(end + Vector((0, 0, 0.08)), 0.05, 0.05, 6)]), "8B8A7E", flop=0.3)
    return who.body


def goblin_doorman():
    """It stole the front door of a house, and it is very proud of it."""
    who = _goblin("goblin_doorman")
    c, r = who.head, who.head_r
    # A cooking pot for a helmet.
    who.body.add("head", loft([ring((0, c.y, c.z + r * 0.35), r * 1.2, r * 1.22), ring((0, c.y, c.z + r * 1.0), r * 1.15, r * 1.17), ring((0, c.y, c.z + r * 1.2), r * 0.95, r * 0.97)]), IRON)
    who.body.add_pair("head", box((r * 1.32, c.y, c.z + r * 0.75), (0.07, 0.03, 0.05)), IRON_EDGE)
    body = who.body
    y, z = 0.50, 0.92
    body.part("shield", (0, y, z))
    boards = ("6B4A2C", "5D3F26", "73522F", "5A3C24", "694829")
    for n, color in enumerate(boards):
        x = -0.36 + n * 0.18
        body.add("shield", box((x, y, z + (0.02 if n % 2 else 0.0)), (0.172, 0.06, 1.46 - abs(n - 2) * 0.05)), color)
    for height in (0.42, 1.40):
        body.add("shield", box((0, y + 0.04, height), (0.90, 0.03, 0.10)), IRON)
        for x in (-0.36, -0.12, 0.12, 0.36):
            body.add("shield", box((x, y + 0.06, height), (0.045, 0.03, 0.045)), IRON_EDGE)
    body.add("shield", box((0.31, y + 0.07, 0.94), (0.06, 0.05, 0.16)), "D9A441", glow=0.2)
    # A wreath still hangs on it.
    for n in range(8):
        turn = turned(y=45 * n)
        at = Vector((0, y + 0.06, 1.12)) + turn @ Vector((0, 0, 0.13))
        body.add("shield", box(at, (0.09, 0.05, 0.07), turn), "4F6B2E" if n % 2 else "60803A")
    body.add("shield", box((0, y + 0.08, 0.98), (0.07, 0.04, 0.07), turned(y=45)), "A33B32")
    return body


BODIES = [moss_troll, briar_wolf, sporecap, goblin_slinger, goblin_doorman]
