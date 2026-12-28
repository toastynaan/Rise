"""Helpers that collect faces for the model: tubes of cloth, bones and boxes.

Everything is added to one `Model`. A vertex carries its bone weights and a
face its colour, so nothing has to be painted by hand afterwards.

The character faces -Y, Z is up, and its left is +X. A left part is built
once and mirrored by passing side = -1.
"""
import math
import random

from mathutils import Matrix, Vector


class Model:
    def __init__(self):
        self.verts = []
        self.weights = []
        self.faces = []
        self.colors = []
        self.parts = []

    def add(self, verts, faces, color, weights, side=1, outward=True):
        """`color` and `weights` are one value for all, or a function of the
        face number, or of the vertex number and its place. `outward` is True
        for a normal part, False for a hollow, or a point that every face
        turns away from."""
        first = len(self.verts)
        for n, place in enumerate(verts):
            place = Vector(place)
            share = weights(n, place) if callable(weights) else weights
            self.weights.append(_named_for(_normalized(share), side))
            self.verts.append(Vector((place.x * side, place.y, place.z)))
        start = len(self.faces)
        for n, face in enumerate(faces):
            order = list(face) if side == 1 else list(reversed(face))
            self.faces.append([first + v for v in order])
            self.colors.append(color(n) if callable(color) else color)
        self.parts.append((start, len(self.faces), outward))


def _normalized(share):
    total = sum(share.values())
    return {bone: value / total for bone, value in share.items() if value > 0.001}


def _named_for(share, side):
    """Bones are written with ".S" for the side the part ends up on."""
    letter = ".L" if side == 1 else ".R"
    return {bone.replace(".S", letter): value for bone, value in share.items()}


def ring(center, across, along, rx, ry, count, phase=0.0, square=1.0):
    """Points of an oval. `square` below 1 makes it boxier."""
    points = []
    for n in range(count):
        angle = math.tau * (n + phase) / count
        c, s = math.cos(angle), math.sin(angle)
        c = math.copysign(abs(c) ** square, c)
        s = math.copysign(abs(s) ** square, s)
        points.append(Vector(center) + across * (c * rx) + along * (s * ry))
    return points


def loft(rings, cap_start=False, cap_end=False, half_steps=None):
    """Joins rings of equal size into a skin.

    `half_steps[n]` is True when ring n is turned by half a step against the
    one before. Those bands become a zigzag of triangles, as folded cloth does.
    """
    verts = [point for one in rings for point in one]
    count = len(rings[0])
    faces = []
    for level in range(len(rings) - 1):
        low, high = level * count, (level + 1) * count
        turned = 0 if half_steps is None else half_steps[level + 1] - half_steps[level]
        for n in range(count):
            m = (n + 1) % count
            if turned == 0:
                if (n + level) % 2 == 0:
                    faces += [(low + n, low + m, high + m), (low + n, high + m, high + n)]
                else:
                    faces += [(low + n, low + m, high + n), (low + m, high + m, high + n)]
            elif turned > 0:
                faces += [(low + n, low + m, high + n), (low + m, high + m, high + n)]
            else:
                faces += [(low + n, low + m, high + m), (low + n, high + m, high + n)]
    if cap_start:
        faces.append(tuple(reversed(range(count))))
    if cap_end:
        last = (len(rings) - 1) * count
        faces.append(tuple(range(last, last + count)))
    return verts, faces


def frame_of(direction, hint):
    """Two directions at right angles to `direction`. The second is near `hint`."""
    along = direction.normalized()
    second = (hint - along * hint.dot(along)).normalized()
    return second.cross(along), second


def rod(start, end, radius, waist=0.68, sides=5, ends=(1.0, 0.9), hint=Vector((0, -1, 0))):
    """A bone: thick at both ends, thin in the middle."""
    start, end = Vector(start), Vector(end)
    way = end - start
    across, along = frame_of(way, hint)
    steps = [(0.0, 0.62 * ends[0]), (0.10, ends[0]), (0.30, waist), (0.70, waist * 0.96), (0.90, ends[1]), (1.0, 0.6 * ends[1])]
    rings = [ring(start + way * t, across, along, radius * r, radius * r, sides) for t, r in steps]
    return loft(rings, True, True)


def box(center, size, turn=Matrix.Identity(3), taper=1.0):
    """A box. `taper` scales its lower end."""
    half = Vector(size) * 0.5
    verts = []
    for z in (-1, 1):
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            scale = taper if z < 0 else 1.0
            verts.append(Vector(center) + turn @ Vector((x * half.x * scale, y * half.y * scale, z * half.z)))
    faces = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return verts, faces


def spread(value, stops):
    """Blends bone weights along a line. `stops` is [(value, bone), ...]."""
    if value <= stops[0][0]:
        return {stops[0][1]: 1.0}
    for (low, a), (high, b) in zip(stops, stops[1:]):
        if value <= high:
            share = (value - low) / (high - low)
            share = share * share * (3 - 2 * share)
            return {a: 1.0 - share, b: share} if a != b else {a: 1.0}
    return {stops[-1][1]: 1.0}


def shaker(seed):
    """A small random push, the same every time for the same seed."""
    source = random.Random(seed)
    return lambda amount: Vector((source.uniform(-1, 1), source.uniform(-1, 1), source.uniform(-1, 1))) * amount
