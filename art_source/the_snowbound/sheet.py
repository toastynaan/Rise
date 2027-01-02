"""The sheet: one piece of cloth over his head, shoulders and arms.

It hangs to the shins as whole cloth here. What is torn away is drawn in
sheet_paint.py, and the shader cuts it out. So a hem can be as ragged as it
likes without a single extra triangle. On both sides a long slit lets the
arms out.

Angles go around the body in degrees: 0 is the front, 90 its left, 180 the back.
"""
import math

from mathutils import Vector

import paints
import sheet_paint
from parts import along, skin, soft

## Height, half width, half depth, and how far back the middle is.
SHAPE = [
    (1.962, 0.020, 0.021, 0.014), (1.956, 0.042, 0.044, 0.014), (1.940, 0.069, 0.072, 0.014), (1.915, 0.094, 0.098, 0.014), (1.880, 0.114, 0.119, 0.014),
    (1.835, 0.129, 0.134, 0.014), (1.780, 0.139, 0.143, 0.014), (1.720, 0.147, 0.148, 0.015), (1.660, 0.158, 0.151, 0.016), (1.600, 0.178, 0.154, 0.018),
    (1.540, 0.210, 0.158, 0.020), (1.480, 0.250, 0.164, 0.020), (1.420, 0.300, 0.174, 0.018), (1.340, 0.358, 0.186, 0.016), (1.240, 0.424, 0.200, 0.014),
    (1.120, 0.458, 0.212, 0.014), (0.980, 0.480, 0.228, 0.018), (0.800, 0.492, 0.248, 0.024), (0.400, 0.480, 0.276, 0.036),
]
TOP, LOW = 1.962, 0.400
COLUMNS, ROWS = 96, 54
EYE_HEIGHT, EYE_ASIDE, EYE_WIDE, EYE_HIGH = 1.800, 0.043, 0.0185, 0.048

## The bones that carry the cloth, from the top down. sheet_bones.py makes them.
CHAINS = {
    "cape": (1.400, 1.120, 0.830, 0.500),
    "apron": (1.180, 0.930, 0.640),
    "wing": (1.205, 1.000, 0.780, 0.520),
}
CAPE_ANGLES = {"cape_r": -132.0, "cape_m": 180.0, "cape_l": 132.0}
APRON_ANGLES = {"apron_r": -30.0, "apron_l": 30.0}
## These hang from the upper arms.
WING_ANGLES = {"wing_l": 88.0, "wing_r": -88.0}


def place_on(z, angle):
    """A point of the cloth, without its folds."""
    wide, deep, back = along(-z, [(-row[0], *row[1:]) for row in SHAPE])
    a = math.radians(angle)
    s, c = math.sin(a), math.cos(a)
    return Vector((math.copysign(abs(s) ** 0.94, s) * wide, back - math.copysign(abs(c) ** 0.94, c) * deep, z))


def build(parts):
    rings, angles = [], []
    for row in range(ROWS):
        z = _height_of(row)
        ring = []
        for n in range(COLUMNS):
            angle = 360.0 * n / COLUMNS
            point = place_on(z, angle)
            out = Vector((point.x, point.y - 0.016, 0.0)).normalized()
            ring.append(point + out * _fold(angle, z))
            angles.append(angle)
        rings.append(ring)
    # The rings go down, so the faces look the wrong way.
    verts, faces = skin(rings, close_start=True)
    angles.append(0.0)
    kept = [tuple(reversed(face)) for face in faces if _is_kept(face, angles, verts)]

    def around(face):
        first = angles[face[0]]
        return [(_near(angles[c], first) / 360.0, (TOP - verts[c].z) / (TOP - LOW)) for c in face]

    parts.add(verts, kept, lambda n, p: paints.sheet_tone(p.z), lambda n, p: _weights(angles[n], p), None, around)


def build_eyes(parts):
    """Two tall ovals that lie on the sheet. UV runs over each of them, so that
    the shader can close them for a blink."""
    for side in (1, -1):
        verts, flat, count = [], [], 20
        for share in (1.0, 0.5):
            for n in range(count):
                a = math.tau * n / count
                x, z = math.cos(a) * share, math.sin(a) * share
                verts.append(_on_face(EYE_ASIDE + x * EYE_WIDE * (1.0 - 0.10 * z), EYE_HEIGHT + z * EYE_HIGH))
                flat.append((x * 0.5 + 0.5, 0.5 - z * 0.5))
        verts.append(_on_face(EYE_ASIDE, EYE_HEIGHT))
        flat.append((0.5, 0.5))
        faces = [(n, (n + 1) % count, count + (n + 1) % count, count + n) for n in range(count)]
        faces += [(count + n, count + (n + 1) % count, 2 * count) for n in range(count)]
        parts.add(verts, faces, (0.0, 0.0, 0.0, 1.0), {"head": 1.0}, lambda face: [flat[c] for c in face], side=side)


def _on_face(x, z):
    """A place on the front of the sheet, a hair before it."""
    wide, deep, back = along(-z, [(-row[0], *row[1:]) for row in SHAPE])
    share = min((abs(x) / wide) ** (1.0 / 0.94), 1.0)
    y = back - deep * math.sqrt(1.0 - share * share) ** 0.94
    return Vector((x, y - 0.0035, z))


def _height_of(row):
    """Close together on the dome, where the cloth bends the most."""
    share = row / (ROWS - 1)
    return TOP + (LOW - TOP) * (0.45 * share ** 2.2 + 0.55 * share ** 1.15)


def _near(angle, other):
    """The last column meets the first at 360 degrees and not at 0."""
    return angle + 360.0 if other - angle > 180.0 else angle


def _is_kept(face, angles, verts):
    """Leaves out what is torn away for certain."""
    return max(verts[c].z - sheet_paint.hem(angles[c]) for c in face) > -0.18


def _fold(angle, z):
    """Folds begin under the shoulders and get deeper on the way down. The head
    is smooth."""
    a = math.radians(angle)
    down = soft(1.50, 0.85, z)
    wave = 0.55 * math.sin(a * 11.0 + 0.7 * math.sin(z * 4.0)) + 0.45 * math.sin(a * 6.0 + 1.1 + z * 1.4)
    return math.copysign(abs(wave) ** 0.75, wave) * 0.028 * down


# ----------------------------------------------------------------- Weights


def _down_a_chain(name, heights, z):
    """Which bone of a chain holds a point, blended around the joints."""
    share = {}
    for n in range(len(heights) - 1):
        begins = soft(heights[n] + 0.05, heights[n] - 0.07, z)
        ends = soft(heights[n + 1] + 0.05, heights[n + 1] - 0.07, z) if n < len(heights) - 2 else 0.0
        share["%s_%d" % (name, n + 1)] = begins - ends
    return share, soft(heights[0] + 0.05, heights[0] - 0.07, z)


def _add(total, share, amount):
    for bone, value in share.items():
        total[bone] = total.get(bone, 0.0) + value * amount


def _between(angle, ring):
    """The two chains next to an angle, and how near it is to each. Beyond the
    first and the last it is that one alone."""
    order = sorted((a, name) for name, a in ring.items())
    if angle <= order[0][0]:
        return ((order[0][1], 1.0),)
    for (low, a), (high, b) in zip(order, order[1:]):
        if angle <= high:
            share = soft(0.0, 1.0, (angle - low) / (high - low))
            return ((a, 1.0 - share), (b, share))
    return ((order[-1][1], 1.0),)


def _weights(angle, place):
    z = place.z
    on_head = soft(1.545, 1.685, z)
    if on_head >= 1.0:
        return {"head": 1.0}
    total = {"head": on_head, "neck": (1.0 - on_head) * 0.5 * soft(1.46, 1.58, z)}
    left = 1.0 - sum(total.values())
    a = math.radians(angle)
    side = abs(math.sin(a))
    arm = soft(0.56, 0.95, side) * soft(1.505, 1.390, z)
    shoulder = soft(0.10, 0.22, abs(place.x)) * soft(1.58, 1.47, z) * (1.0 - arm) * soft(1.28, 1.40, z)
    letter = ".L" if place.x > 0.0 else ".R"
    chain, hung = _down_a_chain("wing_l" if place.x > 0.0 else "wing_r", CHAINS["wing"], z)
    _add(total, chain, arm * left)
    _add(total, {"upper_arm" + letter: 1.0}, arm * (1.0 - hung) * left)
    _add(total, {"shoulder" + letter: 1.0}, shoulder * 0.7 * left)
    rest = (1.0 - arm - shoulder * 0.7) * left
    is_front = math.cos(a) > 0.0
    heights = CHAINS["apron" if is_front else "cape"]
    if is_front:
        near = _between(angle if angle <= 180.0 else angle - 360.0, APRON_ANGLES)
    else:
        near = _between(angle, {name: one % 360.0 for name, one in CAPE_ANGLES.items()})
    hung = 0.0
    for name, share in near:
        chain, hung = _down_a_chain(name, heights, z)
        _add(total, chain, rest * share)
    low = 0.35 * soft(1.36, 1.18, z) if is_front else 0.0
    _add(total, {"chest": 1.0 - low, "spine": low}, rest * (1.0 - hung))
    return total
