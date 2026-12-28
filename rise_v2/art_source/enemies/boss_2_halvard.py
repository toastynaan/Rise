"""Halvard, King Beneath the Throne. His people chained him to it so that he
would never leave them. He carries it on his back, bent double. When the chains
break he takes it in both hands."""
import math

from mathutils import Vector

import gear
from body_kit import blade, box, limb, loft, ring, spike, turned
from boss_kit import Giant

SKIN, PALE = "5F5147", "7A6A5A"
CRIMSON, WINE, GOLD, GLOW = "5A1A22", "3A1118", "C08F35", "FFD98A"
STONE, SHADE, IRON = "6F6857", "4D483C", "3A3836"


def build():
    who = Giant("halvard", dark="2A1614", skin=SKIN, hip=0.88, hip_w=0.17, chest_w=0.29, depth=0.17, shoulder=1.48, hunch=0.06,
                reach=0.62, splay=0.07, arm=0.066, leg=0.085, stance=0.16, head=1.70, head_r=0.125)
    rig = who.body
    who.torso(lambda band, at: WINE if band < 2 else SKIN, lower=WINE, belt=GOLD)
    who.arms(SKIN, PALE, PALE, 1.35, claws="2B2622")
    who.legs(SKIN, IRON, SKIN, 1.0)
    # The ribs show.
    for n in range(4):
        f = who.front(1.13 + n * 0.075, -0.005)
        rig.add_pair("chest", limb([(f, 0.011), (f + Vector((0.12, -0.03, 0.02)), 0.014), (f + Vector((0.22, -0.11, 0.05)), 0.01)], 4), PALE)
    who.begin_head()
    who.face(GLOW, 0.9, jaw=0.85, brow=SKIN, nose=0.35)
    c, r = who.head, who.head_r
    # Beard and crown.
    for n in range(7):
        x = (n - 3) * r * 0.27
        rig.add("head", spike((x, c.y + r * 0.75, c.z - r * 0.6), (x * 0.7, c.y + r * 0.95, c.z - r * (2.7 - abs(n - 3) * 0.35)), r * 0.2), "8F8778" if n % 2 else "6F695D")
    rig.joint("crown", (0, c.y - r * 0.1, c.z + r * 0.8), "head")
    rig.add("crown", loft([ring((0, c.y - r * 0.05, c.z + r * 0.55), r * 1.14, r * 1.2, 9), ring((0, c.y - r * 0.08, c.z + r * 0.95), r * 1.2, r * 1.26, 9)]), GOLD, glow=0.12)
    for n in range(9):
        a = math.tau * (n + 0.5) / 9
        if n == 6:
            continue
        foot = Vector((math.cos(a) * r * 1.12, c.y - r * 0.08 + math.sin(a) * r * 1.18, c.z + r * 0.9))
        rig.add("crown", spike(foot, foot + Vector((math.cos(a) * r * 0.25, math.sin(a) * r * 0.25, r * (1.0 if n % 2 else 0.65))), r * 0.2), GOLD, glow=0.12)
    rig.add("crown", box((0, c.y + r * 1.2, c.z + r * 0.78), (r * 0.32, r * 0.16, r * 0.32), turned(y=45)), "C23A3A", glow=0.5)
    _cloth(who)
    _throne(rig, "throne", Vector((0, -0.42, 1.38)), "chest")
    for side in (1, -1):
        gear.chain(rig, "throne", (side * 0.31, -0.24, 1.72), (side * 0.24, 0.13, 1.50), IRON, 7, 0.024)
        gear.chain(rig, "throne", (side * 0.24, 0.14, 1.48), (side * 0.10, 0.17, 1.14), IRON, 5, 0.024)
        rig.add("fore_right" if side > 0 else "fore_left", loft([ring((side * who.hand.x, who.hand.y - 0.01, who.hand.z + 0.13), 0.095, 0.095, 7), ring((side * who.hand.x, who.hand.y - 0.01, who.hand.z + 0.21), 0.095, 0.095, 7)]), IRON)
    # The same throne on a beam, for the second half. Hidden until then.
    hand = who.hold("hammer")
    rig.add("hammer", limb([(hand + Vector((0, -0.45, 0)), 0.032), (hand + Vector((0, 0.95, 0)), 0.032)], 6), IRON)
    _throne(rig, "hammer", hand + Vector((0, 1.12, 0)), None, lying=True)
    gear.chain(rig, "hammer", hand + Vector((0.03, 0.7, 0.05)), hand + Vector((0.10, 0.45, -0.42)), IRON, 7, 0.024)
    return rig


def _cloth(who):
    rig = who.body
    gear.rags(who, CRIMSON, long=0.62, wide=0.95, seed=8)
    rig.joint("cape", (0, -0.12, 1.46), "chest")
    for n in range(6):
        x = -0.30 + n * 0.12
        top, low = Vector((x, -0.15, 1.46)), Vector((x * 1.35, -0.34, 0.34 + 0.09 * math.sin(n * 2.3)))
        rig.add("cape", blade([top + Vector((-0.07, 0, 0)), top + Vector((0.07, 0, 0)), low + Vector((0.09, 0, 0.1)), low, low + Vector((-0.08, 0, 0.14))], (top + low) * 0.5 + Vector((0, -0.02, 0)), 0.014), CRIMSON if n % 2 else WINE)
    for side in (1, -1):
        s = who.shoulder
        rig.add("chest", loft([ring((side * s.x * 0.72, s.y - 0.01, s.z - 0.05), 0.155, 0.17, 7), ring((side * s.x * 0.62, s.y - 0.01, s.z + 0.10), 0.10, 0.11, 7)]), "8A8172")
    f = who.front(1.40)
    rig.add("chest", loft([ring(f + Vector((0, -0.02, 0)), 0.055, 0.055, 6, turned(x=-90)), ring(f + Vector((0, 0.03, 0)), 0.045, 0.045, 6, turned(x=-90))]), GOLD, glow=0.2)


def _throne(rig, joint, at, on, lying=False):
    """A stone chair. `at` is the middle of its seat. On his back it faces away
    from him, on the beam its feet point down the beam."""
    if on:
        rig.joint(joint, at + Vector((0, 0.24, 0.05)), on)

    def put(x, y, z, sx, sy, sz, color, top=1.0, turn=None, glow=0.0):
        if lying:
            place, size = Vector((x, z, -y)), (sx, sz, sy)
        else:
            place, size = Vector((x, y, z)), (sx, sy, sz)
        rig.add(joint, box(at + place, size, turn, top), color, glow=glow)

    put(0, 0.12, 0.30, 0.62, 0.12, 1.20, STONE)          # the back
    put(0, -0.12, -0.12, 0.66, 0.46, 0.16, SHADE)        # the seat
    put(0, -0.10, -0.33, 0.56, 0.38, 0.28, STONE)        # the block under it
    for side in (1, -1):
        put(side * 0.31, -0.10, 0.10, 0.11, 0.42, 0.10, STONE)
        put(side * 0.31, -0.28, -0.02, 0.10, 0.10, 0.18, SHADE)
        put(side * 0.30, 0.12, 0.98, 0.14, 0.14, 0.20, SHADE, 0.7)
        put(side * 0.30, 0.12, 1.12, 0.08, 0.08, 0.12, GOLD, 0.2, glow=0.1)
        put(side * 0.2, 0.05, 0.42, 0.05, 0.02, 0.66, SHADE)
    put(0, 0.12, 0.98, 0.34, 0.13, 0.24, STONE, 0.6)
    put(0, 0.05, 0.98, 0.13, 0.05, 0.13, GOLD, glow=0.25)
    put(0, 0.045, 0.36, 0.30, 0.02, 0.62, CRIMSON)


BOSSES = [build]
