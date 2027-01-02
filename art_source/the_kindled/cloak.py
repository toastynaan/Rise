"""The cloak: a collar, a mantle that hangs from the shoulders, and a torn robe
around the legs under it.

Both hang to below the knee as whole cloth here. What is torn away is drawn in
cloth_paint.py, and the shader cuts it out. So a hem can be as ragged as it
likes without a single extra triangle.

Angles go around the body in degrees: 0 is the front, 90 its left, 180 the back.
"""
import math

from mathutils import Vector

from parts import Parts, along, skin, soft
from stuff import mix, rgba

## Height, half width, half depth, and how far back the middle is.
MANTLE = [
    (1.560, 0.084, 0.086, 0.022), (1.530, 0.118, 0.104, 0.022), (1.495, 0.178, 0.124, 0.020), (1.445, 0.243, 0.146, 0.018),
    (1.360, 0.302, 0.166, 0.016), (1.260, 0.368, 0.182, 0.014), (1.140, 0.436, 0.198, 0.014), (1.000, 0.480, 0.214, 0.016),
    (0.800, 0.490, 0.232, 0.022), (0.420, 0.470, 0.262, 0.034),
]
MANTLE_TOP, MANTLE_LOW = 1.560, 0.420
ROBE = [(1.060, 0.150, 0.118, 0.012), (0.960, 0.184, 0.146, 0.012), (0.800, 0.206, 0.166, 0.014), (0.600, 0.222, 0.184, 0.018), (0.270, 0.230, 0.196, 0.022)]
ROBE_TOP, ROBE_LOW = 1.060, 0.270
MANTLE_COLUMNS, MANTLE_ROWS = 96, 40
ROBE_COLUMNS, ROBE_ROWS = 72, 22
## What the emblem's texture covers on each side, in meters.
EMBLEM_WIDE, EMBLEM_TOP, EMBLEM_LOW = 0.30, 1.66, 0.66

## The bones that carry the cloth, from the top down. cloak_bones.py makes them.
CHAINS = {
    "cape": (1.400, 1.120, 0.830, 0.520),
    "apron": (1.160, 0.920, 0.640),
    "wing": (1.300, 1.110, 0.900),
    "robe": (1.000, 0.700, 0.360),
}
CAPE_ANGLES = {"cape_r": -130.0, "cape_m": 180.0, "cape_l": 130.0}
## These hang from the upper arms.
WING_ANGLES = {"wing_l": 88.0, "wing_r": -88.0}
ROBE_ANGLES = {"robe_fl": 30.0, "robe_sl": 90.0, "robe_bl": 150.0, "robe_br": 210.0, "robe_sr": 270.0, "robe_fr": 330.0}


def place_on(table, z, angle):
    """A point of the cloth, without its folds."""
    wide, deep, back = along(-z, [(-row[0], *row[1:]) for row in table])
    a = math.radians(angle)
    s, c = math.sin(a), math.cos(a)
    return Vector((math.copysign(abs(s) ** 0.92, s) * wide, back - math.copysign(abs(c) ** 0.92, c) * deep, z))


def build(parts):
    _add_sheet(parts, ROBE, ROBE_TOP, ROBE_LOW, ROBE_COLUMNS, ROBE_ROWS, _robe_fold, _robe_color, _robe_weights, False)
    _add_sheet(parts, MANTLE, MANTLE_TOP, MANTLE_LOW, MANTLE_COLUMNS, MANTLE_ROWS, _mantle_fold, _mantle_color, _mantle_weights, True)
    _add_collar(parts)


def _add_sheet(parts, table, top, low, columns, rows, fold, color, weights, has_emblem):
    rings, angles = [], []
    for row in range(rows):
        # Closer together at the shoulders, where the cloth bends the most.
        share = (row / (rows - 1)) ** (1.25 if has_emblem else 1.0)
        z = top + (low - top) * share
        ring = []
        for n in range(columns):
            angle = 360.0 * n / columns
            point = place_on(table, z, angle)
            out = Vector((point.x, point.y - 0.016, 0.0)).normalized()
            ring.append(point + out * fold(angle, z))
            angles.append(angle)
        rings.append(ring)
    # The rings go down, so the faces look the wrong way.
    verts, faces = skin(rings)
    kept = [tuple(reversed(face)) for face in faces if _is_kept(face, angles, verts, has_emblem)]

    def flat(face):
        if not has_emblem:
            return [(0.0, 0.0)] * len(face)
        middle = sum(math.cos(math.radians(_near(angles[c], angles[face[0]]))) for c in face)
        return [emblem_place(verts[c], middle < 0.0) for c in face]

    def around(face):
        return [(_near(angles[c], angles[face[0]]) / 360.0, (top - verts[c].z) / (top - low)) for c in face]

    parts.add(verts, kept, lambda n, p: color(angles[n], p), lambda n, p: weights(angles[n], p), flat, around)


def _near(angle, other):
    """The last column meets the first at 360 degrees and not at 0."""
    return angle + 360.0 if other - angle > 180.0 else angle


def _is_kept(face, angles, verts, is_mantle):
    """Leaves out what is torn away for certain."""
    import cloth_paint
    hem = cloth_paint.mantle_hem if is_mantle else cloth_paint.robe_hem
    return max(verts[c].z - hem(angles[c]) for c in face) > -0.14


def emblem_place(place, is_back):
    """Seen flat from the front or the back. Half the texture is for each."""
    x = -place.x if is_back else place.x
    u = min(max(0.5 + x / (2.0 * EMBLEM_WIDE), 0.004), 0.996) * 0.5
    return (u + (0.5 if is_back else 0.0), (EMBLEM_TOP - place.z) / (EMBLEM_TOP - EMBLEM_LOW))


# ------------------------------------------------------------------- Folds


def _mantle_fold(angle, z):
    """Folds begin under the shoulders and get deeper on the way down. The chest
    stays nearly flat, so that the emblem can be read."""
    a = math.radians(angle)
    down = soft(1.44, 0.90, z)
    calm = 1.0 - 0.72 * soft(0.72, 0.95, math.cos(a)) * soft(0.80, 1.05, z)
    wave = 0.55 * math.sin(a * 13.0 + 0.6 * math.sin(z * 5.0)) + 0.45 * math.sin(a * 7.0 + 1.3 + z * 1.6)
    sharp = math.copysign(abs(wave) ** 0.7, wave)
    return sharp * 0.024 * down * calm


def _robe_fold(angle, z):
    a = math.radians(angle)
    wave = 0.6 * math.sin(a * 11.0 + 0.4) + 0.4 * math.sin(a * 5.0 + 2.0)
    return math.copysign(abs(wave) ** 0.7, wave) * 0.018 * soft(1.04, 0.70, z)


def _mantle_color(angle, place):
    import cloth_paint
    over = place.z - cloth_paint.mantle_hem(angle)
    return mix("mantle", "mantle_edge", 0.85 * soft(0.42, 0.0, over) + 0.25 * soft(0.30, 0.48, abs(place.x)))


def _robe_color(angle, place):
    return mix("robe", "robe_edge", 0.9 * soft(0.74, 0.40, place.z))


# ----------------------------------------------------------------- Weights


def _down_a_chain(name, heights, z):
    """Which bone of a chain holds a point, blended around the joints."""
    share = {}
    for n in range(len(heights) - 1):
        begins = soft(heights[n] + 0.05, heights[n] - 0.07, z)
        ends = soft(heights[n + 1] + 0.05, heights[n + 1] - 0.07, z) if n < len(heights) - 2 else 0.0
        share["%s_%d" % (name, n + 1)] = begins - ends
    return share, soft(heights[0] + 0.05, heights[0] - 0.07, z)


def _between(angle, ring):
    """The two chains next to an angle, and how near it is to each."""
    order = sorted((a % 360.0, name) for name, a in ring.items())
    for n in range(len(order)):
        low, high = order[n], order[(n + 1) % len(order)]
        gap = (high[0] - low[0]) % 360.0
        far = (angle - low[0]) % 360.0
        if far <= gap:
            share = soft(0.0, 1.0, far / gap)
            return ((low[1], 1.0 - share), (high[1], share))
    return ((order[0][1], 1.0),)


def _add(total, share, amount):
    for bone, value in share.items():
        total[bone] = total.get(bone, 0.0) + value * amount


def _mantle_weights(angle, place):
    a = math.radians(angle)
    side = abs(math.sin(a))
    arm = soft(0.52, 0.94, side) * soft(1.505, 1.400, place.z)
    shoulder = soft(0.10, 0.20, abs(place.x)) * soft(1.56, 1.47, place.z) * (1.0 - arm) * soft(1.30, 1.42, place.z)
    letter = ".L" if place.x > 0.0 else ".R"
    total = {}
    chain, hung = _down_a_chain("wing_l" if place.x > 0.0 else "wing_r", CHAINS["wing"], place.z)
    _add(total, chain, arm)
    _add(total, {"upper_arm" + letter: 1.0}, arm * (1.0 - hung))
    _add(total, {"shoulder" + letter: 1.0}, shoulder * 0.7)
    rest = 1.0 - arm - shoulder * 0.7
    if math.cos(a) > 0.0:
        chain, hung = _down_a_chain("apron", CHAINS["apron"], place.z)
        _add(total, chain, rest)
        _add(total, {"chest": 1.0 - 0.35 * soft(1.36, 1.18, place.z), "spine": 0.35 * soft(1.36, 1.18, place.z)}, rest * (1.0 - hung))
        return total
    hung = 0.0
    for name, near in _between(max(min(angle, 230.0), 130.0), CAPE_ANGLES):
        chain, hung = _down_a_chain(name, CHAINS["cape"], place.z)
        _add(total, chain, rest * near)
    _add(total, {"chest": 1.0}, rest * (1.0 - hung))
    return total


def _robe_weights(angle, place):
    total, hung = {}, 0.0
    for name, near in _between(angle, ROBE_ANGLES):
        chain, hung = _down_a_chain(name, CHAINS["robe"], place.z)
        _add(total, chain, near)
    _add(total, {"hips": 1.0}, 1.0 - hung)
    return total


# ------------------------------------------------------------------ Collar


def _add_collar(parts):
    """It stands up around the neck, higher behind, and falls open in front."""
    count, rings = 40, []
    levels = [
        (1.512, 0.132, 0.116), (1.535, 0.108, 0.104), (1.562, 0.091, 0.095), (1.590, 0.088, 0.093), (1.614, 0.093, 0.098), (1.630, 0.101, 0.106),
        (1.632, 0.096, 0.101), (1.610, 0.083, 0.088), (1.570, 0.075, 0.080), (1.520, 0.074, 0.078),
    ]
    for level, (z, rx, ry) in enumerate(levels):
        ring = []
        stands = soft(1.53, 1.63, z)
        for n in range(count):
            a = math.tau * n / count
            s, c = math.sin(a), math.cos(a)
            # One side lies over the other in front.
            dip = math.exp(-((math.degrees(math.atan2(s, c)) - 9.0) / 17.0) ** 2)
            high = -0.050 * dip * stands + 0.012 * stands * max(-c, 0.0) + 0.004 * math.sin(a * 5.0) * stands
            lap = 0.008 * stands * soft(-8.0, 10.0, math.degrees(math.atan2(s, c))) * max(c, 0.0)
            ring.append(Vector((s * (rx + lap), 0.022 - c * (ry + lap), z + high)))
        rings.append(ring)
    verts, faces = skin(rings)
    flat = lambda face: [emblem_place(verts[c], sum(verts[k].y - 0.022 for k in face) > 0.0) for c in face]
    around = lambda face: [(0.5, 0.0)] * len(face)
    color = lambda n, p: mix("mantle", "mantle_edge", 0.55 * soft(1.57, 1.64, p.z)) if n < 6 * count else mix("robe", "robe_edge", 0.0)
    weights = lambda n, p: {"neck": 0.45 * soft(1.52, 1.62, p.z), "chest": 1.0 - 0.45 * soft(1.52, 1.62, p.z)}
    parts.add(verts, faces, color, weights, flat, around)
