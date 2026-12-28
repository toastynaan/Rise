"""Chunky white high-tops: sole, upper, tongue and laces."""
import math

from mathutils import Matrix, Vector

import layout
from mesh_kit import box, loft
from palette import rgba

## The outline of the left sole seen from above: outer side first, heel at
## the back. x is across the foot and y runs from the heel (+) to the toe (-).
OUTLINE = [
    (0.006, 0.086), (0.036, 0.074), (0.047, 0.034), (0.045, -0.030), (0.051, -0.095), (0.054, -0.148),
    (0.043, -0.196), (0.014, -0.222), (-0.022, -0.214), (-0.044, -0.170), (-0.047, -0.105), (-0.038, -0.030), (-0.041, 0.034), (-0.028, 0.074),
]
COUNT = len(OUTLINE)
SOLE_HEIGHT = 0.042
## Each ring of the upper: how far it has gone from the sole's outline to the
## ankle, its height at the heel, and its height at the toe.
UPPER = [(0.0, 0.040, 0.040), (-0.015, 0.060, 0.058), (0.10, 0.088, 0.080), (0.38, 0.118, 0.104), (0.72, 0.146, 0.136), (0.98, 0.170, 0.156)]


def build(model):
    for side in (1, -1):
        _add_sole(model, side)
        _add_upper(model, side)
        _add_tongue(model, side)
        _add_laces(model, side)


def _place(x, y, z):
    return Vector((layout.ANKLE.x + x, layout.ANKLE.y + y, z))


def _bend(_, place):
    """The toe end follows the toes."""
    share = min(max((layout.BALL.y + 0.02 - place.y) / 0.05, 0.0), 1.0)
    return {"foot.S": 1.0 - share, "toe.S": share}


def _add_sole(model, side):
    def level(z, scale, lift):
        points = []
        for x, y in OUTLINE:
            # The toe and the heel curl up, and the arch does not touch.
            toe = max(-(y + 0.150) / 0.07, 0.0) * 0.016 + max((y - 0.050) / 0.036, 0.0) * 0.007
            arch = max(1.0 - abs(y + 0.028) / 0.030, 0.0) * 0.014
            points.append(_place(x * scale, (y + 0.06) * scale - 0.06, z + (toe + arch) * lift))
        return points

    rings = [level(0.0, 0.93, 1.0), level(0.009, 0.99, 1.0), level(0.014, 1.0, 0.8), level(SOLE_HEIGHT - 0.006, 1.035, 0.45), level(SOLE_HEIGHT, 1.0, 0.4)]
    verts, faces = loft(rings, True, True)
    band = COUNT * 2
    model.add(verts, faces, lambda n: rgba("outsole") if n < band or n == len(faces) - 2 else rgba("sole"), _bend, side)


def _add_upper(model, side):
    rings = []
    for share, heel, toe in UPPER:
        points = []
        for n, (x, y) in enumerate(OUTLINE):
            angle = math.atan2(y - 0.01, x)
            ankle = (math.cos(angle) * 0.043, 0.012 + math.sin(angle) * 0.054)
            front = min(max((0.03 - y) / 0.20, 0.0), 1.0)
            wide = 0.965 if share <= 0.0 else 0.95
            points.append(_place(x * wide + (ankle[0] - x * wide) * share, (y + 0.06) * 0.965 - 0.06 + (ankle[1] - y) * share, heel + (toe - heel) * front))
        rings.append(points)
    # The collar dips at the ankle bones and has a thick edge.
    top = rings[-1]
    for n, point in enumerate(top):
        point.z -= 0.012 * abs(math.cos(math.atan2(OUTLINE[n][1] - 0.01, OUTLINE[n][0])))
    middle = sum(top, Vector()) / COUNT
    rings.append([middle + (p - middle) * 0.80 + Vector((0, 0, 0.002)) for p in top])
    rings.append([middle + (p - middle) * 0.76 - Vector((0, 0, 0.035)) for p in top])
    verts, faces = loft(rings, False, True)

    def color(n):
        level = n // (COUNT * 2)
        if level >= 6:
            return rgba("sneaker_seam", 0.45)
        if level == 5:
            return rgba("sneaker_seam")
        spot = (n % (COUNT * 2)) // 2
        is_toe_cap = level <= 1 and 5 <= spot <= 9
        is_heel = spot in (0, 13, 12, 1) and level >= 1
        return rgba("sneaker", 0.93 if is_heel else 1.0 if not is_toe_cap else 0.97)

    model.add(verts, faces, color, _bend, side)


def _add_tongue(model, side):
    tilt = Matrix.Rotation(0.42, 3, "X")
    verts, faces = box(_place(0.002, -0.052, 0.166), (0.056, 0.016, 0.078), tilt, 1.08)
    model.add(verts, faces, rgba("sneaker", 0.96), {"foot.S": 1.0}, side)
    verts, faces = box(_place(0.002, -0.0635, 0.176), (0.032, 0.006, 0.026), tilt)
    model.add(verts, faces, rgba("sneaker_seam"), {"foot.S": 1.0}, side)


def _add_laces(model, side):
    for n in range(4):
        share = n / 3.0
        y, z = -0.132 + share * 0.062, 0.094 + share * 0.045
        for lean in (0.24, -0.24):
            turn = Matrix.Rotation(lean, 3, "Z") @ Matrix.Rotation(0.62, 3, "X")
            verts, faces = box(_place(0.003, y, z), (0.060 - share * 0.006, 0.009, 0.008), turn)
            model.add(verts, faces, rgba("sneaker_seam", 1.06), {"foot.S": 1.0}, side)
    # The bow.
    for lean, x in ((0.55, 0.026), (-0.55, -0.022)):
        turn = Matrix.Rotation(lean, 3, "Y") @ Matrix.Rotation(0.5, 3, "X")
        verts, faces = box(_place(x, -0.082, 0.146), (0.040, 0.012, 0.006), turn)
        model.add(verts, faces, rgba("sneaker", 0.95), {"foot.S": 1.0}, side)
