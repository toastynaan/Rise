"""What he wears under the sheet: a dark jacket, thick gloves and loose snow
trousers that are gathered over the boots."""
import math

from mathutils import Vector

import hands
import layout
from mesh_kit import frame_of, spread
from paints import mix, rgba
from parts import along, row_of, skin, soft

X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
FRONT = Vector((0, -1, 0))
TORSO = [(0.90, 0.135, 0.110), (0.98, 0.150, 0.115), (1.08, 0.135, 0.105), (1.20, 0.140, 0.108), (1.34, 0.155, 0.108), (1.44, 0.135, 0.090), (1.52, 0.072, 0.066), (1.66, 0.058, 0.058)]
## Along the arm in meters, and how thick the sleeve is there.
SLEEVE = [(0.02, 0.050), (0.10, 0.058), (0.20, 0.055), (0.28, 0.060), (0.34, 0.063), (0.42, 0.060), (0.50, 0.054), (0.55, 0.044)]
CUFF = [(0.505, 0.050), (0.512, 0.058), (0.560, 0.055), (0.572, 0.046)]
## The trouser leg: height, half width, half depth, how far its middle is aside.
LEG = [
    (-1.000, 0.098, 0.120, 0.000), (-0.900, 0.108, 0.136, 0.004), (-0.780, 0.108, 0.138, 0.008), (-0.660, 0.106, 0.130, 0.012), (-0.560, 0.109, 0.134, 0.016),
    (-0.460, 0.114, 0.138, 0.020), (-0.370, 0.122, 0.146, 0.022), (-0.300, 0.126, 0.148, 0.020), (-0.255, 0.116, 0.136, 0.014), (-0.225, 0.090, 0.104, 0.008),
]


def build(parts):
    _add_torso(parts)
    for side in (1, -1):
        _add_sleeve(parts, side)
        _add_glove(parts, side)
        _add_leg(parts, side)


def circle(center, across, other, rx, ry, count, bulge=None):
    points = []
    for n in range(count):
        a = math.tau * n / count
        more = 1.0 if bulge is None else 1.0 + bulge(a)
        points.append(center + across * (math.cos(a) * rx * more) + other * (math.sin(a) * ry * more))
    return points


def _add_torso(parts):
    rings = []
    for n in range(18):
        z = 0.90 + 0.76 * n / 17
        rx, ry = along(z, TORSO)
        rings.append(circle(Vector((0, 0.014, z)), X, Y, rx, ry, 18))
    verts, faces = skin(rings, True, True)
    stops = [(0.99, "hips"), (1.135, "spine"), (1.31, "chest"), (1.47, "chest"), (1.55, "neck"), (1.66, "head")]
    parts.add(verts, faces, rgba("jacket"), lambda n, p: spread(p.z, stops))


def _arm_at(distance):
    upper, lower = layout.ELBOW - layout.SHOULDER, layout.WRIST - layout.ELBOW
    if distance <= upper.length:
        place = layout.SHOULDER + upper.normalized() * distance
    else:
        place = layout.ELBOW + lower.normalized() * (distance - upper.length)
    share = soft(upper.length - 0.05, upper.length + 0.05, distance)
    return place, upper.normalized().lerp(lower.normalized(), share).normalized()


def _arm_weights(distance):
    elbow = (layout.ELBOW - layout.SHOULDER).length
    return spread(distance, [(-0.05, "shoulder.S"), (0.05, "upper_arm.S"), (elbow - 0.06, "upper_arm.S"), (elbow + 0.06, "forearm.S")])


def _add_sleeve(parts, side):
    _add_tube(parts, SLEEVE, 26, 14, rgba("jacket"), side, lambda a, d: 0.05 * math.sin(d * 75.0 + 1.5 * math.sin(a)))
    _add_tube(parts, CUFF, 8, 14, rgba("glove_cuff"), side, None)


def _add_tube(parts, table, rows, count, color, side, crease):
    rings, distances = [], []
    for n in range(rows):
        distance = table[0][0] + (table[-1][0] - table[0][0]) * n / (rows - 1)
        place, way = _arm_at(distance)
        across, other = frame_of(way, FRONT)
        radius = along(distance, table)[0]
        rings.append(circle(place, across, other, radius, radius, count, None if crease is None else (lambda a: crease(a, distance))))
        distances.append(distance)
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, color, lambda n, p: _arm_weights(distances[row_of(n, count, rows)]), side=side)


def _add_glove(parts, side):
    down, thumb, palm = hands.hand_frame()
    size, count, rings = hands.SIZE, 14, []
    for far, wide, deep in ((-0.014, 0.034, 0.032), (0.006, 0.036, 0.031), (0.026, 0.043, 0.029), (0.048, 0.049, 0.027), (0.068, 0.049, 0.025), (0.082, 0.042, 0.018)):
        rings.append(circle(layout.WRIST + (down * far + thumb * 0.002) * size, palm, thumb, deep * size, wide * size, count))
    verts, faces = skin(_outward(rings), True, True)
    parts.add(verts, faces, rgba("glove"), {"hand.S": 1.0}, side=side)
    for name, places in hands.finger_joints().items():
        _add_finger(parts, name, places, side)


def _add_finger(parts, name, places, side):
    """One fat tube through the joints."""
    radius = (0.0185 if name == "thumb" else hands.FINGERS[name][3] * 1.72) * hands.SIZE
    path = [places[0] - (places[1] - places[0]).normalized() * 0.022, *places]
    rings, steps = [], []
    for part in range(4):
        for n in range(3 if part < 3 else 6):
            share = n / (3 if part < 3 else 5)
            way = (path[part + 1] - path[part]).normalized()
            across, other = frame_of(way, FRONT)
            far = part + share
            thin = (1.04 - far * 0.045) * (1.0 if far < 3.4 else math.sqrt(max(1.0 - ((far - 3.4) / 0.62) ** 2, 0.02)))
            rings.append(circle(path[part].lerp(path[part + 1], share), across, other, radius * thin, radius * thin, 8))
            steps.append(far)
    verts, faces = skin(rings, True, True)
    stops = [(0.55, "hand.S"), (1.20, name + "_1.S"), (1.80, name + "_1.S"), (2.20, name + "_2.S")]
    parts.add(verts, faces, rgba("glove"), lambda n, p: spread(steps[row_of(n, 8, len(steps))], stops), side=side)


def _outward(rings):
    """Turns rings around if they run the wrong way for their direction."""
    way = sum(rings[1], Vector()) - sum(rings[0], Vector())
    quarter = len(rings[0]) // 4
    turn = (rings[0][0] - rings[0][2 * quarter]).cross(rings[0][quarter] - rings[0][3 * quarter])
    return rings if turn.dot(way) > 0.0 else [list(reversed(ring)) for ring in rings]


def leg_at(z):
    if z >= layout.KNEE.z:
        return layout.KNEE.lerp(layout.THIGH, (z - layout.KNEE.z) / (layout.THIGH.z - layout.KNEE.z))
    return layout.ANKLE.lerp(layout.KNEE, (z - layout.ANKLE.z) / (layout.KNEE.z - layout.ANKLE.z))


def leg_weights(z):
    knee = layout.KNEE.z
    return spread(-z, [(-0.99, "hips"), (-0.88, "thigh.S"), (-knee - 0.08, "thigh.S"), (-knee + 0.08, "shin.S")])


def _add_leg(parts, side):
    count, rows, rings, heights = 20, 34, [], []
    for n in range(rows):
        z = 1.000 - 0.775 * n / (rows - 1)
        rx, ry, aside = along(-z, LEG)
        # Loose cloth sags into rolls below the knee.
        sags = soft(0.70, 0.45, z) * soft(0.23, 0.30, z)
        crease = lambda a: sags * 0.055 * math.sin(z * 62.0 + 1.8 * math.sin(a + 0.7) + side) + 0.028 * math.sin(a * 4.0 + z * 9.0 + side)
        rings.append(circle(leg_at(z) + Vector((aside, 0.004, 0)), X, -Y, rx, ry, count, crease))
        heights.append(z)
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, lambda n, p: mix("trousers", "trousers_low", soft(0.70, 0.30, p.z)), lambda n, p: leg_weights(heights[row_of(n, count, rows)]), side=side)
