"""Everything black or bandaged: torso, arms, hands, legs and feet."""
import math

from mathutils import Vector

import hands
import layout
from mesh_kit import frame_of, spread
from parts import along, row_of, skin, soft
from stuff import rgba

X, Y = Vector((1, 0, 0)), Vector((0, 1, 0))
## How many turns a bandage takes around a forearm and a shin. The shader draws
## their edges with the same number.
TURNS = 9.0
TORSO = [(0.90, 0.120, 0.095), (0.98, 0.135, 0.100), (1.08, 0.118, 0.088), (1.20, 0.130, 0.095), (1.34, 0.150, 0.100), (1.44, 0.135, 0.085), (1.50, 0.070, 0.062)]
## Along the arm in meters, and how thick it is there.
ARM = [(0.03, 0.030), (0.08, 0.036), (0.14, 0.039), (0.26, 0.038), (0.31, 0.040)]
FOREARM = [(0.235, 0.041), (0.30, 0.047), (0.36, 0.049), (0.46, 0.042), (0.545, 0.033), (0.575, 0.034)]
THIGH = [(0.98, 0.088), (0.86, 0.086), (0.70, 0.069), (0.58, 0.057), (0.50, 0.052)]
SHIN = [(0.56, 0.058), (0.50, 0.059), (0.42, 0.060), (0.30, 0.050), (0.17, 0.040), (0.09, 0.042)]
## The foot: how far back, half width, height and how far its middle is aside.
FOOT = [(0.088, 0.014, 0.036), (0.078, 0.030, 0.064), (0.045, 0.037, 0.096), (-0.005, 0.039, 0.104), (-0.055, 0.042, 0.078), (-0.110, 0.047, 0.056), (-0.155, 0.047, 0.045), (-0.186, 0.041, 0.037), (-0.202, 0.026, 0.027)]


def build(parts):
    _add_torso(parts)
    for side in (1, -1):
        _add_arm(parts, side)
        _add_hand(parts, side)
        _add_leg(parts, side)
        _add_foot(parts, side)


def _circle(center, across, along_it, rx, ry, count):
    return [center + across * (math.cos(a) * rx) + along_it * (math.sin(a) * ry) for a in (math.tau * n / count for n in range(count))]


def _add_torso(parts):
    rings = []
    for n in range(14):
        z = 0.90 + 0.60 * n / 13
        rx, ry = along(z, TORSO)
        rings.append(_circle(Vector((0, 0.014, z)), X, Y, rx, ry, 18))
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, rgba("trousers"), lambda n, p: spread(p.z, [(1.02, "hips"), (1.135, "spine"), (1.31, "chest"), (1.47, "chest"), (1.55, "neck")]))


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
    return spread(distance, [(-0.05, "shoulder.S"), (0.05, "upper_arm.S"), (elbow - 0.05, "upper_arm.S"), (elbow + 0.05, "forearm.S")])


def _band(turn, angle):
    """From 0 to 1 over one turn of a bandage. It climbs as it goes round, and
    every turn lies a little crooked."""
    return (turn + 0.5 * math.sin(angle) + 0.18 * math.sin(angle * 2.0 + turn * 1.7)) % 1.0


def _wrapped(table, start, end, rows, count, place_at):
    """A limb in bandages: each turn stands over the next one like a roof tile."""
    rings, turns = [], []
    for row in range(rows):
        share = row / (rows - 1)
        distance = start + (end - start) * share
        radius = along(distance, table)[0] if start < end else along(-distance, [(-a, b) for a, b in table])[0]
        center, across, other = place_at(distance)
        ring = []
        for n in range(count):
            angle = math.tau * n / count
            size = radius * (0.965 + 0.085 * _band(share * TURNS, angle))
            ring.append(center + across * (math.cos(angle) * size) + other * (math.sin(angle) * size))
        rings.append(ring)
        turns.append(share)
    verts, faces = skin(rings, True, True)
    last = rows * count

    def around(face):
        corners = []
        wraps = len(face) == 4 and face[0] % count == count - 1
        for n, corner in enumerate(face):
            if corner >= last:
                corners.append((0.0, 0.0 if corner == last else 1.0))
                continue
            u = (corner % count) / count
            corners.append((1.0 if wraps and corner % count == 0 else u, turns[corner // count]))
        return corners

    return verts, faces, around


def _add_arm(parts, side):
    count = 12
    rings, distances = [], []
    for n in range(12):
        distance = 0.03 + 0.28 * n / 11
        place, way = _arm_at(distance)
        across, other = frame_of(way, Vector((0, -1, 0)))
        rings.append(_circle(place, across, other, along(distance, ARM)[0], along(distance, ARM)[0], count))
        distances.append(distance)
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, rgba("skin"), lambda n, p: _arm_weights(distances[row_of(n, count, 12)]), side=side)

    def place_at(distance):
        place, way = _arm_at(distance)
        return (place, *frame_of(way, Vector((0, -1, 0))))

    start, end, rows = 0.245, 0.572, 46
    verts, faces, around = _wrapped(FOREARM, start, end, rows, 14, place_at)
    distance_of = lambda n: start + (end - start) * row_of(n, 14, rows) / (rows - 1)
    parts.add(verts, faces, rgba("wrap"), lambda n, p: _arm_weights(distance_of(n)), around=around, side=side)


def _add_hand(parts, side):
    down, thumb, palm = hands.hand_frame()
    joints = hands.finger_joints()
    size, count = hands.SIZE, 12
    rings = []
    for far, wide, deep in ((-0.012, 0.022, 0.019), (0.006, 0.024, 0.018), (0.024, 0.032, 0.016), (0.046, 0.037, 0.0145), (0.066, 0.036, 0.013), (0.076, 0.030, 0.009)):
        rings.append(_circle(layout.WRIST + (down * far + thumb * 0.002) * size, palm, thumb, deep * size, wide * size, count))
    verts, faces = skin(_outward(rings), True, True)
    parts.add(verts, faces, rgba("skin"), {"hand.S": 1.0}, side=side)
    for name, places in joints.items():
        _add_finger(parts, name, places, down, side)


def _add_finger(parts, name, places, down, side):
    """One smooth tube through the joints, thinner toward the tip."""
    radius = (0.0105 if name == "thumb" else hands.FINGERS[name][3] * 1.06) * hands.SIZE
    path = [places[0] - (places[1] - places[0]).normalized() * 0.016, *places]
    rings, steps = [], []
    for part in range(4):
        for n in range(4 if part < 3 else 6):
            share = n / (4 if part < 3 else 5)
            place = path[part].lerp(path[part + 1], share)
            way = (path[part + 1] - path[part]).normalized()
            across, other = frame_of(way, Vector((0, -1, 0)))
            far = part + share
            thin = (1.06 - far * 0.085) * (1.0 if far < 3.5 else math.sqrt(max(1.0 - ((far - 3.5) / 0.52) ** 2, 0.02)))
            # The joints are a little thicker.
            thin *= 1.0 + 0.07 * math.cos(math.tau * far) ** 2
            rings.append(_circle(place, across, other, radius * thin, radius * thin, 8))
            steps.append(far)
    verts, faces = skin(rings, True, True)
    stops = [(0.55, "hand.S"), (1.20, name + "_1.S"), (1.80, name + "_1.S"), (2.20, name + "_2.S")]
    parts.add(verts, faces, rgba("skin"), lambda n, p: spread(steps[row_of(n, 8, len(steps))], stops), side=side)


def _outward(rings):
    """Turns rings around if they run the wrong way for their direction."""
    way = sum(rings[1], Vector()) - sum(rings[0], Vector())
    turn = (rings[0][0] - rings[0][4]).cross(rings[0][3] - rings[0][7])
    return rings if turn.dot(way) > 0.0 else [list(reversed(ring)) for ring in rings]


def _leg_at(z):
    if z >= layout.KNEE.z:
        return layout.KNEE.lerp(layout.THIGH, (z - layout.KNEE.z) / (layout.THIGH.z - layout.KNEE.z))
    return layout.ANKLE.lerp(layout.KNEE, (z - layout.ANKLE.z) / (layout.KNEE.z - layout.ANKLE.z))


def _leg_weights(z):
    knee = layout.KNEE.z
    return spread(-z, [(-0.99, "hips"), (-0.88, "thigh.S"), (-knee - 0.06, "thigh.S"), (-knee + 0.06, "shin.S"), (-0.15, "shin.S"), (-0.09, "foot.S")])


def _add_leg(parts, side):
    count, rings, heights = 14, [], []
    for n in range(14):
        z = 0.98 - 0.48 * n / 13
        radius = along(-z, [(-a, b) for a, b in THIGH])[0]
        rings.append(_circle(_leg_at(z), X, -Y, radius, radius * 1.05, count))
        heights.append(z)
    verts, faces = skin(rings, True, True)
    parts.add(verts, faces, rgba("trousers"), lambda n, p: _leg_weights(heights[row_of(n, count, 14)]), side=side)

    def place_at(z):
        # The calf is behind the bone.
        return _leg_at(z) + Vector((0, 0.014 * soft(0.16, 0.34, z) * soft(0.56, 0.44, z), 0)), X, -Y

    rows = 48
    verts, faces, around = _wrapped(SHIN, 0.560, 0.095, rows, count, place_at)
    height_of = lambda n: 0.560 - 0.465 * row_of(n, count, rows) / (rows - 1)
    parts.add(verts, faces, rgba("wrap_dark"), lambda n, p: _leg_weights(height_of(n)), around=around, side=side)


def _add_foot(parts, side):
    count, rings = 14, []
    for y, wide, high in FOOT:
        ring = []
        aside = layout.ANKLE.x + soft(0.02, -0.16, y) * 0.008
        for n in range(count):
            angle = math.tau * n / count
            c, s = math.cos(angle), math.sin(angle)
            # Flat below, round above.
            z = high * 0.42 + (s * high * 0.58 if s > 0 else -min(-s * 1.9, 1.0) * high * 0.42)
            ring.append(Vector((aside + c * wide, y, max(z, 0.002))))
        rings.append(ring)
    verts, faces = skin(rings, True, True)
    around = lambda face: [((c % count) / count, 0.06 * (c // count)) if c < len(FOOT) * count else (0.0, 0.0) for c in face]
    weights = lambda n, p: {"toe.S": soft(-0.085, -0.135, p.y), "foot.S": 1.0 - soft(-0.085, -0.135, p.y)}
    # The bandage ends in the middle of the foot.
    parts.add(verts, faces, lambda n, p: rgba("wrap_dark" if p.y > -0.06 else "skin"), weights, around=around, side=side)
