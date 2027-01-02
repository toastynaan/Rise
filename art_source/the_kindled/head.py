"""The head: bald, black, with ears. It has no face but the two eyes, so that
the glow is all anybody sees. Brow, nose and jaw only show from the side."""
import math

from mathutils import Vector

import layout
from parts import along, skin, soft
from stuff import rgba

CHIN = 1.632
TALL = 0.245
SEGMENTS = 28
LEVELS = 26
## Height over the chin, half width, how far it reaches ahead and back, and how
## boxy it is (1 is round).
SHAPE = [
    (0.000, 0.022, 0.080, -0.040, 1.00), (0.008, 0.037, 0.090, -0.026, 0.95), (0.030, 0.052, 0.095, -0.002, 0.90),
    (0.058, 0.061, 0.096, 0.036, 0.88), (0.085, 0.066, 0.097, 0.068, 0.90), (0.115, 0.070, 0.096, 0.088, 0.92),
    (0.145, 0.073, 0.096, 0.097, 0.94), (0.175, 0.073, 0.092, 0.098, 0.96), (0.205, 0.064, 0.076, 0.086, 1.00),
    (0.228, 0.045, 0.049, 0.060, 1.00), (0.241, 0.021, 0.017, 0.028, 1.00), (0.245, 0.006, 0.000, 0.010, 1.00),
]
EYE_HEIGHT = 0.128


def build(parts):
    _add_skull(parts)
    _add_neck(parts)
    for side in (1, -1):
        _add_ear(parts, side)


def build_eyes(parts):
    for side in (1, -1):
        _add_eye(parts, side)


def _face(x, height):
    """How far ahead the surface of the face is at a place."""
    wide, ahead, back, square = along(height, SHAPE)
    middle, deep = (back - ahead) * 0.5, (back + ahead) * 0.5
    share = min(abs(x) / wide, 0.999)
    y = middle - deep * (1.0 - share ** (2.0 / square)) ** (square / 2.0)
    return y - _nose(x, height) + _socket(x, height)


def _nose(x, height):
    down = soft(0.140, 0.090, height) if height > 0.090 else soft(0.070, 0.086, height)
    return 0.021 * down * math.exp(-(x / (0.008 + 0.006 * down)) ** 2)


def _socket(x, height):
    return 0.008 * math.exp(-((abs(x) - 0.030) / 0.017) ** 2 - ((height - EYE_HEIGHT) / 0.014) ** 2)


def _add_skull(parts):
    rings = []
    for level in range(LEVELS):
        height = TALL * (1.0 - math.cos(math.pi * level / (LEVELS - 1))) * 0.5
        wide, ahead, back, square = along(height, SHAPE)
        middle, deep = (back - ahead) * 0.5, (back + ahead) * 0.5
        ring = []
        for n in range(SEGMENTS):
            angle = math.tau * n / SEGMENTS
            c, s = math.cos(angle), math.sin(angle)
            x = math.copysign(abs(c) ** square, c) * wide
            y = middle + math.copysign(abs(s) ** square, s) * deep
            if s < 0.0:
                y = _face(x, height)
            ring.append(Vector((x, y + layout.HEAD.y, CHIN + height)))
        rings.append(ring)
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, rgba("skin"), {"head": 1.0})


def _add_neck(parts):
    rings = []
    for z, radius, back in ((1.47, 0.066, 0.030), (1.53, 0.055, 0.027), (1.60, 0.050, 0.024), (1.66, 0.052, 0.022), (1.72, 0.050, 0.022)):
        rings.append([Vector((math.cos(a) * radius, back + math.sin(a) * radius * 1.05, z)) for a in (math.tau * n / 16 for n in range(16))])
    verts, faces = skin(rings)
    parts.add(verts, faces, rgba("skin"), lambda n, p: {"neck": 1.0 - soft(1.60, 1.69, p.z), "head": soft(1.60, 1.69, p.z)})


def _add_ear(parts, side):
    """A flat shell with a rolled rim. It stands off the head in the middle and
    lies on it above and below, so that it is round from the front too."""
    middle = Vector((0.071, layout.HEAD.y + 0.006, CHIN + 0.112))
    out = Vector((0.90, 0.42, 0.0)).normalized()
    ahead = Vector((0.30, -0.95, 0.0)).normalized()
    rings = []
    for share, depth in ((1.00, -0.012), (1.06, 0.004), (1.00, 0.012), (0.74, 0.008), (0.40, 0.000), (0.10, -0.002)):
        ring = []
        for n in range(14):
            angle = math.tau * n / 14
            c, s = math.cos(angle), math.sin(angle)
            # Wide at the top, narrow at the lobe.
            wide = 0.0175 + 0.005 * s
            stands = (depth + (1.0 - c) * 0.008) * (1.0 - 0.80 * (s * share) ** 2) + 0.004 * s * share - 0.004 * (s * share) ** 2
            ring.append(middle + ahead * (c * wide * share + 0.004 * s) + Vector((0, 0, s * 0.031 * share)) + out * stands)
        rings.append(ring)
    verts, faces = skin([list(reversed(ring)) for ring in rings], False, True)
    parts.add(verts, faces, rgba("skin"), {"head": 1.0}, side=side)


def _add_eye(parts, side):
    """A narrow almond that lies on the face, a little higher outside."""
    verts, count = [], 16
    for n in range(count):
        angle = math.tau * n / count
        c, s = math.cos(angle), math.sin(angle)
        x = 0.0310 + 0.0160 * c
        height = EYE_HEIGHT + 0.0062 * s * (1.0 - 0.45 * c * c) + c * 0.0022
        verts.append(Vector((x, _face(x, height) + layout.HEAD.y - 0.0022, CHIN + height)))
    verts.append(sum(verts, Vector()) / count + Vector((0, -0.0016, 0)))
    faces = [(n, (n + 1) % count, count) for n in range(count)]
    parts.add(verts, faces, (1.0, 1.0, 1.0, 1.0), {"head": 1.0}, side=side)
