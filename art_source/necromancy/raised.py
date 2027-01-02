"""The player's own dead: a warrior, an archer and a rogue. Black iron and black
bone, with green fire where the flesh was. The pictures beside this file are what
they come from. See build.py.

The dead of the crypt (art_source/enemies/floor_4.py) are brown and rusted. These
are black, so nobody takes one for an enemy.
"""
import math
import random

from mathutils import Vector

import gear
from biped_kit import Biped
from body_kit import END, START, blade, box, limb, loft, ring, spike, turned

BONE, BONE_DARK, SOCKET = "2A3331", "161C1C", "050708"
IRON, IRON_LIT, IRON_EDGE = "15191C", "262E31", "52645E"
CLOTH, CLOTH_LIT = "0E1214", "1B2426"
FIRE, FIRE_HOT, FIRE_DEEP = "12DB8C", "86FFC8", "0A6B47"
BRONZE = "66543A"


def _measures(**more):
    base = dict(skin=BONE, hip=0.88, hip_w=0.15, chest_w=0.20, depth=0.13, shoulder=1.46, hunch=0.08, reach=0.74, arm=0.036, leg=0.048, stance=0.125, head=1.66, head_r=0.125, meat=FIRE_DEEP)
    base.update(more)
    return base


def _ribs(who, rows=5, plate=True):
    """A cage of black ribs with a fire inside it. The gaps show the fire."""
    body, hip, top = who.body, who.hip, who.top
    body.part("pelvis", (0, 0, hip))
    body.seam("seam_waist", (0, 0, hip + 0.10))
    body.add("pelvis", loft([ring((0, 0, hip - 0.10), 0.06, 0.06), ring((0, 0, hip - 0.01), who.hip_w, 0.095), ring((0, -0.01, hip + 0.07), who.hip_w * 1.08, 0.10), ring((0, -0.01, hip + 0.10), 0.06, 0.06)]), BONE_DARK)
    body.part("chest", (0, who.lean(hip + 0.35), hip + 0.35))
    body.seam("seam_neck", who.neck)
    w, d = who.chest_w, who.depth
    low = hip + 0.12
    body.add("chest", loft([ring((0, who.lean(low), low), w * 0.30, d * 0.42), ring((0, who.lean(low + 0.16), low + 0.16), w * 0.62, d * 0.68), ring((0, who.lean(top - 0.14), top - 0.14), w * 0.78, d * 0.78), ring((0, who.lean(top), top), w * 0.4, d * 0.4)]), lambda band, at: FIRE_HOT if at.z > top - 0.2 and at.z < top - 0.02 else FIRE, glow=0.75)
    # The spine, and tongues of fire where the belly was.
    body.add("chest", limb([((0, -0.05, hip + 0.04), 0.034), ((0, who.lean(hip + 0.25) - 0.075, hip + 0.25), 0.038), ((0, who.lean(top) - 0.07, top), 0.042)], 5), BONE_DARK)
    for n, (x, tall) in enumerate(((-0.07, 0.17), (0.0, 0.24), (0.075, 0.15))):
        body.add("chest", spike((x, 0.03, hip + 0.05), (x * 1.3, 0.055, hip + 0.05 + tall), 0.045, 4), FIRE if n % 2 else FIRE_HOT, glow=0.8)
    for n in range(rows):
        z = top - 0.045 - n * 0.074
        wide, y = w * (1.0 - n * n * 0.022), who.lean(z)
        body.add("chest", loft([ring((0, y, z - 0.021), wide * 0.97, d * 1.0, 9, turned(x=-12)), ring((0, y, z + 0.015), wide, d * 1.04, 9, turned(x=-12))]), BONE if n % 2 == 0 else BONE_DARK)
    if plate:
        body.add("chest", box((0, who.lean(top - 0.16) + d * 1.03, top - 0.17), (0.055, 0.03, 0.30), turned(x=-12)), BONE)


def _joint_fire(body, part, at, r, mirror):
    """Tongues of fire that lick up out of a joint, the long ones behind."""
    for n in range(5):
        a = math.tau * (n + 0.25) / 5
        out = Vector((math.cos(a), math.sin(a), 0)) * r
        long = 0.075 + 0.055 * ((n * 2) % 3) * 0.5
        body.add(part, spike(at + out * 0.78 - Vector((0, 0, 0.045)), at + out * 1.35 + Vector((0, 0, long)), r * 0.52, 4), FIRE if n % 2 else FIRE_HOT, mirror=mirror, glow=0.7)


def _limbs(who, sleeve, gauntlet, boot, lit, fingers=FIRE, glow=0.55):
    """Armor on arms and legs, with fire in the elbows and knees."""
    who.arms(sleeve, gauntlet, gauntlet)
    who.legs(sleeve, boot, lower=boot)
    body, e, h, k, r = who.body, who.elbow, who.hand, who.knee, who.arm_r
    for side, name in ((-1, "left"), (1, "right")):
        arm, leg = "arm_" + name, "leg_" + name
        _joint_fire(body, arm, e, r, side < 0)
        # A gauntlet that flares toward the elbow, with a fin.
        body.add(arm, loft([ring((h.x, h.y - 0.02, h.z + 0.07), r * 1.35, r * 1.35, 6), ring((h.x - 0.005, h.y - 0.05, h.z + 0.20), r * 1.75, r * 1.9, 6), ring((h.x - 0.01, h.y - 0.07, h.z + 0.26), r * 2.0, r * 2.2, 6)]), lambda band, at: lit if band == 1 else gauntlet, mirror=side < 0)
        body.add(arm, spike((h.x + r * 1.3, h.y - 0.08, h.z + 0.21), (h.x + r * 2.6, h.y - 0.16, h.z + 0.36), 0.026), lit, mirror=side < 0)
        # Bare burning fingers.
        for y in (-0.03, 0.005, 0.04):
            body.add(arm, spike((h.x, h.y + y, h.z - 0.01), (h.x - 0.012, h.y + y + 0.02, h.z - 0.10), 0.016), fingers, mirror=side < 0, glow=glow)
        _joint_fire(body, leg, k, who.leg_r * 0.86, side < 0)
        # Greave with a ridge.
        body.add(leg, loft([ring((k.x, 0.0, 0.10), who.leg_r * 1.05, who.leg_r * 1.15, 6), ring((k.x, 0.02, k.z - 0.10), who.leg_r * 1.3, who.leg_r * 1.4, 6), ring((k.x, 0.03, k.z - 0.03), who.leg_r * 0.7, who.leg_r * 0.9, 6)]), lambda band, at: lit if band == 1 else boot, mirror=side < 0)
        body.add(leg, spike((k.x, k.y + who.leg_r * 1.0, k.z - 0.08), (k.x, k.y + who.leg_r * 1.7, k.z + 0.07), 0.028), lit, mirror=side < 0)


def _burning_cloth(who, part, top, low_mid, hem, thick, color, loose):
    """Torn cloth that fire eats from below. `top` and `hem` are rows of points, and
    every point of the hem has a tongue of fire on it, on both sides."""
    hem = [Vector(point) for point in hem]
    body = who.body
    body.add(part, blade([Vector(point) for point in top] + hem, low_mid, thick), color, flop=loose)
    mid = Vector(low_mid)
    for n, foot in enumerate(hem):
        beside = hem[min(n + 1, len(hem) - 1)] - hem[max(n - 1, 0)]
        side = beside.normalized() * 0.030
        up = (mid - foot).normalized()
        long = 0.13 + 0.07 * ((n * 2) % 3)
        out = side.cross(up).normalized() * (thick * 0.75)
        for way in (1, -1):
            root, tip = foot + out * way, foot + up * long + side * (1.2 if n % 2 else -1.2) + out * way * 1.3
            body.add(part, blade([root - side, root + side, foot + up * long * 0.5 + side * 0.5 + out * way, tip, foot + up * long * 0.4 - side * 0.7 + out * way], foot + up * long * 0.35 + out * way * 1.3, 0.004), FIRE if n % 2 else FIRE_HOT, flop=loose, glow=0.6)


def _burning_rags(who, color, long, wide, seed):
    """Like gear.rags(), but the hem burns."""
    rng = random.Random(seed)
    top, w = who.hip + 0.06, who.hip_w * wide
    for face in (1, -1):
        y = (who.depth * 0.95 + 0.015) * face
        hem = [(w * share, y + 0.035 * face, top - long * rng.uniform(0.72, 1.05)) for share in (1.1, 0.55, 0.0, -0.55, -1.1)]
        _burning_cloth(who, "pelvis", [(-w, y, top), (w, y, top)], (0, y + 0.02 * face, top - long * 0.45), hem, 0.014, color, lambda at: min(max((top - at.z) / long, 0.0), 0.95))


def _burning_cape(who, color, long, wide, seed):
    """Like gear.cape(), but the hem burns."""
    rng = random.Random(seed)
    top, w = who.top + 0.02, who.chest_w * wide
    y, low = who.lean(top) - who.depth * 1.05, top - long
    hem = [(w * 1.25 * share, y - 0.16, low + rng.uniform(0, long * 0.16)) for share in (1.0, 0.6, 0.2, -0.2, -0.6, -1.0)]
    _burning_cloth(who, "chest", [(-w * 0.9, y + 0.03, top), (w * 0.9, y + 0.03, top)], (0, y - 0.09, top - long * 0.5), hem, 0.02, color, lambda at: min(max((top - at.z) / long, 0.0), 1.0) * 0.95)


def _tassets(who, steel, lit, long=0.26):
    """Plates that hang from the belt."""
    top = who.hip + 0.05
    for n, (x, turn) in enumerate(((0.62, 24), (1.02, 58))):
        out = who.hip_w * x
        y = who.depth * (0.95 - 0.55 * n)
        a = math.radians(turn)
        way = Vector((math.sin(a), math.cos(a), 0))
        side = Vector((way.y, -way.x, 0)) * 0.065
        foot = Vector((out, y, top)) + way * 0.06 - Vector((0, 0, long * (1.0 - 0.1 * n)))
        head = Vector((out, y, top))
        who.body.add_pair("pelvis", blade([head - side, head + side, foot + side * 1.05 + Vector((0, 0, 0.06)), foot, foot - side * 1.05 + Vector((0, 0, 0.06))], (head + foot) * 0.5 + way * 0.01, 0.016), lambda band, at: lit if at.z < top - long * 0.55 else steel, flop=lambda at: min(max((top - at.z) / long, 0.0), 0.6) * 0.5)


def _skull_face(who, bone=BONE_DARK):
    """A black skull: burning sockets, and teeth with the fire behind them."""
    c, r = who.head, who.head_r
    add, pair = who.body.add, who.body.add_pair
    add("head", loft([ring((0, c.y + r * 0.1, c.z - r * 0.45), r * 0.68, r * 0.82), ring((0, c.y, c.z + r * 0.05), r * 1.0, r * 1.07), ring((0, c.y - r * 0.08, c.z + r * 0.62), r * 0.94, r * 1.04), ring((0, c.y - r * 0.12, c.z + r * 1.05), r * 0.4, r * 0.48)]), bone)
    pair("head", box((r * 0.42, c.y + r * 0.96, c.z + r * 0.08), (r * 0.54, r * 0.26, r * 0.40), turned(y=-22, z=-14)), SOCKET)
    pair("head", box((r * 0.42, c.y + r * 1.08, c.z + r * 0.08), (r * 0.44, r * 0.14, r * 0.24), turned(y=-22, z=-14)), FIRE_HOT, glow=1.0)
    add("head", spike((0, c.y + r * 1.05, c.z - r * 0.34), (0, c.y + r * 1.02, c.z - r * 0.06), r * 0.13, 3), FIRE, glow=0.9)
    # Cheekbones, then the fire of the mouth, teeth, and the jaw.
    pair("head", box((r * 0.62, c.y + r * 0.74, c.z - r * 0.26), (r * 0.42, r * 0.46, r * 0.20), turned(y=16, z=-24)), BONE)
    add("head", box((0, c.y + r * 0.70, c.z - r * 0.66), (r * 0.86, r * 0.52, r * 0.34)), FIRE, glow=0.95)
    for n in range(5):
        x = (n - 2) * r * 0.19
        add("head", spike((x, c.y + r * 1.0, c.z - r * 0.44), (x, c.y + r * 1.0, c.z - r * 0.70), r * 0.085, 3), BONE_DARK)
        add("head", spike((x + r * 0.05, c.y + r * 0.98, c.z - r * 0.90), (x + r * 0.05, c.y + r * 1.0, c.z - r * 0.66), r * 0.085, 3), BONE_DARK)
    add("head", loft([ring((0, c.y + r * 0.52, c.z - r * 1.20), r * 0.24, r * 0.34, 6), ring((0, c.y + r * 0.52, c.z - r * 0.98), r * 0.50, r * 0.56, 6), ring((0, c.y + r * 0.46, c.z - r * 0.82), r * 0.60, r * 0.58, 6)]), bone)


def raised_warrior():
    """Holds the line. Horned helmet, one huge shoulder, a sword of green fire."""
    who = Biped("raised_warrior", **_measures(chest_w=0.225, depth=0.145, hunch=0.10, arm=0.044, leg=0.056, stance=0.145, head=1.68))
    _ribs(who)
    _limbs(who, IRON, IRON, IRON, IRON_LIT)
    who.begin_head(BONE_DARK)
    _skull_face(who)
    body, c, r = who.body, who.head, who.head_r
    # The helmet comes down to a point between the eyes.
    body.add("head", loft([ring((0, c.y - 0.01, c.z + r * 0.42), r * 1.16, r * 1.22), ring((0, c.y - 0.02, c.z + r * 1.0), r * 0.98, r * 1.06), ring((0, c.y - 0.02, c.z + r * 1.62), r * 0.10, r * 0.16)]), lambda band, at: IRON_LIT if at.y > c.y + r * 0.3 else IRON)
    body.add("head", blade([(0, c.y + r * 1.24, c.z - r * 0.30), (r * 0.34, c.y + r * 1.16, c.z + r * 0.40), (0, c.y + r * 0.95, c.z + r * 1.35), (-r * 0.34, c.y + r * 1.16, c.z + r * 0.40)], (0, c.y + r * 1.28, c.z + r * 0.42), 0.014), IRON_EDGE)
    for z, long in ((0.25, 1.15), (-0.15, 0.95)):
        body.add_pair("head", blade([(r * 0.95, c.y + r * 0.45, c.z + r * z), (r * 1.15, c.y - r * 0.35, c.z + r * (z + 0.1)), (r * 1.0, c.y + r * 0.35, c.z - r * long)], (r * 1.12, c.y + r * 0.1, c.z - r * 0.2), 0.016), IRON_LIT)
    path = [((r * 0.8, c.y - r * 0.05, c.z + r * 0.55), r * 0.36), ((r * 1.75, c.y - r * 0.1, c.z + r * 0.50), r * 0.36), ((r * 2.35, c.y - r * 0.05, c.z + r * 1.25), r * 0.29), ((r * 2.35, c.y + r * 0.1, c.z + r * 2.3), r * 0.19), ((r * 1.85, c.y + r * 0.3, c.z + r * 3.2), r * 0.03)]
    body.add_pair("head", limb(path, 6), lambda band, at: (BONE_DARK, IRON_LIT, BONE, IRON_EDGE)[band] if band >= 0 else BONE_DARK)
    # Three layers of plate on the left, two on the right, all with thorns.
    gear.pauldrons(who, IRON, 1.45, layers=3, only="left")
    gear.pauldrons(who, IRON_LIT, 1.05, layers=2, only="right")
    s, a = who.shoulder, who.arm_r * 2.1
    for n, (out, up, back) in enumerate(((3.1, 2.7, -0.2), (3.5, 1.2, -0.5), (2.9, -0.3, -0.3), (2.0, 3.0, 0.5))):
        body.add("arm_left", spike((s.x + a * 0.7, s.y + a * back * 0.5, s.z + a * (0.6 - n * 0.35)), (s.x + a * out * 0.8, s.y + a * back, s.z + a * up * 0.75), a * 0.28), lambda band, at: IRON_EDGE if band == 0 else IRON, mirror=True)
    body.add("arm_right", spike((s.x + a * 0.5, s.y, s.z + a * 0.5), (s.x + a * 1.7, s.y - a * 0.3, s.z + a * 1.5), a * 0.24), IRON_EDGE)
    # Slabs over the chest from the left shoulder down, like the picture.
    d = who.depth
    for n, (z, tilt) in enumerate(((1.40, 0.10), (1.27, 0.13), (1.14, 0.15))):
        y = who.lean(z) + d * 1.10
        w = who.chest_w
        body.add("chest", blade([(-w * 1.05, y - 0.06, z + tilt), (w * (0.35 + 0.2 * n), y, z + 0.015), (w * (0.30 + 0.2 * n), y, z - 0.07), (-w * 0.95, y - 0.07, z + tilt - 0.12)], (-w * 0.35, y + 0.035, z + 0.02), 0.018), lambda band, at, n=n: (IRON_LIT, IRON, IRON_LIT)[n])
    _tassets(who, IRON, IRON_LIT, 0.30)
    _burning_rags(who, CLOTH, 0.46, 0.72, 4)
    body.add("pelvis", loft([ring((0, 0, who.hip + 0.03), who.hip_w * 1.16, 0.115), ring((0, 0, who.hip + 0.085), who.hip_w * 1.14, 0.113)]), BRONZE)
    _fire_sword(who, 0.86, 0.060)
    return body


def _fire_sword(who, long, wide):
    """A hilt with horns, and a blade that is one green flame with a black spine."""
    body, h = who.body, who.hand
    gear.begin_carried(who, long * 0.5)
    body.add("carried", limb([((h.x, h.y - 0.13, h.z), 0.017), ((h.x, h.y + 0.10, h.z), 0.017)], 5), CLOTH_LIT)
    body.add("carried", spike((h.x, h.y - 0.12, h.z), (h.x, h.y - 0.20, h.z), 0.032), IRON_EDGE)
    for way in (-1, 1):
        body.add("carried", limb([((h.x, h.y + 0.10, h.z), 0.026), ((h.x, h.y + 0.10, h.z + 0.09 * way), 0.022), ((h.x, h.y + 0.17, h.z + 0.17 * way), 0.004)], 5), IRON_LIT)
    y = h.y + 0.12
    edge = [(h.x, y, h.z - wide * 0.8), (h.x, y, h.z + wide * 0.8), (h.x, y + long * 0.30, h.z + wide * 1.05), (h.x, y + long * 0.42, h.z + wide * 0.78), (h.x, y + long * 0.80, h.z + wide * 0.95), (h.x, y + long, h.z), (h.x, y + long * 0.80, h.z - wide * 0.95), (h.x, y + long * 0.42, h.z - wide * 0.78), (h.x, y + long * 0.30, h.z - wide * 1.05)]
    body.add("carried", blade(edge, (h.x, y + long * 0.45, h.z), 0.014), lambda band, at: FIRE_HOT if at.y > y + long * 0.62 else FIRE, glow=0.9)
    spine = [(h.x, y - 0.01, h.z - wide * 0.34), (h.x, y - 0.01, h.z + wide * 0.34), (h.x, y + long * 0.66, h.z)]
    body.add("carried", blade(spine, (h.x, y + long * 0.25, h.z), 0.024), BONE_DARK)


def _cowl(who, cloth, lit, point=0.55, wide=1.0):
    """A deep hood that hangs forward over an empty dark."""
    c, r = who.head, who.head_r
    add = who.body.add
    add("head", loft([ring((0, c.y - r * 0.15, c.z - r * 1.5), r * 1.7 * wide, r * 1.45, 9), ring((0, c.y - r * 0.05, c.z - r * 0.7), r * 1.30, r * 1.30, 9), ring((0, c.y + r * 0.02, c.z + r * 0.15), r * 1.24, r * 1.36, 9), ring((0, c.y - r * 0.15, c.z + r * 0.95), r * 0.92, r * 1.15, 9), ring((0, c.y - r * (0.55 + point * 0.5), c.z + r * 1.42), r * 0.34, r * 0.44, 9), ring((0, c.y - r * (1.0 + point), c.z + r * 1.35), r * 0.05, r * 0.06, 9)]), lambda band, at: lit if at.x > r * 0.25 and band in (1, 2) else cloth, flop=lambda at: min(max((c.y - r * 0.9 - at.y) / r, 0.0), 0.5))
    y = c.y + r * 1.30
    hole = [(0, y + r * 0.10, c.z + r * 0.98), (-r * 0.66, y, c.z + r * 0.40), (-r * 0.70, y - r * 0.04, c.z - r * 0.45), (0, y - r * 0.10, c.z - r * 1.15), (r * 0.70, y - r * 0.04, c.z - r * 0.45), (r * 0.66, y, c.z + r * 0.40)]
    add("head", blade(hole, (0, y - r * 0.02, c.z), r * 0.08), SOCKET)
    # The rim of the hood stands out around the dark.
    for a, b in zip(hole, hole[1:] + hole[:1]):
        add("head", limb([((a[0] * 1.05, a[1], a[2]), r * 0.11), ((b[0] * 1.05, b[1], b[2]), r * 0.11)], 4), lit)
    return y


def raised_archer():
    """Stays behind and shoots. An empty hood with a crest of iron, and a bow of horn."""
    who = Biped("raised_archer", **_measures(hunch=0.05, depth=0.125, arm=0.036, leg=0.048))
    _ribs(who, plate=False)
    _limbs(who, CLOTH_LIT, IRON, IRON, IRON_LIT)
    who.begin_head(BONE_DARK)
    y = _cowl(who, CLOTH, CLOTH_LIT, point=0.9)
    body, c, r = who.body, who.head, who.head_r
    body.add_pair("head", box((r * 0.30, y + r * 0.10, c.z + r * 0.02), (r * 0.34, r * 0.07, r * 0.13), turned(y=-20)), FIRE_HOT, glow=1.0)
    # The crest over the brow, with one burning stone.
    body.add_pair("head", blade([(0, y + r * 0.22, c.z + r * 0.30), (r * 0.72, y + r * 0.02, c.z + r * 0.62), (r * 1.25, y - r * 0.5, c.z + r * 1.45), (r * 0.5, y + r * 0.04, c.z + r * 0.98), (0, y + r * 0.10, c.z + r * 1.35)], (r * 0.42, y + r * 0.14, c.z + r * 0.78), 0.014), IRON_EDGE)
    body.add("head", spike((0, y + r * 0.26, c.z + r * 0.50), (0, y + r * 0.22, c.z + r * 0.92), r * 0.13), FIRE, glow=1.0)
    # Scales over the chest, and a long torn coat.
    d, w = who.depth, who.chest_w
    for n in range(4):
        z = who.top - 0.03 - n * 0.095
        at = who.lean(z) + d * 1.10
        body.add_pair("chest", blade([(0.0, at + 0.02, z - 0.10), (w * 0.10, at + 0.01, z), (w * (0.98 - 0.08 * n), at - 0.055, z + 0.035), (w * (0.86 - 0.08 * n), at - 0.05, z - 0.065)], (w * 0.45, at + 0.015, z - 0.03), 0.012), IRON_LIT if n % 2 else IRON)
    gear.pauldrons(who, IRON_LIT, 1.15, layers=3)
    _tassets(who, IRON, IRON_LIT, 0.24)
    _burning_rags(who, CLOTH, 0.58, 0.95, 8)
    _burning_cape(who, CLOTH, 1.05, 0.95, 6)
    body.add("pelvis", loft([ring((0, 0, who.hip + 0.03), who.hip_w * 1.14, 0.113), ring((0, 0, who.hip + 0.075), who.hip_w * 1.12, 0.11)]), BRONZE)
    # Arrows on the back. Their feathers burn.
    foot, mouth = Vector((-0.06, who.lean(1.2) - d * 1.55, 1.02)), Vector((0.14, who.lean(1.5) - d * 1.75, 1.50))
    body.add("chest", limb([(foot, 0.048), (mouth, 0.062)], 7), IRON)
    for n in range(4):
        out = Vector(((n - 1.5) * 0.026, (n % 2) * 0.03, 0))
        way = (mouth - foot).normalized()
        body.add("chest", spike(mouth + out, mouth + out + way * 0.17, 0.022), FIRE, glow=0.9)
    _horn_bow(who)
    return body


def _horn_bow(who):
    """Two horns on a grip. It stands upright in the left hand."""
    body, h = who.body, Vector((-who.hand.x, who.hand.y, who.hand.z))
    body.part("carried", h)
    x, y = h.x, h.y + 0.03
    body.add("carried", limb([((x, y, h.z - 0.08), 0.022), ((x, y, h.z + 0.08), 0.022)], 6), CLOTH_LIT)
    for way in (-1, 1):
        path = [((x, y + 0.01, h.z + 0.06 * way), 0.026), ((x, y + 0.075, h.z + 0.24 * way), 0.031), ((x, y + 0.03, h.z + 0.44 * way), 0.024), ((x, y - 0.09, h.z + 0.60 * way), 0.015), ((x, y - 0.06, h.z + 0.70 * way), 0.003)]
        body.add("carried", limb(path, 6), lambda band, at: (IRON, IRON_LIT, IRON_EDGE, BONE)[band] if band >= 0 else IRON)
        body.add("carried", spike((x, y + 0.085, h.z + 0.24 * way), (x, y + 0.19, h.z + 0.33 * way), 0.020), IRON_EDGE)
        body.add("carried", limb([((x, y - 0.088, h.z + 0.59 * way), 0.0065), ((x, y - 0.088, h.z), 0.0065)], 4), FIRE_HOT, glow=1.0)


def raised_rogue():
    """Strikes from behind. A burning skull in a hood, half a cape and two knives."""
    who = Biped("raised_rogue", **_measures(hunch=0.20, head=1.58, shoulder=1.40, reach=0.72, splay=0.11, depth=0.125, arm=0.036, leg=0.050, stance=0.15))
    who.torso(CLOTH_LIT, lower=CLOTH)
    _limbs(who, CLOTH, IRON, IRON, IRON_LIT)
    who.begin_head(BONE_DARK)
    y = _cowl(who, CLOTH, CLOTH_LIT, point=0.6, wide=1.15)
    body, c, r = who.body, who.head, who.head_r
    # The face is only fire: eyes, a nose and a torn grin.
    face = y + r * 0.10
    body.add_pair("head", blade([(r * 0.10, face, c.z + r * 0.02), (r * 0.30, face, c.z + r * 0.34), (r * 0.60, face - r * 0.05, c.z + r * 0.36), (r * 0.48, face, c.z + r * 0.04)], (r * 0.36, face + r * 0.03, c.z + r * 0.18), 0.006), FIRE_HOT, glow=1.0)
    body.add("head", spike((0, face, c.z - r * 0.26), (0, face, c.z - r * 0.02), r * 0.09, 3), FIRE, glow=1.0)
    for n in range(5):
        x = (n - 2) * r * 0.20
        drop = abs(n - 2) * r * 0.07
        body.add("head", spike((x, face - abs(n - 2) * r * 0.02, c.z - r * 0.40 + drop), (x * 0.85, face, c.z - r * (0.78 - abs(n - 2) * 0.09)), r * 0.085, 3), FIRE, glow=0.95)
    # A cape over the left shoulder only, pinned with bronze.
    w, d, top = who.chest_w, who.depth, who.top
    rng = random.Random(11)
    for front in (1, -1):
        y0 = who.lean(top) + d * 1.02 * front
        hem = [(-w * share, y0 + 0.055 * front, top - 0.46 + 0.20 * (1.7 - share) + rng.uniform(-0.04, 0.05)) for share in (1.85, 1.35, 0.85, 0.35, -0.15, -0.6)]
        _burning_cloth(who, "chest", [(w * 0.62, y0 - 0.02 * front, top + 0.02), (-w * 1.05, y0 - 0.05 * front, top + 0.05)], (-w * 0.55, y0 + 0.05 * front, top - 0.14), hem, 0.016, lambda band, at: CLOTH if at.z > top - 0.25 else CLOTH_LIT, lambda at: min(max((top - 0.08 - at.z) / 0.4, 0.0), 0.7))
    body.add("chest", box((w * 0.50, who.lean(top) + d * 1.12, top - 0.03), (0.06, 0.03, 0.06), turned(y=45)), BRONZE)
    gear.pauldrons(who, IRON, 1.0, layers=2, only="right")
    gear.strap(who, BRONZE)
    body.add("pelvis", loft([ring((0, 0, who.hip + 0.03), who.hip_w * 1.16, 0.125), ring((0, 0, who.hip + 0.09), who.hip_w * 1.12, 0.12)]), BONE_DARK)
    body.add("pelvis", box((0.02, 0.13, who.hip + 0.06), (0.075, 0.025, 0.07)), BRONZE)
    _burning_rags(who, CLOTH, 0.60, 1.0, 21)
    # Fire streams off its back and its hood, as in the picture.
    for n, (x, z, long) in enumerate(((0.10, 1.34, 0.20), (-0.02, 1.22, 0.26), (0.12, 1.08, 0.18), (-0.10, 1.40, 0.16))):
        back = who.lean(z) - d * (0.98 if z < 1.3 else 0.80)
        body.add("chest", spike((x, back + 0.02, z), (x + (0.05 if n % 2 else -0.04), back - 0.13, z + long), 0.036, 3), FIRE if n % 2 else FIRE_HOT, flop=0.35, glow=0.8)
    for n, (x, z) in enumerate(((0.045, 0.9), (-0.05, 0.35), (0.02, -0.35))):
        body.add("head", spike((x, c.y - r * 1.15, c.z + r * z), (x * 1.6, c.y - r * 2.3, c.z + r * (z + 1.0)), 0.026, 3), FIRE if n % 2 else FIRE_HOT, flop=0.35, glow=0.8)
    _knives(who)
    return body


def _knives(who):
    """Two hooked knives, edge forward. One is in each arm, so both move."""
    body, h = who.body, who.hand
    long, wide = 0.40, 0.036
    for side, name in ((-1, "left"), (1, "right")):
        arm = "arm_" + name
        body.add(arm, limb([((h.x, h.y - 0.07, h.z), 0.015), ((h.x, h.y + 0.08, h.z), 0.015)], 5), CLOTH_LIT, mirror=side < 0)
        body.add(arm, box((h.x, h.y + 0.085, h.z), (0.03, 0.025, 0.12)), IRON_EDGE, mirror=side < 0)
        y = h.y + 0.095
        edge = [(h.x, y, h.z - wide), (h.x, y, h.z + wide * 0.7), (h.x, y + long * 0.55, h.z + wide * 1.3), (h.x, y + long, h.z + wide * 3.2), (h.x, y + long * 0.62, h.z - wide * 0.5)]
        body.add(arm, blade(edge, (h.x, y + long * 0.45, h.z + wide * 0.3), 0.010), FIRE, mirror=side < 0, glow=0.9)
        back = [(h.x, y, h.z + wide * 0.1), (h.x, y, h.z + wide * 0.9), (h.x, y + long * 0.55, h.z + wide * 1.45), (h.x, y + long * 0.86, h.z + wide * 2.6)]
        body.add(arm, blade(back, (h.x, y + long * 0.4, h.z + wide * 0.8), 0.015), BONE_DARK, mirror=side < 0)


BODIES = [raised_warrior, raised_archer, raised_rogue]
