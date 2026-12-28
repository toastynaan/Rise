"""The oversized black crewneck and the white shirt under it.

Cloth is made of rings turned by half a step against each other. That gives
the big flat triangles of the concept, and they fold the way sleeves do.
"""
import math

from mathutils import Vector

import layout
from mesh_kit import Model, frame_of, loft, ring, shaker, spread
from palette import rgba

X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
SEGMENTS = 14

## The body: height, half width, half depth, how far back its middle is, and
## how much its corners are shaken.
BODY = [
    (1.042, 0.165, 0.126, 0.008, 0.000),
    (1.030, 0.194, 0.152, 0.008, 0.005),
    (1.072, 0.216, 0.170, 0.008, 0.008),
    (1.160, 0.203, 0.152, 0.008, 0.009),
    (1.262, 0.210, 0.150, 0.011, 0.009),
    (1.365, 0.219, 0.150, 0.014, 0.007),
    (1.448, 0.214, 0.136, 0.018, 0.003),
    (1.508, 0.170, 0.116, 0.022, 0.002),
    (1.545, 0.106, 0.097, 0.024, 0.000),
    (1.560, 0.080, 0.084, 0.024, 0.000),
]
## The sleeve: how far along the arm in meters, half width, and how far it
## sags. Wide rings hang over narrow ones.
SLEEVE = [
    (-0.045, 0.030, 0.000), (0.012, 0.084, 0.000), (0.100, 0.102, 0.005), (0.190, 0.094, 0.004),
    (0.248, 0.110, 0.014), (0.296, 0.084, 0.002), (0.362, 0.113, 0.018), (0.408, 0.088, 0.004),
    (0.446, 0.106, 0.016), (0.470, 0.054, 0.000),
]
SLEEVE_SEGMENTS = 8
CUFF = [(0.462, 0.051), (0.468, 0.054), (0.506, 0.049), (0.508, 0.041), (0.466, 0.038)]


def build(model):
    _add_shirt(model)
    _add_body(model)
    _add_hem(model)
    _add_collar(model)
    for side in (1, -1):
        _add_sleeve(model, side)
        _add_cuff(model, side)


def get_front():
    """The body and the collar as plain points and faces, for the necklace."""
    alone = Model()
    _add_body(alone)
    _add_collar(alone)
    return alone.verts, alone.faces


def body_weights(_, place):
    """From the hips up to the chest, and out to the shoulders."""
    share = spread(place.z, [(1.02, "hips"), (1.135, "spine"), (1.31, "chest"), (1.52, "chest"), (1.58, "neck")])
    out = min(max((abs(place.x) - 0.105) / 0.11, 0.0), 1.0) * min(max((place.z - 1.36) / 0.09, 0.0), 1.0) * 0.72
    if out > 0.0:
        bone = "shoulder.L" if place.x > 0 else "shoulder.R"
        share = {name: value * (1.0 - out) for name, value in share.items()}
        share[bone] = out
    return share


def _add_body(model):
    shake = shaker(11)
    rings, steps = [], []
    for level, (z, rx, ry, back, loose) in enumerate(BODY):
        step = level % 2
        points = ring((0, back, z), X, Y, rx, ry, SEGMENTS, 0.5 * step, 0.86)
        for n, point in enumerate(points):
            push = shake(loose)
            # The chest hangs from the shoulders, so the front falls in a
            # little below it. The back is rounder.
            if 1.08 < z < 1.34 and point.y < 0:
                point.y += 0.010
            if 1.05 < z < 1.42:
                # Long folds that run from the armpits to the middle of the hem.
                fold = math.sin(abs(point.x) * 26.0 + z * 21.0) * 0.007
                point += Vector((point.x, point.y, 0)).normalized() * fold
            point += Vector((push.x, push.y, push.z * 1.6))
        rings.append(points)
        steps.append(step)
    for point in rings[-1]:
        point.z += (point.y - 0.024) * 0.30
    for point in rings[-2]:
        point.z += (point.y - 0.024) * 0.16
    verts, faces = loft(rings, half_steps=steps)
    model.add(verts, faces, rgba("sweater"), body_weights)


def _add_hem(model):
    levels = [(1.046, 0.168, 0.129), (1.039, 0.172, 0.132), (0.986, 0.166, 0.127), (0.984, 0.157, 0.119), (1.039, 0.154, 0.116)]
    rings = [ring((0, 0.008, z), X, Y, rx, ry, 18, 0, 0.88) for z, rx, ry in levels]
    verts, faces = loft(rings)
    model.add(verts, faces, lambda n: rgba("sweater_rib" if n < 108 else "sweater_inside"), _hem_weights)


def _hem_weights(_, place):
    return {"hem_front": 0.55, "hips": 0.45} if place.y < -0.05 else {"hem_back": 0.55, "hips": 0.45} if place.y > 0.06 else {"hips": 1.0}


def _add_collar(model):
    """A plain ribbed band. This is a crewneck: no hood and no strings."""
    levels = [(1.546, 0.090, 0.091), (1.569, 0.085, 0.088), (1.586, 0.074, 0.077), (1.582, 0.064, 0.068), (1.534, 0.061, 0.064)]
    rings = []
    for z, rx, ry in levels:
        points = ring((0, 0.024, z), X, Y, rx, ry, 14)
        for point in points:
            point.z += (point.y - 0.024) * 0.34
        rings.append(points)
    verts, faces = loft(rings)
    model.add(verts, faces, lambda n: rgba("sweater_rib" if n < 84 else "sweater_inside"), {"chest": 0.75, "neck": 0.25})


def _arm_place(distance):
    """A point on the arm and the way the arm runs there, softened at the elbow."""
    upper = (layout.ELBOW - layout.SHOULDER)
    lower = (layout.WRIST - layout.ELBOW)
    if distance <= upper.length:
        place = layout.SHOULDER + upper.normalized() * distance
    else:
        place = layout.ELBOW + lower.normalized() * (distance - upper.length)
    share = min(max((distance - upper.length + 0.05) / 0.10, 0.0), 1.0)
    return place, upper.normalized().lerp(lower.normalized(), share).normalized()


def _sleeve_weights(distance):
    elbow = (layout.ELBOW - layout.SHOULDER).length
    return spread(distance, [(-0.05, "shoulder.S"), (0.06, "upper_arm.S"), (elbow - 0.055, "upper_arm.S"), (elbow + 0.055, "forearm.S")])


def _add_sleeve(model, side):
    shake = shaker(23 + side)
    rings, steps, distances = [], [], []
    for level, (distance, radius, sag) in enumerate(SLEEVE):
        place, way = _arm_place(distance)
        across, along = frame_of(way, Vector((0, -1, 0)))
        step = level % 2
        points = ring(place + Vector((0, 0, -sag * 0.7)), across, along, radius * 0.96, radius, SLEEVE_SEGMENTS, 0.5 * step)
        loose = 0.0 if level in (0, len(SLEEVE) - 1) else 0.007
        for point in points:
            point += shake(loose)
            # The underside hangs lower than the top.
            if point.z < place.z:
                point.z -= sag
        if level == 0:
            points = [place + (p - place) * 0.9 for p in points]
        rings.append(points)
        steps.append(step)
        distances.append(distance)
    verts, faces = loft(rings, half_steps=steps)
    model.add(verts, faces, rgba("sweater"), lambda n, p: _sleeve_weights(distances[n // SLEEVE_SEGMENTS]), side)


def _add_cuff(model, side):
    rings = []
    for distance, radius in CUFF:
        place, way = _arm_place(distance)
        across, along = frame_of(way, Vector((0, -1, 0)))
        rings.append(ring(place, across, along, radius, radius, 10))
    verts, faces = loft(rings)
    model.add(verts, faces, lambda n: rgba("sweater_rib" if n < 40 else "sweater_inside"), {"forearm.S": 1.0}, side)


def _add_shirt(model):
    """Only its hem shows. It hangs lower on one side."""
    shake = shaker(5)
    rings = []
    for level, (z, rx, ry) in enumerate([(1.022, 0.156, 0.118), (0.980, 0.174, 0.134), (0.946, 0.184, 0.144), (0.950, 0.176, 0.136), (0.994, 0.160, 0.123)]):
        points = ring((0, 0.008, z), X, Y, rx, ry, 16, 0.5, 0.88)
        for n, point in enumerate(points):
            if level in (1, 2, 3):
                angle = math.tau * n / 16
                drop = 0.012 * math.sin(angle * 2 + 0.6) + 0.010 * math.cos(angle + 0.4)
                point.z += drop * (0.4 if level == 1 else 1.0) + (shake(0.004).z if level == 2 else 0.0)
        rings.append(points)
    verts, faces = loft(rings)
    model.add(verts, faces, lambda n: rgba("shirt", 0.55 if n >= 96 else 1.0), _hem_weights)
