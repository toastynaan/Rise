"""The four dead with a name. Each is one of a kind, so each may cost more than a base
body (raised.py): Corvane the knight, Urgan the barbarian, Vesk the rogue and Ossian
the mage. They follow the five pictures the designer gave on 2027-01-01.
"""
import math

from mathutils import Vector

import dead_arms as arms
import dead_gear as gear
from dead_body import Dead
from dead_paint import BONE_LIT, BRONZE, BRONZE_LIT, CLOTH, CLOTH_GREEN, CLOTH_LIT, FIRE, IRON, IRON_EDGE, IRON_LIT, LEATHER, LEATHER_LIT
from dead_shapes import UP, horn, sheet, tube

CROSS = ("..##..", "..##..", "######", "######", "..##..", "..##..", "..##..")


def raised_knight():
    """Corvane. A bare skull over a heavy mantle with a burning cross, and the sword of a
    headsman."""
    who = Dead("raised_knight", chest_w=0.200, depth=0.120, shoulder=0.262, hunch=0.07, thick=1.30, skull=1.04, hip=0.925, hip_w=0.135, stance=0.125, head=1.672, head_ahead=0.030, splay=0.055)
    who.spine(), who.ribs(), who.collar(False), who.hips()
    who.arms(), who.fists(size=1.12), who.legs(), who.feet((1,), 1.05)
    who.skull(tears=True, cracks=[((-1.0, -9.2, 20.0), (-2.2, -8.4, 21.6), (-1.6, -5.4, 23.6), (-3.0, -2.0, 24.4)), ((-2.2, -8.4, 21.6), (-4.6, -6.4, 21.4), (-6.0, -3.4, 21.8))])
    gear.cloak(who, CLOTH, 1.02, 14, wide=1.02, cols=11, hem=0.26, holes=((2, 5), (7, 5), (8, 4), (4, 6)))
    drape = gear.mantle(who, CLOTH_GREEN, 21, fall=0.26, cols=26, rows=7, out=0.055, hem=0.10, lit=CLOTH_LIT, tilt=0.11, dip=0.03, deep=0.085)
    # The cross is on the left of the chest. Angles in shares of the way round.
    gear.sign(who, drape, 0.828, 0.66, 0.155, 0.50, CROSS, FIRE, glow=0.55)
    gear.sign(who, drape, 0.700, 0.74, 0.060, 0.20, CROSS, FIRE, glow=0.55)
    for n in range(7):
        at = drape(0.655 + n * 0.045, 0.93)
        who.add("chest", tube([(at, 0.013), (at + Vector((at.x, at.y, 0)).normalized() * 0.018, 0.010)], 6), IRON_EDGE)
    gear.scarf(who, CLOTH_LIT, CLOTH, 1.12, 11)
    gear.sash(who, LEATHER_LIT, side=1, wide=0.042)
    # Iron and leather on the arms. The right one is left bare above the elbow.
    gear.sleeve(who, CLOTH, (1,), low=0.62, wide=1.05)
    gear.sleeve(who, CLOTH, (-1,), low=0.80, wide=1.12)
    gear.bracer(who, IRON, IRON_LIT, size=1.16, straps=2)
    # Strips of cloth in two colours, as on the picture.
    gear.skirt(who, CLOTH, 0.40, 31, wide=1.42, start=112, end=428, cols=20, rows=5, hem=0.15, deep=0.05, loose=0.5)
    for n, color in enumerate((CLOTH_GREEN, BRONZE, CLOTH_GREEN, BRONZE, CLOTH_GREEN)):
        gear.strip(who, (n - 2) * 0.046, 0.150, 0.050, 0.45 - 0.025 * abs(n - 2), color, 40 + n, hem=0.07, cols=2, rows=6, loose=0.5, lean=0.06)
    gear.belt(who, LEATHER, BRONZE, 1.45, wide=1.30, deep=0.145, high=0.066)
    gear.belt(who, LEATHER_LIT, IRON_EDGE, 0.01, up=-0.012, wide=1.34, deep=0.150, high=0.030)
    gear.pouch(who, 0.170, 0.055, 64, (0.085, 0.050, 0.120))
    gear.pouch(who, 0.178, -0.040, 100, (0.080, 0.046, 0.105))
    # A dagger on the left hip.
    a, b = Vector((-0.175, 0.090, who.hip + 0.075)), Vector((-0.245, -0.110, who.hip - 0.230))
    who.add("pelvis", tube([(a, 0.026, 0.014), (a.lerp(b, 0.85), 0.020, 0.011), (b, 0.006, 0.006)], 6), LEATHER)
    who.add("pelvis", tube([(a, 0.013), (a + (a - b).normalized() * 0.105, 0.012), (a + (a - b).normalized() * 0.115, 0.020), (a + (a - b).normalized() * 0.135, 0.010)], 6), IRON_EDGE)
    gear.trousers(who, CLOTH_LIT, low=0.44, wide=0.94, seed=8, gather=False, hem=0.04)
    gear.knee_plate(who, IRON_LIT, size=1.16)
    k, f = who.knee, who.ankle
    gear.wraps(who, "leg", k.lerp(f, 0.28), f + Vector((0, 0, 0.005)), 0.054, 5, LEATHER, LEATHER_LIT, (1,), 3, (1.1, 0.95))
    gear.wraps(who, "leg", k.lerp(f, 0.24), k.lerp(f, 0.60), 0.054, 3, LEATHER_LIT, LEATHER, (-1,), 5)
    gear.boots(who, LEATHER, LEATHER_LIT, (-1,), high=0.24, size=1.06)
    arms.great_sword(who)
    return who


def raised_barbarian():
    """Urgan. A giant that has grown out of its own armour: thorns on the back, one hand
    of long claws, and half of a sword that was once bigger than a man."""
    who = Dead("raised_barbarian", chest_w=0.245, depth=0.150, shoulder=0.345, hunch=0.20, thick=1.75, skull=0.98, hip=0.88, hip_w=0.150, stance=0.150, top=1.43, head=1.545, head_ahead=0.085, elbow=1.03, reach=0.625, splay=0.085, knee=0.47)
    who.spine(r=0.036), who.ribs(6, 0.0185, 0.060), who.collar(False), who.hips()
    who.arms(r=0.0225), who.legs(), who.feet(size=1.35)
    who.fists((1,), size=1.35)
    who.claws(-1, long=0.30, r=0.0155, spread=1.15, curl=0.30, size=1.5)
    who.embers((), (-1, 1), 1.3)
    who.skull(tears=True, jaw=9.0, cracks=[((2.0, -9.0, 19.6), (3.4, -8.0, 21.2), (2.2, -5.0, 23.8))])
    top, back = who.top, who.lean(who.top) - who.depth
    # A mane of black fur round the neck, and the thorns that rise out of it.
    for ring_number, (count, r, z, long) in enumerate(((17, 0.160, 0.050, 0.25), (15, 0.125, 0.085, 0.20))):

        for n in range(count):
            a = math.tau * (n + 0.5 * ring_number) / count
            if 0.9 < a < 2.25:
                continue
            out = Vector((math.cos(a) * 1.25, math.sin(a) * 0.85, 0))
            root = Vector((0, who.lean(top) - 0.02, top + z - 0.05)) + out * r * 0.65
            who.add("chest", horn(root, root + out * long * 0.85 + UP * (0.035 - 0.085 * (n % 3) * 0.5), 0.058, UP * 0.055, 5, 3), CLOTH if (n + ring_number) % 2 else CLOTH_LIT, flop=0.10)
    for x, z, long, out in ((0.0, 0.02, 0.36, 0.0), (0.105, 0.01, 0.33, 0.10), (-0.105, 0.01, 0.35, -0.11), (0.205, -0.01, 0.25, 0.17), (-0.205, -0.01, 0.28, -0.18)):
        root = Vector((x, back + 0.045, top + z))
        who.add("chest", horn(root, root + Vector((out * 0.75, -0.10, long)), 0.031, (out * 0.18, -0.045, 0), 6, 4), lambda band, at: IRON_EDGE if band >= 2 else IRON_LIT)
    gear.pauldron(who, size=1.92, layers=4, out=0.004, first=-58.0, point=18.0)
    s = who.shoulder
    for side in (-1, 1):
        for x, y, z, tx, ty, tz, r in ((0.06, 0.05, 0.145, 0.17, 0.09, 0.31, 0.030), (0.10, -0.05, 0.120, 0.27, -0.10, 0.235, 0.032), (0.145, 0.03, 0.040, 0.33, 0.07, 0.085, 0.028), (0.150, -0.03, -0.045, 0.31, -0.07, -0.050, 0.024)):
            who.add_to("arm", horn(s + Vector((x, y, z)), s + Vector((tx, ty, tz)), r, (0, 0, -0.018), 6, 3), lambda band, at: IRON_EDGE if band >= 1 else IRON_LIT, (side,))
    gear.sleeve(who, CLOTH, low=0.84, wide=1.42, hem=0.05)
    gear.bracer(who, IRON, IRON_LIT, size=1.72, straps=0)
    e, h = who.elbow, who.hand
    for t, long in ((0.34, 0.16), (0.52, 0.13), (0.70, 0.10)):
        at = e.lerp(h, t) + Vector((0.050, -0.012, 0))
        who.add_to("arm", horn(at, at + Vector((long, -0.03, 0.045)), 0.025, (0, 0, -0.012), 5, 3), IRON_EDGE)
    # A jaw of iron for a buckle, plates and rags below it.
    gear.skirt(who, CLOTH, 0.33, 17, wide=1.35, cols=22, rows=5, hem=0.24, deep=0.07)
    gear.strip(who, 0.0, 0.165, 0.20, 0.50, CLOTH_LIT, 23, hem=0.20, cols=5, rows=6, narrow=0.75)
    gear.belt(who, LEATHER, IRON, 0.01, wide=1.36, deep=0.168, high=0.090)
    for x, wide in ((0.0, 0.10), (0.092, 0.075), (-0.092, 0.075)):
        who.add("pelvis", gear.lame((x, 0.110, who.hip + 0.050), wide, -75, 75, 0.014, 5, 4, span=(8, 62), deep=0.95), gear.steel(IRON_LIT))
    for n in range(7):
        x = (n - 3) * 0.038
        who.add("pelvis", horn((x, 0.195 - abs(n - 3) * 0.007, who.hip + 0.005), (x * 1.06, 0.215 - abs(n - 3) * 0.008, who.hip - 0.075 + abs(n - 3) * 0.008), 0.017, steps=2, sides=4), BONE_LIT)
    for side, turn in ((1, 58), (-1, -58)):
        for n in range(2):
            a = math.radians(turn * (1 + 0.28 * n))
            at = Vector((math.sin(a) * 0.20, math.cos(a) * 0.17, who.hip + 0.05))
            way, aside = Vector((math.sin(a), math.cos(a), 0)), Vector((math.cos(a), -math.sin(a), 0))
            place = lambda u, v, at=at, way=way, aside=aside: at + aside * ((u - 0.5) * 0.16 * (1 + 0.25 * v)) + way * (0.03 + 0.075 * v - 0.03 * (abs(u - 0.5) * 2) ** 2) - UP * (v * 0.22 + 0.045 * v * (1 - abs(u - 0.5) * 2))
            who.add("pelvis", sheet(place, 4, 3, 0.012), gear.steel(IRON if n else IRON_LIT), flop=0.06)
    gear.trousers(who, CLOTH, low=0.42, wide=1.32, seed=8, gather=False, hem=0.05)
    gear.knee_plate(who, IRON_LIT, size=1.72, spike=1.9)
    gear.greave(who, IRON, IRON_LIT, size=1.42)
    f = who.ankle
    who.add_to("leg", gear.lame(f + Vector((0, 0.020, -0.045)), 0.082, -80, 80, 0.011, 5, 4, span=(8, 88), deep=1.25), gear.steel(IRON_LIT))
    arms.broken_blade(who, tilt=-38.0)
    return who


def raised_blade():
    """Vesk. Low and quick, a long skull in a wound scarf, and two curved swords."""
    who = Dead("raised_blade", chest_w=0.165, depth=0.108, shoulder=0.215, hunch=0.17, head=1.598, top=1.392, elbow=1.065, reach=0.735, skull=1.04, stance=0.135, thick=1.14, head_ahead=0.035)
    who.spine(), who.ribs(5), who.collar(False), who.hips()
    who.arms(), who.fists(), who.legs(upper=False), who.feet()
    who.skull(tears=True, long=0.42, cracks=[((0.2, -9.3, 20.0), (-0.3, -8.0, 22.4), (0.3, -4.6, 24.2), (-0.2, -1.0, 24.9))])
    # No hood: his long skull is what he is known by. The scarf has two long ends.
    gear.scarf(who, CLOTH_LIT, CLOTH, 1.22, 9, tail=0.78)
    gear.strip(who, 0.085, who.lean(who.top) - 0.13, 0.085, 0.60, CLOTH_GREEN, 51, "chest", who.top + 0.015, 168, hem=0.12, loose=0.95, cols=3, rows=6, lean=0.10)
    gear.mantle(who, CLOTH_GREEN, 8, fall=0.12, cols=22, rows=6, hem=0.20, lit=CLOTH_LIT, out=0.022, dip=0.05, deep=0.13)
    gear.sleeve(who, CLOTH_GREEN, low=0.92, wide=1.16, hem=0.10, flare=1.35)
    e, h = who.elbow, who.hand
    gear.wraps(who, "arm", e.lerp(h, 0.52), e.lerp(h, 0.76), 0.033, 4, LEATHER, LEATHER_LIT)
    gear.skirt(who, CLOTH, 0.34, 5, wide=1.55, start=118, end=422, cols=18, rows=5, hem=0.20, deep=0.08)
    gear.strip(who, -0.02, 0.135, 0.13, 0.38, CLOTH_GREEN, 61, hem=0.15, cols=4, loose=0.8, narrow=0.8)
    gear.trousers(who, CLOTH_LIT, low=0.285, wide=1.04)
    gear.wraps(who, "leg", who.knee.lerp(who.ankle, 0.48), who.ankle + Vector((0, 0, 0.01)), 0.043, 5, LEATHER, LEATHER_LIT)
    gear.belt(who, CLOTH_LIT, BRONZE, 0.01, up=0.070, wide=1.20, deep=0.125, high=0.060)
    gear.belt(who, LEATHER, BRONZE, 0.95, up=0.030, wide=1.28, deep=0.138, high=0.040)
    gear.sash(who, LEATHER_LIT, side=-1)
    # An empty sheath across the back of the hips.
    a, b = Vector((0.215, -0.115, who.hip + 0.085)), Vector((-0.300, -0.175, who.hip - 0.045))
    who.add("pelvis", tube([(a, 0.021, 0.030), (a.lerp(b, 0.08), 0.019, 0.027), (a.lerp(b, 0.9), 0.014, 0.021), (b, 0.006, 0.008)], 7), LEATHER)
    for t in (0.02, 0.32, 0.62):
        who.add("pelvis", tube([(a.lerp(b, t), 0.023, 0.032), (a.lerp(b, t + 0.06), 0.022, 0.031)], 7), BRONZE)
    for side in (-1, 1):
        arms.scimitar(who, side)
    return who


def raised_mage():
    """Ossian. A preacher in a torn robe, an open book on one hand and a candle in the
    other. He has no feet: the robe floats."""
    who = Dead("raised_mage", chest_w=0.180, depth=0.112, shoulder=0.232, hunch=0.05, skull=1.06, hip=0.935, hip_w=0.128, head=1.690, top=1.440, thick=1.1, head_ahead=0.030)
    who.spine(), who.ribs(6), who.collar(False), who.hips()
    who.arms(upper=False), who.fists((1,)), who.claws(-1, long=0.085, curl=0.05, spread=0.8)
    who.legs(upper=False)
    who.skull(jaw=17.0, tears=True)
    # The robe: wide to the floor, open over the ribs.
    gear.skirt(who, CLOTH, 0.86, 71, wide=2.15, cols=26, rows=8, hem=0.11, deep=0.050, lit=CLOTH_LIT, high=0.055, tight=1.20, loose=0.6)
    gear.skirt(who, CLOTH_LIT, 0.66, 75, wide=1.95, start=118, end=422, cols=22, rows=7, hem=0.15, deep=0.06, high=0.060, tight=1.25, loose=0.65)
    gear.strip(who, 0.0, 0.155, 0.17, 0.66, CLOTH_GREEN, 81, hem=0.10, cols=4, rows=8, loose=0.55, lean=0.145, narrow=1.25)
    for x in (-0.078, 0.078):
        gear.strip(who, x, 0.163, 0.015, 0.62, BRONZE, 2, hem=0.0, cols=1, rows=8, loose=0.55, lean=0.145, glow=0.0)
    # The upper robe, left open in front.
    gear.mantle(who, CLOTH, 73, fall=0.40, start=122, end=418, cols=20, rows=8, hem=0.02, lit=CLOTH_LIT, out=0.000, deep=0.045, glow=0.0)
    gear.mantle(who, CLOTH_LIT, 77, fall=0.20, start=112, end=428, cols=24, rows=6, hem=0.17, lit=BRONZE, out=0.045, holes=((3, 5), (19, 5), (20, 4)), deep=0.09)
    gear.scarf(who, CLOTH_GREEN, CLOTH, 1.16, 15)
    for side in (-1, 1):
        for n in range(5):
            a = math.tau * n / 5 + math.pi / 2
            at = Vector((side * 0.118, who.lean(1.38) + 0.128, 1.375))
            who.add("chest", horn(at, at + Vector((math.cos(a) * 0.040, 0.004, math.sin(a) * 0.040)), 0.015, steps=1, sides=4), BRONZE_LIT)
    # Wide sleeves that hang in rags from the lower arm.
    gear.sleeve(who, CLOTH, low=1.04, wide=1.18, hem=0.03, flare=1.25)
    e, h = who.elbow, who.hand
    fold, reach = gear.folds(5, 4, 0.10), gear.torn(19, 0.16)
    def cuff(u, v):
        a = u * math.tau
        r = 0.052 + 0.062 * v
        behind = max(-math.sin(a), 0.0)
        at = (e + Vector((0, 0, -0.005))).lerp(h + Vector((0, 0, 0.120)), v)
        return at + Vector((math.cos(a) * r * (1 + fold(a) * v), math.sin(a) * r - behind * 0.13 * v, 0.0)) - UP * (0.0 if v < 0.99 else reach(round(u * 12) % 12) * (0.15 + 0.85 * behind))
    for side, name in ((-1, "arm_left"), (1, "arm_right")):
        gear.burning(who, name, sheet(cuff, 12, 4, 0.009, closed=True), CLOTH, lambda at: at.z < h.z + 0.150, mirror=side < 0, lining=CLOTH_GREEN)
    gear.wraps(who, "arm", e.lerp(h, 0.60), e.lerp(h, 0.76), 0.034, 2, BRONZE, CLOTH_LIT)
    gear.belt(who, LEATHER, BRONZE_LIT, 1.30, wide=1.34, deep=0.150, high=0.066, round_one=True)
    gear.belt(who, LEATHER_LIT, BRONZE, 0.01, up=-0.010, wide=1.42, deep=0.158, high=0.026)
    gear.pouch(who, 0.182, 0.050, 68, (0.095, 0.055, 0.135))
    arms.book(who, -1)
    arms.candle(who, 1)
    return who


BODIES = [raised_knight, raised_barbarian, raised_blade, raised_mage]
