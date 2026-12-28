"""What enemies wear, hold and grow. Every function takes a Biped or a Body.

Held things point forward from the right hand. The arm lifts them.
"""
import math
import random

from mathutils import Vector

from body_kit import START, blade, box, limb, loft, ring, spike, turned

# ------------------------------------------------------------------ Heads


def kettle_helm(who, steel, rim=1.55, z=0.25):
    c, r = who.head, who.head_r
    base = c.z + r * z
    who.body.add("head", loft([ring((0, c.y, base), r * rim, r * rim, 9), ring((0, c.y, base + r * 0.14), r * rim * 0.98, r * rim * 0.98, 9), ring((0, c.y, base + r * 0.2), r * 1.12, r * 1.14, 9), ring((0, c.y, base + r * 0.8), r * 0.9, r * 0.92, 9), ring((0, c.y, base + r * 1.12), r * 0.25, r * 0.25, 9)]), steel)


def great_helm(who, steel, slit="0B0908", eyes=None, glow=1.0, cross=None):
    c, r = who.head, who.head_r
    who.body.add("head", loft([ring((0, c.y + r * 0.1, c.z - r * 1.15), r * 0.95, r * 1.0), ring((0, c.y + r * 0.08, c.z - r * 0.2), r * 1.18, r * 1.22), ring((0, c.y, c.z + r * 0.75), r * 1.1, r * 1.14), ring((0, c.y - r * 0.05, c.z + r * 1.25), r * 0.72, r * 0.76)]), steel)
    who.body.add("head", box((0, c.y + r * 1.12, c.z + r * 0.18), (r * 1.7, r * 0.32, r * 0.2)), slit)
    if eyes:
        who.body.add_pair("head", box((r * 0.42, c.y + r * 1.22, c.z + r * 0.18), (r * 0.36, r * 0.2, r * 0.12)), eyes, glow=glow)
    if cross:
        who.body.add("head", box((0, c.y + r * 1.2, c.z - r * 0.35), (r * 0.16, r * 0.24, r * 1.0)), cross)


def hood(who, cloth, inside="0A0808", point=0.5, eyes=None, glow=1.0, deep=1.0):
    """A cowl with a dark hole for a face."""
    c, r = who.head, who.head_r
    who.body.add("head", loft([ring((0, c.y - r * 0.05, c.z - r * 1.35), r * 1.35, r * 1.2), ring((0, c.y, c.z - r * 0.5), r * 1.22, r * 1.22), ring((0, c.y - r * 0.05, c.z + r * 0.5), r * 1.12, r * 1.22), ring((0, c.y - r * 0.35, c.z + r * 1.2), r * 0.5, r * 0.65), ring((0, c.y - r * (0.7 + point), c.z + r * 1.35), r * 0.08, r * 0.1)]), cloth)
    y = c.y + r * 1.16 * deep
    hole = [(0, y, c.z + r * 0.78), (-r * 0.62, y, c.z + r * 0.2), (-r * 0.55, y, c.z - r * 0.7), (0, y, c.z - r * 1.0), (r * 0.55, y, c.z - r * 0.7), (r * 0.62, y, c.z + r * 0.2)]
    who.body.add("head", blade(hole, (0, y - r * 0.02, c.z - r * 0.1), r * 0.1), inside)
    if eyes:
        who.body.add_pair("head", box((r * 0.27, y + r * 0.1, c.z), (r * 0.26, r * 0.08, r * 0.14), turned(y=-14)), eyes, glow=glow)


def horns(who, bone, out=1.6, up=1.4, back=0.2, r=0.22, start=0.75, glow=0.0):
    c, s = who.head, who.head_r
    path = [((s * 0.6, c.y, c.z + s * start), s * r), ((s * out * 0.75, c.y - s * back * 0.4, c.z + s * (start + up * 0.22)), s * r * 0.85), ((s * out, c.y - s * back, c.z + s * (start + up)), s * r * 0.1)]
    who.body.add_pair("head", limb(path, 5), bone, glow=glow)


def tusks(who, bone, z=-0.55, size=0.6, apart=0.42, y=1.0):
    c, r = who.head, who.head_r
    who.body.add_pair("head", spike((r * apart, c.y + r * y, c.z + r * z), (r * apart * 1.25, c.y + r * (y + 0.18), c.z + r * (z + size)), r * 0.13), bone)


def halo(who, gold, r=0.24, back=0.14, up=0.05, rays=9, glow=0.8, part="head"):
    """A ring of metal rays behind the head."""
    c = who.head
    for n in range(rays):
        angle = math.tau * (n + 0.5) / rays
        way = Vector((math.cos(angle), 0, math.sin(angle)))
        middle = Vector((0, c.y - back, c.z + up))
        side = Vector((-way.z, 0, way.x))
        a, b, tip = middle + way * r * 0.72 - side * r * 0.24, middle + way * r * 0.72 + side * r * 0.24, middle + way * r * 1.25
        who.body.add(part, blade([a, b, tip], middle + way * r * 0.88, 0.008), gold, glow=glow)


# ------------------------------------------------------------------ Cloth


def rags(who, cloth, z_top=None, long=0.34, wide=0.8, seed=1, part="pelvis", back=True):
    """Torn cloth that hangs in front and behind."""
    rng = random.Random(seed)
    top = z_top or who.hip + 0.06
    w = who.hip_w * wide
    for face in ((1, -1) if back else (1,)):
        y = (who.depth * 0.95 + who.belly * 0.45 + 0.015) * face
        hem = [(w * share, y + 0.035 * face, top - long * rng.uniform(0.72, 1.05)) for share in (1.1, 0.55, 0.0, -0.55, -1.1)]
        who.body.add(part, blade([(-w, y, top), (w, y, top)] + hem, (0, y + 0.02 * face, top - long * 0.45), 0.014), cloth, flop=lambda at: min(max((top - at.z) / long, 0.0), 0.95))


def robe(who, cloth, trim=None, wide=1.9, bottom=0.06, sides=10, seed=2, ragged=0.10, flop=0.8):
    """A skirt down to the floor, with a torn hem. It hides the legs."""
    rng = random.Random(seed)
    top = who.hip + 0.12
    w, d = who.hip_w, who.depth
    rings = [ring((0, 0, top), w * 0.95, d * 0.95, sides), ring((0, 0, top * 0.62), w * (1 + (wide - 1) * 0.42), d * (1 + (wide - 1) * 0.5), sides)]
    hem = ring((0, -0.02, bottom), w * wide, d * wide * 1.1, sides)
    rings.append([point + Vector((0, 0, rng.uniform(0, ragged))) for point in hem])
    who.body.add("pelvis", loft(rings), lambda band, at: START_DARK if band in (START, -2) else (trim if trim and band == 1 and at.z < top * 0.3 else cloth), flop=lambda at: min(max((top - at.z) / top, 0.0), 1.0) * flop)


START_DARK = "0C0A0A"


def cape(who, cloth, long=0.95, wide=1.0, seed=3, z_top=None, back=0.0):
    rng = random.Random(seed)
    top = z_top or who.top + 0.02
    w = who.chest_w * wide
    y = who.lean(top) - who.depth * 1.05 - back
    low = top - long
    hem = [(w * 1.25 * share, y - 0.16, low + rng.uniform(0, long * 0.16)) for share in (1.0, 0.6, 0.2, -0.2, -0.6, -1.0)]
    who.body.add("chest", blade([(-w * 0.9, y + 0.03, top), (w * 0.9, y + 0.03, top)] + hem, (0, y - 0.09, top - long * 0.5), 0.02), cloth, flop=lambda at: min(max((top - at.z) / long, 0.0), 1.0) * 0.95)


def tabard(who, cloth, sign=None, long=0.42, seed=4):
    """Cloth over the chest, and a sign on it."""
    top = who.top - 0.06
    rows = [top, who.hip + (who.top - who.hip) * 0.45, who.hip + 0.06]
    w = who.chest_w * 0.62
    front = [who.front(z, 0.02) for z in rows]
    outline = [(-w, front[0].y - 0.02, rows[0]), (w, front[0].y - 0.02, rows[0]), (w, front[2].y, rows[2]), (-w, front[2].y, rows[2])]
    who.body.add("chest", blade(outline, front[1] + Vector((0, 0.01, 0)), 0.012), cloth)
    rags(who, cloth, long=long, wide=0.85, seed=seed)
    if sign:
        at = front[1] + Vector((0, 0.034, 0.05))
        who.body.add("chest", blade([at + Vector((0, 0, 0.10)), at + Vector((0.06, 0, 0)), at + Vector((0, 0, -0.10)), at + Vector((-0.06, 0, 0))], at, 0.01), sign)


# ------------------------------------------------------------------ Armor


def pauldrons(who, steel, size=1.0, spikes=None, layers=2, only=None):
    """Plates on the shoulders. They move with the arms."""
    s, r = who.shoulder, who.arm_r * 2.1 * size
    for side, name in ((-1, "left"), (1, "right")):
        if only and name != only:
            continue
        for n in range(layers):
            z = s.z + r * 0.35 - n * r * 0.55
            wide = r * (1.0 + n * 0.12)
            who.body.add("arm_" + name, loft([ring((s.x + r * 0.18, s.y, z - r * 0.55), wide, wide, 7, turned(y=18)), ring((s.x + r * 0.10, s.y, z), wide * 0.92, wide * 0.92, 7, turned(y=18)), ring((s.x, s.y, z + r * 0.42), wide * 0.4, wide * 0.4, 7, turned(y=18))]), steel, mirror=side < 0)
        if spikes:
            for y in (-0.35, 0.35):
                who.body.add("arm_" + name, spike((s.x + r * 0.4, s.y + y * r, s.z + r * 0.4), (s.x + r * 1.3, s.y + y * r * 1.5, s.z + r * 1.35), r * 0.2), spikes, mirror=side < 0)


def breastplate(who, steel, trim=None):
    top, low = who.top - 0.04, who.hip + (who.top - who.hip) * 0.30
    mid = (top + low) * 0.5
    w = who.chest_w
    who.body.add("chest", loft([ring((0, who.lean(low) + who.belly * 0.4, low), w * 0.88 + who.belly * 0.6, who.depth * 1.02 + who.belly * 0.6), ring((0, who.lean(mid) + 0.015, mid), w * 1.08 + who.belly * 0.4, who.depth * 1.2 + who.belly * 0.4), ring((0, who.lean(top), top), w * 0.96, who.depth * 1.05)]), steel)
    if trim:
        who.body.add("chest", box(who.front(mid, 0.05), (0.03, 0.03, (top - low) * 0.95)), trim)


def strap(who, leather):
    a, b = who.front(who.top - 0.10, 0.015), who.front(who.hip + 0.08, 0.02)
    w = who.chest_w
    who.body.add("chest", blade([(-w * 0.82, a.y - 0.05, a.z), (-w * 0.5, a.y - 0.01, a.z + 0.02), (w * 0.82, b.y - 0.04, b.z + 0.04), (w * 0.5, b.y, b.z)], ((0, (a.y + b.y) * 0.5 + 0.02, (a.z + b.z) * 0.5)), 0.014), leather)


# ------------------------------------------------------------------ Held things


def begin_carried(who, ahead=0.25):
    who.body.part("carried", who.hand + Vector((0, ahead, 0)))


def _shaft(who, wood, back, ahead, r=0.018, lift=0.0):
    h = who.hand
    who.body.add("carried", limb([((h.x, h.y - back, h.z - lift * back), r), ((h.x, h.y + ahead, h.z + lift * ahead), r)], 5), wood)
    return Vector((h.x, h.y + ahead, h.z + lift * ahead))


def sword(who, steel, wood, long=0.75, wide=0.055, edge=None, guard=True, glow=0.0, tip=0.16, curve=0.0):
    begin_carried(who, long * 0.5)
    h = who.hand
    _shaft(who, wood, 0.10, 0.09)
    if guard:
        who.body.add("carried", box((h.x, h.y + 0.10, h.z), (0.05, 0.035, wide * 4.2)), wood)
    y = h.y + 0.115
    outline = [(h.x, y, h.z - wide), (h.x, y, h.z + wide), (h.x, y + long * 0.6, h.z + wide * 0.95 + curve * 0.5), (h.x, y + long, h.z + curve), (h.x, y + long - tip, h.z - wide * 0.95 + curve * 0.6)]
    who.body.add("carried", blade(outline, (h.x, y + long * 0.45, h.z + curve * 0.3), 0.016), lambda band, at: (edge or steel) if at.z < h.z else steel, glow=glow)


def axe(who, steel, wood, shaft=0.62, size=0.2, edge=None, double=False, glow=0.0):
    begin_carried(who, shaft * 0.5)
    tip = _shaft(who, wood, 0.12, shaft)
    for way in ((-1, 1) if double else (-1,)):
        x, y, z = tip.x, tip.y - size * 0.45, tip.z
        outline = [(x, y - size * 0.18, z), (x, y + size * 0.18, z), (x, y + size * 0.6, z + way * size * 0.95), (x, y, z + way * size * 1.12), (x, y - size * 0.6, z + way * size * 0.95)]
        who.body.add("carried", blade(outline, (x, y, z + way * size * 0.55), 0.024), lambda band, at: (edge or steel) if abs(at.z - z) > size * 0.6 else steel, glow=glow)


def hammer(who, stone, wood, shaft=0.6, size=(0.2, 0.2, 0.34), glow=0.0, bands=None):
    begin_carried(who, shaft * 0.6)
    tip = _shaft(who, wood, 0.14, shaft, 0.026)
    who.body.add("carried", box(tip, size), stone, glow=glow)
    if bands:
        who.body.add("carried", box(tip, (size[0] * 1.12, size[1] * 1.12, size[2] * 0.22)), bands)


def club(who, wood, long=0.8, r=0.09, studs=None, bark=None):
    begin_carried(who, long * 0.5)
    h = who.hand
    who.body.add("carried", limb([((h.x, h.y - 0.12, h.z), r * 0.4), ((h.x, h.y + 0.12, h.z), r * 0.5), ((h.x, h.y + long * 0.7, h.z), r), ((h.x, h.y + long, h.z), r * 0.8)], 7), lambda band, at: bark or wood if band == 1 else wood)
    if studs:
        for n in range(7):
            angle = math.tau * n / 3.5
            y = h.y + long * (0.55 + 0.055 * n)
            out = Vector((math.cos(angle), 0, math.sin(angle)))
            who.body.add("carried", spike(Vector((h.x, y, h.z)) + out * r * 0.8, Vector((h.x, y, h.z)) + out * r * 1.9, r * 0.24), studs)


def spear(who, steel, wood, long=1.05, size=0.2):
    begin_carried(who, long * 0.5)
    tip = _shaft(who, wood, 0.5, long, 0.016)
    who.body.add("carried", blade([(tip.x, tip.y - 0.02, tip.z), (tip.x, tip.y + size * 0.3, tip.z + size * 0.26), (tip.x, tip.y + size, tip.z), (tip.x, tip.y + size * 0.3, tip.z - size * 0.26)], (tip.x, tip.y + size * 0.35, tip.z), 0.014), steel)


def pickaxe(who, steel, wood, shaft=0.5, size=0.24):
    begin_carried(who, shaft * 0.5)
    tip = _shaft(who, wood, 0.12, shaft)
    for way in (-1, 1):
        who.body.add("carried", spike((tip.x, tip.y, tip.z), (tip.x, tip.y - size * 0.22, tip.z + size * way), 0.034), steel)


def staff(who, wood, ahead=0.35, up=1.0, down=0.62, r=0.02):
    """A staff that stands upright in the hand. Returns the place of its top."""
    begin_carried(who, 0.05)
    h = who.hand
    foot, top = Vector((h.x, h.y + 0.02, h.z - down)), Vector((h.x, h.y + 0.05, h.z + up))
    who.body.add("carried", limb([(foot, r * 0.8), (h + Vector((0, 0.03, 0)), r), (top, r * 1.2)], 5), wood)
    return top


# ------------------------------------------------------------------ Things that grow


def crystal(body, part, base, tip, r, color, glow=0.5, sides=5, mirror=False):
    """A crystal: a straight shaft with a point."""
    base, tip = Vector(base), Vector(tip)
    way = tip - base
    turn = way.to_track_quat("Z", "Y").to_matrix()
    points = [ring(base, r * 0.7, r * 0.7, sides, turn), ring(base + way * 0.68, r, r, sides, turn), ring(tip, r * 0.06, r * 0.06, sides, turn)]
    body.add(part, loft(points), color, glow=glow, mirror=mirror)


def crystals(body, part, middle, out, count, size, color, glow=0.5, spread=0.8, seed=5):
    rng = random.Random(seed)
    out = Vector(out).normalized()
    for n in range(count):
        way = (out + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * spread).normalized()
        long = size * rng.uniform(0.55, 1.15)
        base = Vector(middle) + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * size * 0.28
        crystal(body, part, base - way * size * 0.15, base + way * long, size * rng.uniform(0.13, 0.22), color, glow * rng.uniform(0.6, 1.0))


def mushroom(body, part, foot, up, size, cap, stem, spots=None, glow=0.0):
    foot, up = Vector(foot), Vector(up).normalized()
    turn = up.to_track_quat("Z", "Y").to_matrix()
    body.add(part, limb([(foot, size * 0.16), (foot + up * size * 0.75, size * 0.13)], 5), stem)
    body.add(part, loft([ring(foot + up * size * 0.62, size * 0.5, size * 0.5, 7, turn), ring(foot + up * size * 0.78, size * 0.52, size * 0.52, 7, turn), ring(foot + up * size * 1.05, size * 0.3, size * 0.3, 7, turn), ring(foot + up * size * 1.14, size * 0.06, size * 0.06, 7, turn)]), cap, glow=glow)
    if spots:
        side = turn @ Vector((1, 0, 0))
        body.add(part, box(foot + up * size * 0.98 + side * size * 0.36, (size * 0.16,) * 3), spots, glow=0.8)


def candle(body, part, foot, high, r, wax, flame="FFB45A", glow=1.0, lean=(0, 0, 0)):
    foot = Vector(foot)
    top = foot + Vector((0, 0, high)) + Vector(lean)
    body.add(part, limb([(foot, r * 1.15), (top, r * 0.9)], 6), wax)
    body.add(part, spike(top + Vector((0, 0, r * 0.2)), top + Vector((0, 0, r * 3.4)), r * 0.62), flame, glow=glow)


def chain(body, part, a, b, iron, links=6, r=0.02):
    a, b = Vector(a), Vector(b)
    for n in range(links):
        middle = a.lerp(b, (n + 0.5) / links)
        body.add(part, box(middle, ((r * 2.2, r * 0.8, r * 2.6) if n % 2 else (r * 0.8, r * 2.2, r * 2.6))), iron)
