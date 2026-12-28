"""Floor 2, the Forgotten Kingdom: soldiers who broke their oath, and the
statues that did not. See build_enemies.py."""
from mathutils import Vector

import gear
from biped_kit import Biped
from body_kit import blade, box, limb, loft, ring, spike, turned

STEEL, STEEL_EDGE, RUST, WOOD, LEATHER = "5B5F63", "98A2A8", "5E4436", "3A291D", "3B2A20"
CLOTH, CLOTH_DARK, GOLD, FLESH = "5B2F33", "3A2328", "B58A3E", "6F6253"
STONE, STONE_DARK, MOSS = "8D8776", "5F5B50", "59663A"


def oathless_footman():
    """A soldier of the lost king. He forgot why he fights, but not how."""
    who = Biped("oathless_footman", skin=FLESH, chest_w=0.22, hunch=0.10)
    who.torso("4A4440", lower=CLOTH_DARK, belt=LEATHER)
    who.arms("4A4440", RUST, FLESH)
    who.legs("3C3733", "2A211B", lower=RUST)
    who.begin_head()
    who.face(eyes="C9E3E8", glow=0.7, brow="4B4238")
    gear.kettle_helm(who, STEEL)
    gear.tabard(who, CLOTH, GOLD)
    gear.pauldrons(who, STEEL, 0.9, layers=1, only="right")
    gear.sword(who, STEEL, WOOD, long=0.66, edge=STEEL_EDGE)
    # The stumps of two arrows nobody pulled out.
    for x, z in ((-0.10, 1.32), (0.05, 1.20)):
        who.body.add("chest", limb([((x, -0.08, z), 0.010), ((x * 1.4, -0.36, z + 0.08), 0.010)], 4), WOOD)
        who.body.add("chest", blade([(x * 1.4, -0.28, z + 0.06), (x * 1.4, -0.38, z + 0.14), (x * 1.4, -0.42, z + 0.05)], (x * 1.4, -0.35, z + 0.08), 0.01), "8C8470")
    return who.body


def stone_sentinel():
    """The statue of a knight that got off its pedestal. Half its face is gone."""
    who = Biped("stone_sentinel", skin=STONE, hip=0.82, hip_w=0.21, chest_w=0.30, depth=0.20, shoulder=1.46, hunch=0.04, reach=0.66, splay=0.10,
                arm=0.085, leg=0.11, stance=0.16, head=1.68, head_r=0.13, meat=STONE_DARK)
    who.torso(STONE, lower=STONE_DARK, belt=STONE_DARK)
    who.arms(STONE, STONE, STONE_DARK, bulk=1.15)
    who.legs(STONE, STONE_DARK, bulk=1.15)
    who.begin_head()
    gear.great_helm(who, STONE, eyes="FFD27A", glow=1.0)
    gear.breastplate(who, STONE, STONE_DARK)
    gear.pauldrons(who, STONE, 1.15)
    gear.rags(who, STONE_DARK, long=0.38, seed=3)
    c, body = who.head, who.body
    # A crown, broken on one side.
    for x, z in ((-0.11, 0.13), (-0.04, 0.17), (0.05, 0.10)):
        body.add("head", spike((x, c.y + 0.06, c.z + 0.12), (x * 1.2, c.y + 0.07, c.z + 0.14 + z), 0.035), STONE_DARK)
    # Moss and a chip out of the shoulder.
    for at, size, part in (((-0.16, -0.12, 1.50), (0.24, 0.16, 0.05), "chest"), ((0.14, 0.18, 1.02), (0.14, 0.05, 0.10), "chest"), ((-0.05, 0.02, 1.86), (0.16, 0.18, 0.04), "head")):
        body.add(part, box(at, size, turned(z=20)), MOSS)
    # Light leaks out of a crack in the chest.
    for a, b in (((-0.02, 1.34), (0.06, 1.22)), ((0.06, 1.22), (0.0, 1.12)), ((0.06, 1.22), (0.14, 1.18))):
        body.add("chest", limb([((a[0], 0.275, a[1]), 0.010), ((b[0], 0.275, b[1]), 0.012)], 4), "FFD27A", glow=0.9)
    gear.hammer(who, STONE_DARK, STONE_DARK, shaft=0.66, size=(0.24, 0.24, 0.42), bands=STONE)
    return body


def gallows_cutthroat():
    """They hanged him once. He still wears the rope."""
    who = Biped("gallows_cutthroat", skin=FLESH, hip=0.84, hip_w=0.15, chest_w=0.20, depth=0.13, shoulder=1.38, hunch=0.22, reach=0.70, arm=0.045, leg=0.065, stance=0.14,
                head=1.52, head_r=0.125)
    dark, scarf = "2B2A2F", "7B2F2C"
    who.torso(dark, lower="211F23", belt=LEATHER)
    who.arms(dark, LEATHER, FLESH)
    who.legs("211F23", LEATHER)
    who.begin_head()
    gear.hood(who, dark, eyes="E8D9A0", glow=0.6, point=0.9)
    gear.strap(who, LEATHER)
    gear.cape(who, "232227", long=0.62, wide=0.8)
    n, body = who.neck, who.body
    body.add("chest", loft([ring((0, n.y + 0.01, n.z - 0.02), 0.13, 0.13, 8), ring((0, n.y + 0.02, n.z + 0.03), 0.135, 0.14, 8)]), "A08A5C")
    body.add("chest", limb([((0.05, n.y - 0.10, n.z), 0.022), ((0.10, n.y - 0.22, n.z - 0.10), 0.02), ((0.12, n.y - 0.26, n.z - 0.45), 0.018)], 5), "A08A5C", flop=lambda at: max(0.0, (n.z - at.z) * 1.6))
    body.add("head", blade([(-0.10, who.head.y + 0.16, who.head.z - 0.02), (0.10, who.head.y + 0.16, who.head.z - 0.02), (0.08, who.head.y + 0.15, who.head.z - 0.15), (-0.08, who.head.y + 0.15, who.head.z - 0.15)], (0, who.head.y + 0.19, who.head.z - 0.07), 0.01), scarf)
    gear.sword(who, STEEL, LEATHER, long=0.42, wide=0.035, edge=STEEL_EDGE, guard=False, curve=0.08)
    # The second dagger is held the other way round.
    h = who.hand
    body.add("arm_left", blade([(-h.x, h.y + 0.04, h.z - 0.03), (-h.x, h.y + 0.04, h.z + 0.03), (-h.x, h.y - 0.30, h.z - 0.02), (-h.x, h.y - 0.40, h.z - 0.10), (-h.x, h.y - 0.24, h.z - 0.09)], (-h.x, h.y - 0.17, h.z - 0.03), 0.012), STEEL_EDGE)
    return body


def powder_bearer():
    """A siege engineer under a barrel larger than he is. The fuse burns."""
    who = Biped("powder_bearer", skin=FLESH, hip=0.72, hip_w=0.21, chest_w=0.27, depth=0.20, belly=0.10, shoulder=1.22, hunch=0.30, reach=0.52, splay=0.10,
                arm=0.075, leg=0.10, stance=0.17, head=1.32, head_r=0.13)
    who.torso("4B3A2B", lower="33281F", belt=LEATHER)
    who.arms("4B3A2B", LEATHER, "2A211B")
    who.legs("33281F", "231B16")
    who.head.y += 0.10
    who.begin_head()
    who.face(eyes="FFCE6B", glow=0.6, brow="4B4238")
    body, c = who.body, who.head
    body.add("head", loft([ring((0, c.y - 0.01, c.z + 0.04), 0.15, 0.155), ring((0, c.y - 0.02, c.z + 0.14), 0.12, 0.13), ring((0, c.y - 0.02, c.z + 0.18), 0.05, 0.05)]), LEATHER)
    # The barrel lies across his back.
    tilt = turned(x=16)
    middle = Vector((0, -0.20, 1.36))
    rings = [ring(middle + tilt @ Vector((0, 0, z)), r, r, 10, tilt) for z, r in ((-0.46, 0.27), (-0.22, 0.345), (0.0, 0.365), (0.22, 0.345), (0.46, 0.27))]
    body.add("chest", loft(rings), "7A3A26")
    for z, r in ((-0.30, 0.345), (0.30, 0.345)):
        body.add("chest", loft([ring(middle + tilt @ Vector((0, 0, z - 0.03)), r, r, 10, tilt), ring(middle + tilt @ Vector((0, 0, z + 0.03)), r, r, 10, tilt)]), STEEL)
    mark = middle + tilt @ Vector((0, -0.37, 0.0))
    body.add("chest", blade([mark + Vector((0, 0, 0.15)), mark + Vector((-0.12, 0, -0.07)), mark + Vector((0.12, 0, -0.07))], mark, 0.012), "1B1512")
    top = middle + tilt @ Vector((0.05, 0, 0.46))
    body.add("chest", limb([(top, 0.018), (top + Vector((0.06, 0.02, 0.13)), 0.015), (top + Vector((0.02, 0.04, 0.24)), 0.014)], 5), "C8B68C", flop=0.3)
    body.add("chest", spike(top + Vector((0.02, 0.04, 0.22)), top + Vector((0.03, 0.04, 0.42)), 0.055, 6), "FFB040", flop=0.5, glow=1.0)
    for x in (-0.17, 0.17):
        body.add("chest", box((x, 0.24 + abs(x) * 0.2, 1.10), (0.06, 0.04, 0.40), turned(x=-24)), LEATHER)
    gear.club(who, "8A5A2C", long=0.34, r=0.045)
    tip = who.hand + Vector((0, 0.40, 0))
    body.add("carried", spike(tip, tip + Vector((0, 0.22, 0.02)), 0.06, 6), "FFB040", glow=1.0)
    return body


def pavise_guard():
    """He holds the line that fell a hundred years ago."""
    who = Biped("pavise_guard", skin=FLESH, hip_w=0.19, chest_w=0.26, depth=0.18, hunch=0.12, arm=0.065, leg=0.09)
    who.torso(STEEL, lower=CLOTH_DARK, belt=LEATHER)
    who.arms(STEEL, STEEL, LEATHER)
    who.legs(STEEL, "2A2C2E")
    who.begin_head()
    gear.great_helm(who, STEEL, cross=GOLD)
    gear.pauldrons(who, STEEL, 1.05)
    gear.rags(who, CLOTH, long=0.40, seed=6)
    gear.club(who, WOOD, long=0.58, r=0.06, studs=STEEL_EDGE)
    body = who.body
    y, z = 0.46, 0.80
    body.part("shield", (0, y, z))
    outline = [(-0.38, y - 0.05, 0.08), (0.38, y - 0.05, 0.08), (0.40, y - 0.05, 1.24), (0.26, y, 1.44), (0.0, y + 0.03, 1.52), (-0.26, y, 1.44), (-0.40, y - 0.05, 1.24)]
    body.add("shield", blade(outline, (0, y + 0.05, 0.80), 0.05), lambda band, at: CLOTH if band == 0 or at.y > y else WOOD)
    body.add("shield", box((0, y + 0.10, 0.80), (0.10, 0.05, 1.30)), STEEL)
    body.add("shield", box((0, y + 0.08, 0.98), (0.66, 0.05, 0.09)), STEEL)
    # The lost king's sign: a crown.
    body.add("shield", box((0, y + 0.13, 0.94), (0.30, 0.03, 0.07)), GOLD, glow=0.12)
    for x in (-0.12, 0.0, 0.12):
        body.add("shield", spike((x, y + 0.13, 0.96), (x, y + 0.13, 1.16), 0.045), GOLD, glow=0.12)
    for x, top in ((-0.24, 0.50), (0.27, 0.66)):
        body.add("shield", limb([((x, y + 0.02, top), 0.012), ((x * 1.1, y + 0.34, top + 0.08), 0.010)], 4), "7F7258")
    return body


def crossbowman():
    """He never left his post. He shoots at everything that comes near it."""
    who = Biped("crossbowman", skin=FLESH, hip_w=0.16, chest_w=0.21, hunch=0.08, reach=0.92, splay=-0.04)
    who.torso("4E4A3A", lower="332F27", belt=LEATHER)
    who.arms("4E4A3A", LEATHER, FLESH)
    who.legs("332F27", "2A211B")
    who.begin_head()
    gear.hood(who, "4B3A2B", eyes="C9E3E8", glow=0.6, point=0.2)
    gear.kettle_helm(who, STEEL, rim=1.5, z=0.55)
    gear.pauldrons(who, STEEL, 0.85, layers=1)
    gear.rags(who, "4E4A3A", long=0.42, seed=12)
    body, h = who.body, who.hand
    body.add("pelvis", box((-0.22, -0.02, 0.76), (0.10, 0.15, 0.30), turned(x=14)), LEATHER)
    for n in range(3):
        body.add("pelvis", spike((-0.24 + n * 0.02, 0.0 - n * 0.04, 0.90), (-0.24 + n * 0.02, -0.03 - n * 0.04, 1.05), 0.016, 3), "A33B32")
    gear.begin_carried(who, 0.3)
    x, y, z = h.x - 0.06, h.y, h.z + 0.02
    body.add("carried", box((x, y + 0.20, z), (0.07, 0.78, 0.08)), WOOD)
    bow = [((x - 0.44, y + 0.36, z + 0.02), 0.016), ((x - 0.24, y + 0.50, z + 0.03), 0.026), ((x, y + 0.55, z + 0.03), 0.034), ((x + 0.24, y + 0.50, z + 0.03), 0.026), ((x + 0.44, y + 0.36, z + 0.02), 0.016)]
    body.add("carried", limb(bow, 5), STEEL)
    for side in (-1, 1):
        body.add("carried", limb([((x + 0.43 * side, y + 0.36, z + 0.03), 0.006), ((x, y + 0.06, z + 0.05), 0.006)], 3), "C8B68C")
    body.add("carried", spike((x, y + 0.08, z + 0.055), (x, y + 0.72, z + 0.055), 0.018, 4), STEEL_EDGE)
    return body


BODIES = [oathless_footman, stone_sentinel, gallows_cutthroat, powder_bearer, pavise_guard, crossbowman]
