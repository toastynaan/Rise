"""Loose brown cargo trousers, gathered at the ankle."""
import math

from mathutils import Matrix, Vector

import layout
from mesh_kit import box, loft, ring, shaker, spread
from palette import rgba

X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))

SEAT = [(1.075, 0.140, 0.106), (1.020, 0.152, 0.115), (0.955, 0.167, 0.127), (0.895, 0.176, 0.134), (0.845, 0.160, 0.118), (0.815, 0.095, 0.070)]
## The leg: height, half width, half depth, and how far it sags.
LEG = [
    (0.965, 0.074, 0.106, 0.000), (0.880, 0.096, 0.124, 0.000), (0.770, 0.103, 0.122, 0.000), (0.660, 0.094, 0.110, 0.004),
    (0.585, 0.106, 0.118, 0.012), (0.525, 0.090, 0.098, 0.000), (0.450, 0.114, 0.124, 0.016), (0.385, 0.096, 0.102, 0.000),
    (0.325, 0.122, 0.128, 0.018), (0.264, 0.060, 0.062, 0.000),
]
SEGMENTS = 8
CUFF = [(0.280, 0.056), (0.272, 0.060), (0.228, 0.054), (0.226, 0.045), (0.268, 0.042)]


def build(model):
    _add_seat(model)
    for side in (1, -1):
        _add_leg(model, side)
        _add_cuff(model, side)
        _add_pocket(model, side)


def _seat_weights(_, place):
    """The lower seat follows the legs a little, so a raised knee does not
    push through it."""
    low = min(max((0.985 - place.z) / 0.13, 0.0), 1.0) * 0.55
    out = min(max((abs(place.x) - 0.01) / 0.09, 0.0), 1.0)
    bone = "thigh.L" if place.x > 0 else "thigh.R"
    return {"hips": 1.0 - low * out, bone: low * out}


def _add_seat(model):
    shake = shaker(41)
    rings = []
    for level, (z, rx, ry) in enumerate(SEAT):
        points = ring((0, 0.008, z), X, Y, rx, ry, 14, 0.5 * (level % 2), 0.88)
        rings.append([p + shake(0.005 if 0 < level < 5 else 0.0) for p in points])
    verts, faces = loft(rings, cap_end=True, half_steps=[level % 2 for level in range(len(SEAT))])
    model.add(verts, faces, rgba("trousers"), _seat_weights)


def _leg_middle(z):
    if z >= layout.KNEE.z:
        return layout.KNEE.lerp(layout.THIGH, (z - layout.KNEE.z) / (layout.THIGH.z - layout.KNEE.z))
    return layout.ANKLE.lerp(layout.KNEE, (z - layout.ANKLE.z) / (layout.KNEE.z - layout.ANKLE.z))


def _leg_weights(z):
    knee = layout.KNEE.z
    return spread(-z, [(-0.99, "hips"), (-0.86, "thigh.S"), (-knee - 0.075, "thigh.S"), (-knee + 0.075, "shin.S")])


def _add_leg(model, side):
    shake = shaker(57 + side * 3)
    rings, steps = [], []
    for level, (z, rx, ry, sag) in enumerate(LEG):
        middle = _leg_middle(z) + Vector((0.008 if z < 0.92 else 0.0, 0.004, 0))
        step = level % 2
        points = ring(middle, X, Y, rx, ry, SEGMENTS, 0.5 * step)
        loose = 0.0 if level in (0, len(LEG) - 1) else 0.007
        tilt = shake(1.0)
        for point in points:
            point += shake(loose)
            away = point - middle
            # Each fold leans its own way, and hangs lowest in front.
            point.z += (away.x * tilt.x + away.y * tilt.y) * (0.22 if 2 < level < 9 else 0.0)
            point.z -= sag * (1.3 if away.y < 0 else 0.7)
        rings.append(points)
        steps.append(step)
    verts, faces = loft(rings, half_steps=steps)
    model.add(verts, faces, rgba("trousers"), lambda n, p: _leg_weights(LEG[n // SEGMENTS][0]), side)


def _add_cuff(model, side):
    rings = [ring(_leg_middle(z) + Vector((0.006, 0.004, 0)), X, Y, r, r * 1.04, 10) for z, r in CUFF]
    verts, faces = loft(rings)
    model.add(verts, faces, lambda n: rgba("trousers_dark", 1.0 if n < 40 else 0.4), {"shin.S": 1.0}, side)


def _add_pocket(model, side):
    """A box on the outside of the thigh with a flap. It hangs on its own bone."""
    middle = _leg_middle(0.715)
    turn = Matrix.Rotation(-0.10, 3, "Y") @ Matrix.Rotation(0.10, 3, "X")
    place = Vector((middle.x + 0.108, middle.y + 0.004, 0.712))
    verts, faces = box(place, (0.036, 0.126, 0.160), turn, 0.92)
    model.add(verts, faces, rgba("trousers", 0.96), {"pocket.S": 1.0}, side)
    verts, faces = box(place + turn @ Vector((0.003, 0, 0.064)), (0.046, 0.140, 0.052), turn, 1.06)
    model.add(verts, faces, rgba("trousers", 1.08), {"pocket.S": 1.0}, side)
    verts, faces = box(place + turn @ Vector((0.006, 0, 0.034)), (0.042, 0.134, 0.006), turn)
    model.add(verts, faces, rgba("trousers_dark", 0.8), {"pocket.S": 1.0}, side)
