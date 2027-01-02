"""The snowboard. It is drawn lying on the ground with its nose ahead (-Y), and
hangs on one bone of its own, "board", in the middle of the ground. In the game
SnowboundBoard moves that bone: onto his back, into his hand or under his feet.

The same picture is on both sides. See board_paint.py.
"""
import math

from mathutils import Vector

from clothes import circle
from paints import rgba
from parts import skin, soft

LENGTH, WAIST, TIP, THICK = 1.56, 0.132, 0.156, 0.014
LIFT, GROUND = 0.085, 0.010
ROWS, COLUMNS = 56, 10
## Where the feet stand, along the board.
BINDINGS = (-0.27, 0.27)
WEIGHT = {"board": 1.0}


def half_width(y):
    """Half the width of the board at a place along it, with round ends."""
    half = LENGTH * 0.5
    side = WAIST + (TIP - WAIST) * soft(0.10, 0.58, abs(y))
    over = (abs(y) - (half - TIP * 1.05)) / (TIP * 1.05)
    return side * math.sqrt(max(1.0 - max(over, 0.0) ** 2, 0.0))


def height(y):
    """Nose and tail bend up."""
    return GROUND + LIFT * max((abs(y) - 0.50) / (LENGTH * 0.5 - 0.50), 0.0) ** 1.8


def build(parts):
    _add_deck(parts, True)
    _add_deck(parts, False)
    _add_rim(parts)
    for y in BINDINGS:
        _add_binding(parts, y)


def _rows():
    # Close together at the round ends.
    return [-math.cos(math.pi * n / (ROWS - 1)) * LENGTH * 0.5 for n in range(ROWS)]


def _add_deck(parts, is_top):
    verts, flat = [], []
    for y in _rows():
        wide = half_width(y)
        for n in range(COLUMNS):
            share = n / (COLUMNS - 1) * 2.0 - 1.0
            x = wide * share
            verts.append(Vector((x, y, height(y) + (THICK if is_top else 0.0))))
            flat.append((0.5 + x / (2.0 * TIP), y / LENGTH + 0.5))
    faces = []
    for row in range(ROWS - 1):
        for n in range(COLUMNS - 1):
            a = row * COLUMNS + n
            face = (a, a + 1, a + COLUMNS + 1, a + COLUMNS)
            faces.append(face if is_top else tuple(reversed(face)))
    parts.add(verts, faces, rgba("board"), WEIGHT, lambda face: [flat[c] for c in face])


def _add_rim(parts):
    """The steel edge, a hair wider than the board."""
    rows = _rows()
    outline = [(half_width(y), y) for y in rows] + [(-half_width(y), y) for y in reversed(rows[1:-1])]
    rings = []
    for z, more in ((-0.001, 0.0), (0.001, 0.004), (THICK - 0.001, 0.004), (THICK + 0.001, 0.0)):
        rings.append([Vector((x + math.copysign(more, x) * (abs(x) > 0.001), y, height(y) + z)) for x, y in outline])
    verts, faces = skin(rings)
    parts.add(verts, faces, rgba("board_edge"), WEIGHT)


def _add_binding(parts, y):
    top = height(y) + THICK
    rings = [circle(Vector((0, y, z)), Vector((1, 0, 0)), Vector((0, 1, 0)), rx, ry, 20) for z, rx, ry in ((top, 0.120, 0.078), (top + 0.012, 0.118, 0.076), (top + 0.014, 0.100, 0.060))]
    verts, faces = skin(rings, False, True)
    parts.add(verts, faces, rgba("strap"), WEIGHT)
    for shift, high in ((-0.034, 0.066), (0.040, 0.082)):
        _add_strap(parts, y + shift, top, high)


def _add_strap(parts, y, top, high):
    """A band that arches over where the boot goes."""
    rings = []
    for n in range(13):
        a = math.pi * n / 12
        middle = Vector((-math.cos(a) * 0.104, y, top + math.sin(a) ** 0.7 * high))
        out = Vector((-math.cos(a), 0.0, math.sin(a) * 1.3)).normalized()
        rings.append(circle(middle, Vector((0, 1, 0)), out, 0.019, 0.006, 8))
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, lambda n, p: rgba("buckle" if 48 <= n < 64 else "strap"), WEIGHT)
