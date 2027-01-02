"""What the player's dead wear: scarves, mantles, hoods, strips of cloth, boots, belts
and plates of iron. Every function takes a Dead (dead_body.py).

Torn cloth burns along its border: see burning().
"""
import math
import random

from mathutils import Vector

from body_kit import box, loft, ring, turned
from dead_body import mix_hex, mix_share
from dead_paint import BRONZE, BRONZE_LIT, CLOTH, CLOTH_LIT, FIRE, IRON, IRON_EDGE, IRON_LIT, LEATHER, LEATHER_LIT
from dead_shapes import BACK, FRONT, RIM, UP, along, hoop, horn, sheet, torn, tube

AHEAD = Vector((0, 1, 0))


def burning(who, part, shape, cloth, below, flop=0.0, lining=None, mirror=False, lit=None, glow=0.55):
    """Adds cloth whose border burns wherever `below(place)` is true. `lit` is the
    colour of the folds that stand out, chosen by `cloth` being a function if needed."""
    inside = lining or mix_hex(cloth if isinstance(cloth, str) else CLOTH, "000000", 0.35)
    def paint(band, at):
        if band == RIM:
            return FIRE if below(at) else (lit or CLOTH_LIT)
        if band == BACK:
            return inside
        return cloth(band, at) if callable(cloth) else cloth
    who.add(part, shape, paint, flop=flop, mirror=mirror, glow=lambda band, at: glow if band == RIM and below(at) else 0.0)


def folds(seed, count, deep):
    """How far a fold stands out at an angle, in shares. Uneven, like real cloth."""
    rng = random.Random(seed)
    waves = [(count * rng.uniform(0.7, 1.35), rng.uniform(0, math.tau), rng.uniform(0.5, 1.0)) for _ in range(3)]
    return lambda a: deep * sum(size * math.sin(a * many + start) for many, start, size in waves) / 2.0


# ------------------------------------------------------------------ Cloth


def scarf(who, cloth=CLOTH_LIT, dark=CLOTH, size=1.0, seed=1, tail=None):
    """Cloth wound round the neck three times. `tail` is how long its end hangs down
    the back, in meters."""
    n = who.neck
    for k, (up, wide, thick, x, y) in enumerate(((-0.030, 0.118, 0.040, 7, -5), (0.012, 0.100, 0.036, -9, 6), (0.046, 0.086, 0.030, 5, 9))):
        who.add("chest", hoop(n + Vector((0, 0.012 - 0.006 * k, up * size)), wide * size, wide * 0.92 * size, thick * size, turned(x=x - 8, y=y), 11 if who.plain else 16, 6, 0.24, seed + k, 0.86), cloth if k % 2 == 0 else dark)
    if tail:
        reach = torn(seed + 7, 0.14)
        def place(u, v):
            z = n.z - 0.01 - v * tail - reach(round(u * 4)) * v * v
            return (mix_share(0.10, -0.02, u) * (1 + 0.5 * v), n.y - 0.125 * size - 0.06 * v - 0.015 * math.sin(u * 7 + v * 5), z)
        burning(who, "chest", sheet(place, 4, 6, 0.010), cloth, lambda at: at.z < n.z - tail * 0.7, flop=lambda at: min(max((n.z - at.z) / tail, 0.0), 0.95))


def mantle(who, cloth, seed, fall=0.20, start=-180.0, end=180.0, cols=24, rows=6, out=0.03, hem=0.10, holes=(), lit=None, neck=0.092, glow=0.55, tilt=0.0, deep=0.10, dip=0.0):
    """Cloth over the shoulders. Angles go round from the right (0) over the front (90)
    to the left (180). `tilt` lets it hang lower on the left, `dip` in the middle of the
    front and the back. Returns place(u, v), so that a sign can lie on it."""
    top, s = who.neck + Vector((0, 0, -0.004)), who.shoulder
    fold, reach = folds(seed, 7, deep), torn(seed, hem)
    closed = end - start >= 359.0
    def place(u, v):
        a = math.radians(mix_share(start, end, u))
        x, y = math.cos(a), math.sin(a)
        # Out over the round of the shoulder, then down and a little in.
        over = along([(0, 0.0), (0.22, 0.52), (0.46, 0.95), (0.75, 1.04), (1, 1.0)], v)
        drop = along([(0, 0.0), (0.22, 0.10), (0.46, 0.30), (1, 1.0)], v)
        loose = fold(a) * max(v - 0.15, 0.0) * 1.2
        wide = mix_share(neck, s.x + out, over) * (1 + loose)
        depth = mix_share(neck * 0.98, who.depth + out + 0.035, over) * (1 + loose * 1.3)
        z = top.z - drop * (fall + 0.10 - tilt * x + dip * y * y) + 0.022 * abs(x) * math.sin(min(v * 2.2, 1.0) * math.pi) - (reach(round(u * cols) % cols) if v > 0.99 else 0.0)
        return Vector((x * wide, mix_share(top.y, who.lean(min(z, who.top)), min(v * 1.6, 1.0)) + y * depth - 0.006, z))
    low = top.z - fall * 0.62
    burning(who, "chest", sheet(place, cols, rows, 0.011, holes, closed), cloth, lambda at: at.z < low, lit=lit, flop=lambda at: min(max((top.z - 0.12 - at.z) / max(fall, 0.1), 0.0), 1.0) * 0.25, glow=glow)
    return place


def sign(who, place, u, v, wide, high, cells, color, glow=0.0, part="chest"):
    """A sign that lies on a mantle. `cells` are rows of text: "#" is painted."""
    rows, cols = len(cells), len(cells[0])
    holes = [(c, r) for r in range(rows) for c in range(cols) if cells[r][c] != "#"]
    def spot(a, b):
        at = place(u + (a - 0.5) * wide, v + (b - 0.5) * high)
        beside, under = place(u + (a - 0.5) * wide + 0.01, v + (b - 0.5) * high), place(u + (a - 0.5) * wide, v + (b - 0.5) * high + 0.02)
        normal = (beside - at).cross(at - under)
        normal = normal.normalized() if normal.length > 1e-9 else AHEAD
        if normal.dot(at - Vector((0, 0, at.z))) < 0:
            normal = -normal
        return at + normal * 0.013
    who.add(part, sheet(spot, cols, rows, 0.005, holes), color, glow=glow)


def cloak(who, cloth, long, seed, wide=1.15, cols=9, rows=7, hem=0.22, holes=(), glow=0.55, spread=0.16, drop=0.0):
    """Hangs from the shoulders down the back."""
    top, s = who.top + 0.025 - drop, who.shoulder
    fold, reach = folds(seed, 4, 0.05), torn(seed, hem)
    def place(u, v):
        side = mix_share(1, -1, u)
        w = s.x * wide * (1 + spread * v * 2)
        back = who.lean(who.top) - who.depth - 0.045 - 0.13 * v ** 1.3 + 0.10 * abs(side) ** 2.2
        return Vector((side * w, back + fold(u * 6.0) * (0.3 + v), top - v * long - 0.045 * abs(side) ** 2 - (reach(round(u * cols)) if v > 0.99 else 0.0)))
    burning(who, "chest", sheet(place, cols, rows, 0.011, holes), cloth, lambda at: at.z < top - long * 0.55, flop=lambda at: min(max((top - at.z) / long, 0.0), 1.0) * 0.9, glow=glow)


def skirt(who, cloth, long, seed, wide=1.7, start=-180.0, end=180.0, cols=20, rows=5, hem=0.10, holes=(), deep=0.055, lit=None, loose=0.55, glow=0.55, high=0.045, tight=1.18):
    """Cloth that hangs from the belt all round, or over some of the way."""
    top, w, d = who.hip + high, who.hip_w * tight, 0.118 * tight
    fold, reach = folds(seed, 6, deep), torn(seed, hem)
    closed = end - start >= 359.0
    def place(u, v):
        a = math.radians(mix_share(start, end, u))
        out = (1 + (wide - 1) * v ** 0.9) * (1 + fold(a) * (0.25 + v))
        return Vector((math.cos(a) * w * out, math.sin(a) * d * out, top - v * long - (reach(round(u * cols) % cols) if v > 0.99 else 0.0)))
    burning(who, "pelvis", sheet(place, cols, rows, 0.011, holes, closed), cloth, lambda at: at.z < top - long * 0.6, lit=lit, flop=lambda at: min(max((top - at.z) / long, 0.0), 1.0) * loose, glow=glow)
    return place


def strip(who, x, y, wide, long, cloth, seed, part="pelvis", top=None, turn=0.0, hem=0.08, loose=0.7, glow=0.55, cols=3, rows=5, lean=0.05, narrow=1.0):
    """One strip of cloth that hangs from the belt. `turn` is where it looks, in degrees
    from straight ahead to its right."""
    top = top or who.hip + 0.05
    a = math.radians(turn)
    out, side = Vector((math.sin(a), math.cos(a), 0)), Vector((math.cos(a), -math.sin(a), 0))
    reach = torn(seed, hem)
    def place(u, v):
        bend = 0.012 * math.sin(u * 5 + seed) * v
        return Vector((x, y, top)) + side * ((0.5 - u) * wide * mix_share(1.0, narrow, v)) + out * (lean * v + bend) - UP * (v * long + (reach(round(u * cols)) if v > 0.99 else 0.0))
    shape = sheet(place, cols, rows, 0.010)
    burning(who, part, shape, cloth, lambda at: at.z < top - long * 0.72, flop=lambda at: min(max((top - at.z) / long, 0.0), 1.0) * loose, glow=glow)


def hood(who, cloth, lit, seed=3, deep=1.0, point=0.0, open_at=50.0, size=1.0, low=-1.25, tip=0.0):
    """A hood round the skull with a wide mouth. `point` pulls its back out to a tip."""
    c, r = who.head, 0.135 * who.size * size
    fold = folds(seed, 3, 0.05)
    levels = [(0.0, (1.46, 0.02, 0.0)), (0.14, (1.34, 0.50, 0.05)), (0.34, (0.98, 1.00, 0.3)), (0.62, (0.15, 1.20, 1.0)), (0.84, (-0.70, 1.10, 0.92)), (1.0, (low, 1.35, 0.75))]
    def place(u, v):
        high, wide, gape = along([(t, Vector(at)) for t, at in levels], v)
        gap = math.radians(open_at) * gape
        a = mix_share(math.tau - gap, gap, u)
        # a = 0 looks ahead, so the mouth is there.
        back = max(-math.cos(a), 0.0)
        ahead = max(math.cos(a), 0.0)
        x = math.sin(a) * r * wide * (1 + fold(a) * v)
        y = math.cos(a) * r * wide * (1.14 if math.cos(a) > 0 else 1.05) + r * (0.06 + 0.24 * deep * ahead)
        y -= r * point * back * max(1.0 - abs(high - 0.9) * 1.1, 0.0)
        z = high * r + r * 0.05 * ahead * (1 - v) + r * tip * back * max(1.0 - abs(high - 0.9), 0.0)
        return c + Vector((x, y, z))
    who.add("head", sheet(place, *((12, 6) if who.plain else (16, 9)), 0.013), lambda band, at: lit if band == RIM else ("06090A" if band == BACK else cloth), flop=lambda at: 0.12 if at.y < c.y - r else 0.0)


def sleeve(who, cloth, sides=(-1, 1), low=0.55, wide=1.0, seed=5, hem=0.07, r=0.052, high=1.35, flare=1.0):
    """Cloth on the upper arm that ends in rags. `low` is how far down it reaches, as
    a share of the way to the elbow."""
    s, e = who.shoulder, who.elbow
    foot = s.lerp(e, low)
    reach, fold = torn(seed, hem), folds(seed, 4, 0.10)
    def place(u, v):
        a = u * math.tau
        own = mix_share(r * high, r * flare, v) * wide * (1 + fold(a) * (0.4 + v)) * (1.0 if v > 0.02 else 0.55)
        at = (s + Vector((-0.012, 0, 0.035))).lerp(foot, v)
        return at + Vector((math.cos(a) * own, math.sin(a) * own * 1.05, 0.02 * math.cos(a) * (1 - v) * -1)) - UP * (reach(round(u * 10) % 10) if v > 0.99 else 0.0)
    for side in sides:
        burning(who, "arm_left" if side < 0 else "arm_right", sheet(place, 10, 2 if who.plain else 4, 0.009, closed=True), cloth, lambda at: at.z < foot.z + 0.03, mirror=side < 0, flop=lambda at: 0.10 if at.z < foot.z else 0.0)


def trousers(who, cloth, sides=(-1, 1), low=0.30, wide=1.0, seed=6, gather=True, hem=0.05):
    """Loose cloth on the legs. With `gather` it is tied under the knee, else torn."""
    a, k, f = who.socket, who.knee, who.ankle
    reach, fold = torn(seed, hem), folds(seed, 5, 0.09)
    stops = [(0.0, a + Vector((-0.004, 0, 0.03))), (0.55, k + Vector((0, 0.0, 0.05))), (1.0, Vector((mix_share(k.x, f.x, 0.5), 0.005, low)))]
    wides = [(0.0, 0.074), (0.35, 0.092), (0.62, 0.082), (0.86, 0.090 if gather else 0.078), (1.0, 0.045 if gather else 0.080)]
    def place(u, v):
        angle = u * math.tau
        own = along(wides, v) * wide * (1 + fold(angle + v * 2.5) * (0.5 + v))
        return along(stops, v) + Vector((math.cos(angle) * own, math.sin(angle) * own, 0)) - UP * (reach(round(u * 12) % 12) if v > 0.99 and not gather else 0.0)
    for side in sides:
        burning(who, "leg_left" if side < 0 else "leg_right", sheet(place, 12, 5 if who.plain else 7, 0.010, closed=True), cloth, lambda at: not gather and at.z < low + 0.02, mirror=side < 0)


def wraps(who, limb, a, b, r, count, color, other, sides=(-1, 1), seed=4, ends=(1.0, 1.0)):
    """Bands of cloth or leather, wound round a bone. Each lies a little askew."""
    a, b = Vector(a), Vector(b)
    rng = random.Random(seed)
    for n in range(count):
        t = (n + 0.5) / count
        own = r * mix_share(ends[0], ends[1], t) * rng.uniform(0.95, 1.08)
        half = (b - a) * (0.56 / count)
        tip = Vector((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), 0)) * r * 0.5
        at = a.lerp(b, t)
        who.add_to(limb, tube([(at - half - tip, own * 0.94), (at - half * 0.7 - tip, own * 1.05), (at + half * 0.7 + tip, own * 1.05), (at + half + tip, own * 0.94)], 8, AHEAD), color if n % 2 else other, sides)


# ------------------------------------------------------------------ Leather


def belt(who, color=LEATHER, buckle=BRONZE, size=1.0, up=0.045, wide=1.24, deep=0.132, high=0.052, round_one=False):
    """A broad belt with a large buckle."""
    z, w = who.hip + up, who.hip_w * wide
    who.add("pelvis", loft([ring((0, 0, z - high * 0.5), w, deep, 14), ring((0, 0, z + high * 0.5), w * 0.985, deep * 0.985, 14)]), lambda band, at: LEATHER_LIT if color == LEATHER and band == 0 and at.y > 0 else color)
    y, s = deep + 0.010, 0.040 * size
    if round_one:
        who.add("pelvis", hoop((0, y, z), s * 1.05, s * 1.2, 0.0085 * size, turned(x=90), 12, 5), buckle)
        who.add("pelvis", box((0, y, z), (0.010, 0.014, s * 2.2)), buckle)
        return
    for x, height, size_x, size_z in ((0, s, s * 2.3, 0.016), (0, -s, s * 2.3, 0.016), (s * 1.08, 0, 0.016, s * 2.0), (-s * 1.08, 0, 0.016, s * 2.0)):
        who.add("pelvis", box((x, y, z + height), (size_x * (1 if size_x > 0.02 else size), 0.016, size_z * (1 if size_z > 0.02 else size))), buckle)
    who.add("pelvis", box((s * 0.4, y + 0.004, z), (s * 1.3, 0.010, 0.010)), BRONZE_LIT)


def pouch(who, x, y, turn, size=(0.085, 0.045, 0.10), color=LEATHER, flap=LEATHER_LIT, drop=0.03):
    """A bag on the belt with a flap."""
    at = Vector((x, y, who.hip + 0.045 - drop - size[2] * 0.5))
    way = turned(z=-turn)
    who.add("pelvis", box(at, size, way, 0.90), color)
    who.add("pelvis", box(at + way @ Vector((0, 0.005, size[2] * 0.34)), (size[0] * 1.12, size[1] * 1.22, size[2] * 0.46), way @ turned(x=-4)), flap)
    who.add("pelvis", box(at + way @ Vector((0, size[1] * 0.66, size[2] * 0.12)), (0.018, 0.012, 0.022), way), BRONZE)


def sash(who, color=LEATHER_LIT, side=1, wide=0.036, buckle=BRONZE, out=0.014):
    """A strap from one shoulder over the chest down to the belt on `side`."""
    high, low = who.top + 0.018, who.hip + 0.055
    begin, end = -who.shoulder.x * 0.66, who.hip_w * 1.16
    def place(front):
        def spot(u, v):
            z = mix_share(high, low, v) + (u - 0.5) * wide
            x = mix_share(begin, end, v)
            broad = mix_share(who.chest_w * 1.10, who.hip_w * 1.24, v ** 2)
            deep = mix_share(who.depth * 1.06 + out, 0.125, v ** 3)
            return (side * x, who.lean(z) + front * deep * max(1 - min(abs(x) / broad, 1.0) ** 2.4, 0.0) ** 0.5, z)
        return spot
    for front in (1, -1):
        who.add("chest", sheet(place(front), 1, 9, 0.010), color)
    if buckle:
        at = Vector(place(1)(0.5, 0.36))
        who.add("chest", hoop(at + Vector((0, 0.010, 0)), 0.021, 0.021, 0.006, turned(x=82), 8, 4), buckle)


def boots(who, color, cuff, sides=(-1, 1), high=0.30, size=1.0, pointed=0.0, sole="0A0B0B"):
    """Boots with a turned down top."""
    f = who.ankle
    top = Vector((mix_share(f.x, who.knee.x, (high - 0.085) / (who.knee.z - 0.085)), 0.008, high))
    leg = [(top, 0.062 * size), (top.lerp(f, 0.45) + Vector((0, 0, 0)), 0.052 * size), (f + Vector((0, 0.002, 0.03)), 0.047 * size), (f + Vector((0, 0.008, -0.02)), 0.050 * size)]
    who.add_to("leg", tube(leg, 9, AHEAD), color, sides)
    foot = [(f + Vector((0, -0.070 * size, -0.046)), 0.034 * size, 0.036 * size), (f + Vector((0, -0.045 * size, -0.030)), 0.046 * size, 0.052 * size), (f + Vector((0.002, 0.045 * size, -0.036)), 0.050 * size, 0.046 * size), (f + Vector((0.006, 0.125 * size, -0.052)), 0.048 * size, 0.030 * size), (f + Vector((0.008, (0.185 + pointed) * size, -0.060 + pointed * 0.35)), 0.022 * size, 0.014 * size)]
    who.add_to("leg", tube(foot, 9), lambda band, at: sole if at.z < 0.014 else color, sides)
    fold = folds(9, 4, 0.06)
    def place(u, v):
        a = u * math.tau
        own = mix_share(0.062, 0.086, v) * size * (1 + fold(a) * v)
        return top + Vector((math.cos(a) * own, math.sin(a) * own, 0.006 - v * 0.085 * size - 0.014 * math.sin(a * 3) * v))
    who.add_to("leg", sheet(place, 12, 2, 0.010, closed=True), lambda band, at: cuff if band != BACK else color, sides)


# ------------------------------------------------------------------ Iron


def lame(center, r, start, end, thick=0.011, cols=8, rows=2, point=0.0, flare=0.0, span=(24, 156), deep=1.0):
    """One plate that lies over a shoulder or a knee from front to back. `start` and
    `end` are how far round it goes, in degrees from straight up to the outside."""
    center = Vector(center)
    def place(u, v):
        p = math.radians(mix_share(span[0], span[1], u))
        b = math.radians(mix_share(start, end, v))
        own = r * (1 + flare * v * v)
        # The lower border comes to a point in the middle.
        b += math.radians(point) * v * (1 - abs(u - 0.5) * 2)
        return center + Vector((math.sin(p) * math.sin(b) * own, math.cos(p) * own * deep, math.sin(p) * math.cos(b) * own))
    return sheet(place, cols, rows, thick, smooth=True)


def steel(color=IRON, edge=IRON_EDGE):
    """Paint for a plate: a worn border."""
    return lambda band, at: edge if band == RIM else (color if band == FRONT else "0B0E10")


def pauldron(who, sides=(-1, 1), size=1.0, layers=3, colors=(IRON, IRON_LIT), out=0.0, point=14.0, lift=0.0, first=-52.0, edge=IRON_EDGE):
    """Plates over the shoulder, the upper one on top."""
    s = who.shoulder + Vector((-0.006 + out, 0, 0.000 + lift))
    for n in range(layers):
        start = first + n * 42.0
        who.add_to("arm", lame(s + Vector((0.006 * n, 0, -0.012 * n)), (0.088 + 0.004 * (layers - n)) * size, start, start + 58.0, 0.010 * size, point=point, flare=0.10), steel(colors[n % len(colors)], edge), sides)


def bracer(who, color=IRON, lit=IRON_LIT, sides=(-1, 1), size=1.0, fin=0.0, straps=2):
    """An iron sleeve on the lower arm, wider toward the elbow."""
    e, h = who.elbow, who.hand
    a, b = e.lerp(h, 0.26) + Vector((0, -0.006, 0)), h + Vector((0, -0.010, 0.095))
    path = [(a, 0.050 * size, 0.056 * size), (a.lerp(b, 0.18), 0.045 * size, 0.050 * size), (a.lerp(b, 0.7), 0.034 * size, 0.038 * size), (b, 0.038 * size, 0.042 * size)]
    who.add_to("arm", tube(path, 8, AHEAD), lambda band, at: IRON_EDGE if band == 0 else (lit if at.x > a.x + 0.012 else color), sides)
    for n in range(straps):
        at = a.lerp(b, 0.35 + 0.35 * n)
        who.add_to("arm", hoop(at, (0.044 - 0.006 * n) * size, (0.050 - 0.007 * n) * size, 0.0075 * size, None, 10, 4), LEATHER_LIT, sides)
    if fin:
        who.add_to("arm", horn(a.lerp(b, 0.30) + Vector((0.036, -0.02, 0)) * size, a + Vector((0.062, -0.07, 0.05)) * fin, 0.020 * size, (0.012, 0, 0), 5, 3), IRON_EDGE, sides)


def knee_plate(who, color=IRON_LIT, sides=(-1, 1), size=1.0, spike=0.0):
    k = who.knee + Vector((0, 0.020, -0.012))
    def place(u, v):
        a, b = math.radians(mix_share(-78, 78, u)), math.radians(mix_share(-58, 62, v))
        r = 0.062 * size
        return k + Vector((math.sin(a) * math.cos(b) * r, math.cos(a) * math.cos(b) * r * 0.95, -math.sin(b) * r * 1.25))
    who.add_to("leg", sheet(place, 6, 4, 0.010, holes=((0, 0), (5, 0), (0, 3), (5, 3))), steel(color), sides)
    if spike:
        who.add_to("leg", horn(k + Vector((0, 0.05, 0.0)) * size, k + Vector((0.0, 0.10, 0.035)) * spike, 0.018 * size, steps=3, sides=5), IRON_EDGE, sides)


def greave(who, color=IRON, lit=IRON_LIT, sides=(-1, 1), size=1.0):
    """A plate on the shin with a ridge."""
    k, f = who.knee, who.ankle
    def place(u, v):
        a = math.radians(mix_share(-95, 95, u))
        at = (k + Vector((0, 0, -0.075))).lerp(f + Vector((0, 0.008, 0.005)), v)
        r = mix_share(0.058, 0.046, v) * size
        ridge = 1.0 + 0.24 * max(1 - abs(u - 0.5) * 5, 0.0)
        return at + Vector((math.sin(a) * r, math.cos(a) * r * ridge, 0.03 * max(1 - abs(u - 0.5) * 4, 0) * (1 - v)))
    who.add_to("leg", sheet(place, 6, 3, 0.010), lambda band, at: IRON_EDGE if band == RIM else (lit if at.x > f.x else color), sides)
