"""A thin silver chain that lies on the sweater, with one small pendant."""
import math

from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

import sweater
from mesh_kit import box, frame_of
from palette import rgba

LINKS = 58
LIFT = 0.007


def build(model):
    """The chain is laid onto the sweater without its sleeves."""
    skin = BVHTree.FromPolygons(*sweater.get_front())
    places = [_drop_onto(skin, _loop_point(n / LINKS)) for n in range(LINKS)]
    for n, place in enumerate(places):
        way = places[(n + 1) % LINKS] - places[n - 1]
        across, along = frame_of(way, Vector((0, -1, 0.2)))
        turn = Matrix((across, along, way.normalized())).transposed()
        if n % 2:
            turn = turn @ Matrix.Rotation(math.pi / 2, 3, "Z")
        verts, faces = box(place, (0.0075, 0.0040, 0.0165), turn)
        model.add(verts, faces, rgba("silver", 1.0 if n % 2 else 0.86), _weights)
    _add_pendant(model, min(places, key=lambda p: p.z))


def _loop_point(share):
    """A loop that sits on the collar behind and hangs down in front."""
    angle = math.tau * share
    front = max(-math.cos(angle), 0.0)
    x = math.sin(angle) * (0.094 - 0.020 * front)
    y = 0.024 + math.cos(angle) * 0.105
    z = 1.572 + 0.022 * math.cos(angle) - 0.170 * front ** 1.5
    return Vector((x, y, z))


def _drop_onto(skin, point):
    """The nearest place on the cloth, seen from outside."""
    middle = Vector((0, 0.02, min(point.z, 1.53)))
    way = (point - middle).normalized()
    hit, _, _, _ = skin.ray_cast(middle + way * 0.6, -way)
    if hit is None:
        return point
    return hit + way * LIFT


def _weights(_, place):
    hang = min(max((1.53 - place.z) / 0.12, 0.0), 1.0)
    return {"chest": 1.0 - hang, "chain": hang}


def _add_pendant(model, lowest):
    middle = lowest + Vector((0, -0.006, -0.022))
    verts = [middle + Vector(p) for p in ((0, 0, 0.018), (0.010, 0, 0), (0, -0.006, 0), (-0.010, 0, 0), (0, 0.004, 0), (0, 0, -0.024))]
    faces = [(0, 2, 1), (0, 3, 2), (0, 1, 4), (0, 4, 3), (5, 1, 2), (5, 2, 3), (5, 4, 1), (5, 3, 4)]
    model.add(verts, faces, rgba("silver"), {"pendant": 1.0})
