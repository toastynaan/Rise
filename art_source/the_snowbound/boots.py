"""His boots: big, round and laced, with a thick sole."""
import math

from mathutils import Vector

import layout
from clothes import circle
from paints import rgba
from parts import along, skin, soft

X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
## From the heel to the toe: how far back, half width and height of the upper.
FOOT = [
    (0.128, 0.036, 0.080), (0.114, 0.062, 0.135), (0.072, 0.077, 0.178), (0.020, 0.081, 0.186), (-0.040, 0.081, 0.166), (-0.095, 0.085, 0.140),
    (-0.150, 0.089, 0.122), (-0.205, 0.086, 0.108), (-0.245, 0.070, 0.090), (-0.268, 0.040, 0.066),
]
SHAFT = [(0.090, 0.078, 0.088), (0.150, 0.082, 0.092), (0.205, 0.086, 0.096), (0.240, 0.090, 0.100), (0.252, 0.100, 0.110), (0.276, 0.102, 0.112), (0.286, 0.094, 0.104), (0.276, 0.080, 0.090)]
SOLE = 0.042
LACES = [(-0.118, 0.146), (-0.080, 0.168), (-0.056, 0.194), (-0.050, 0.224)]


def build(parts):
    for side in (1, -1):
        _add_upper(parts, side)
        _add_sole(parts, side)
        _add_shaft(parts, side)
        _add_laces(parts, side)


def _aside(y):
    """The toes point a little outward."""
    return layout.ANKLE.x + soft(0.02, -0.20, y) * 0.016


def _weights(_, place):
    toe = soft(-0.100, -0.165, place.y)
    return {"toe.S": toe, "foot.S": 1.0 - toe}


def _add_upper(parts, side):
    count, rings = 18, []
    for y, wide, high in FOOT:
        ring = []
        for n in range(count):
            a = math.tau * n / count
            c, s = math.cos(a), math.sin(a)
            z = SOLE * 0.6 + (high - SOLE * 0.6) * (0.35 + 0.65 * s if s > 0.0 else 0.35 * max(1.0 + s * 1.6, 0.0))
            ring.append(Vector((_aside(y) + math.copysign(abs(c) ** 0.85, c) * wide, y, z)))
        rings.append(ring)
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, lambda n, p: rgba("boot_toe" if p.y < -0.145 else "boot"), _weights, side=side)


def _add_sole(parts, side):
    count, rings = 28, []
    for z, more in ((0.000, -0.006), (0.004, 0.006), (SOLE - 0.006, 0.008), (SOLE, 0.002)):
        ring = []
        for n in range(count):
            a = math.tau * n / count
            y = -0.070 + math.cos(a) * 0.200
            wide = along(-y, [(-row[0], row[1]) for row in FOOT])[0]
            share = math.sqrt(max(1.0 - math.cos(a) ** 2, 0.0))
            edge = wide * (1.0 if 0.25 < n / count % 0.5 < 0.25 else min(share * 1.9, 1.0))
            ring.append(Vector((_aside(y) + math.copysign(edge + more, math.sin(a)), y + math.copysign(more, math.cos(a)), z)))
        rings.append(ring)
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, rgba("sole"), _weights, side=side)


def _add_shaft(parts, side):
    rings = [circle(Vector((layout.ANKLE.x + 0.004, layout.ANKLE.y + 0.008, z)), X, Y, rx, ry, 18) for z, rx, ry in SHAFT]
    verts, faces = skin(rings)
    roll = 4 * 18
    weights = lambda n, p: {"shin.S": soft(0.13, 0.25, p.z), "foot.S": 1.0 - soft(0.13, 0.25, p.z)}
    parts.add(verts, faces, lambda n, p: rgba("boot_dark" if n >= roll else "boot"), weights, side=side)


def _add_laces(parts, side):
    """Flat bows over the tongue."""
    for y, z in LACES:
        rings = []
        for n in range(9):
            share = n / 8 * 2.0 - 1.0
            middle = Vector((_aside(y) + share * 0.046, y + 0.030 * share * share, z - 0.022 * share * share + 0.004 * share))
            rings.append(circle(middle, Vector((0, 1, 0)), Vector((0, 0, 1)), 0.0085, 0.0085, 6))
        verts, faces = skin(rings, True, True)
        high = soft(0.13, 0.25, z)
        parts.add(verts, faces, rgba("lace"), {"shin.S": high, "foot.S": 1.0 - high}, side=side)
