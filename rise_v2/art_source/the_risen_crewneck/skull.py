"""The skull, the jaw, the eyes and the neck.

One half of the skull is drawn by hand, point by point, and mirrored. Points
are in centimeters with the chin at zero. See layout.skull().
"""
from mathutils import Vector

import layout
from mesh_kit import loft, ring
from palette import rgba

SKULL = {
    # Top of the head
    "a0": (0, -4.6, 24.0), "a1": (3.7, -3.4, 23.8), "a2": (4.8, 2.0, 24.0), "a3": (3.3, 6.8, 22.9), "a4": (0, 8.0, 22.8), "top": (0, 1.2, 24.9),
    # Forehead and the widest line of the head
    "b0": (0, -8.8, 20.4), "b1": (4.6, -7.6, 20.4), "b2": (7.2, -2.8, 20.6), "b3": (7.8, 3.6, 20.0), "b4": (5.2, 9.2, 18.8), "b5": (0, 10.9, 18.4),
    # Brow and the rim of the eye socket. The inner corner sits low: he frowns.
    "c0": (0, -9.6, 16.9), "n0": (0, -9.5, 14.5),
    "s0": (1.35, -10.2, 14.7), "s1": (4.4, -10.0, 17.7), "s2": (6.7, -8.2, 17.3), "s3": (7.4, -6.5, 14.4), "s4": (5.9, -8.0, 11.9), "s5": (3.4, -9.3, 11.3), "s6": (1.6, -9.8, 12.7),
    # Temple and back of the head
    "t0": (7.4, -5.0, 18.4), "t1": (6.9, -3.8, 14.2), "c5": (8.1, 2.6, 15.4), "c6": (6.1, 8.8, 13.8), "c7": (0, 10.8, 13.4),
    # Cheekbone and its arch
    "z0": (8.2, -5.7, 12.3), "z1": (6.5, -7.7, 9.7), "z2": (7.9, -0.8, 12.6), "z3": (7.7, -0.8, 11.0), "z4": (7.9, -5.2, 10.1),
    # Nose and upper jaw
    "n1": (0, -11.4, 12.0), "p1": (1.55, -9.8, 8.9), "p2": (0.3, -10.2, 9.7), "p3": (0, -10.2, 9.7),
    "m0": (0, -10.2, 8.3), "m1": (2.1, -10.0, 7.9), "m2": (4.4, -8.1, 8.3),
    "u0": (0, -10.3, 6.25), "u1": (2.3, -9.8, 6.25), "u2": (4.3, -7.9, 6.5), "u3": (4.9, -4.4, 7.0), "k0": (4.6, -4.4, 9.4),
    # Underside
    "e0": (6.7, 1.4, 9.8), "e1": (5.0, 6.0, 9.6), "e2": (0, 7.4, 9.2), "g": (0, 0, 8.8),
}
BONE_FACES = [
    "a0 a1 top", "a1 a2 top", "a2 a3 top", "a3 a4 top",
    "b0 b1 a1 a0", "b1 b2 a2 a1", "b2 b3 a2", "b3 a3 a2", "b3 b4 a3", "b4 b5 a4 a3",
    "c0 s1 b1 b0", "c0 n0 s0", "c0 s0 s1", "s1 s2 b1", "s2 t0 b1", "t0 b2 b1",
    "s2 s3 t0", "s3 t1 t0", "t0 t1 b2", "t1 c5 b2", "c5 b3 b2", "c5 c6 b4 b3", "c6 c7 b5 b4",
    "s3 z0 t1", "z0 z2 t1", "z2 c5 t1", "z0 z4 z3 z2", "s4 z0 s3", "s4 z1 z0", "z1 z4 z0",
    "n0 n1 s6 s0", "n1 p1 s5 s6", "p1 m1 m2 s5", "s5 m2 z1 s4", "p3 m0 m1 p2", "p2 m1 p1",
    "m0 u0 u1 m1", "m1 u1 u2 m2", "z3 e0 c5 z2", "e0 e1 c6 c5", "e1 e2 c7 c6",
]
INK_FACES = [
    "m2 u2 u3 k0", "m2 k0 z1", "z1 k0 z4", "z4 k0 z3", "z3 k0 g e0", "e0 g e1", "e1 g e2", "k0 u3 g", "u3 u2 u1 u0 g",
]
JAW = {
    "j0": (0, -10.1, 5.95), "j1": (2.2, -9.6, 5.95), "j2": (4.2, -7.7, 6.2), "j3": (5.2, -4.8, 6.6), "q0": (6.0, -3.2, 8.4),
    "r0": (6.9, -1.2, 11.2), "r1": (6.9, 1.2, 10.6),
    "h0": (0, -10.3, 0.5), "h1": (2.9, -9.7, 0.0), "h2": (4.5, -7.4, 0.9), "h3": (7.0, -1.8, 3.6), "h4": (7.0, 0.8, 5.2),
    "i0": (0, -3.5, 5.4), "i1": (5.0, -0.6, 10.6), "i2": (5.0, 0.4, 5.4), "i3": (0, -4.0, 2.4),
}
JAW_BONE = ["j0 h0 h1 j1", "j1 h1 h2 j2", "j2 h2 h3 j3", "j3 h3 q0", "q0 h3 r0", "r0 h3 h4 r1"]
JAW_INK = ["j0 j1 j2 j3 i0", "j3 q0 i1 i0", "q0 r0 i1", "r0 r1 i1", "r1 h4 i2 i1", "h4 h3 i2", "h3 h2 i3 i2", "h2 h1 h0 i3", "i0 i1 i2 i3"]

## The bones are drawn as open sheets. Their faces turn away from here.
MIDDLE = layout.skull(0, -1.5, 12.5)

## The corners of the eye socket, and how deep it goes.
SOCKET = ["s0", "s1", "s2", "s3", "s4", "s5", "s6"]
SOCKET_DEEP = Vector((3.9, -5.2, 14.2))
EYE = Vector((4.15, -8.0, 14.35))
## Where the dark lines between the teeth are.
TEETH = (0.0, 1.05, 2.05, 3.05, 3.85)


def build(model):
    for side in (1, -1):
        _add_named(model, SKULL, BONE_FACES, rgba("bone"), "head", side)
        _add_named(model, SKULL, INK_FACES, rgba("bone_ink"), "head", side)
        _add_named(model, JAW, JAW_BONE, rgba("bone", 0.97), "jaw", side)
        _add_named(model, JAW, JAW_INK, rgba("bone_ink"), "jaw", side)
        _add_nose_and_teeth(model, side)
    _add_neck(model)


def build_eyes(model):
    """The part that burns. The red of a face colour is how hot it is."""
    for side in (1, -1):
        rim = [Vector(SKULL[name]) for name in SOCKET]
        deep = [point.lerp(SOCKET_DEEP, 0.55) + Vector((0, 1.2, 0)) for point in rim]
        count = len(rim)
        verts = [layout.skull(*p) for p in rim + deep + [SOCKET_DEEP]]
        faces, heat = [], []
        for n in range(count):
            m = (n + 1) % count
            faces.append((n, m, count + m, count + n))
            heat.append((0.05, 0, 0, 1))
            faces.append((count + n, count + m, 2 * count))
            heat.append((0.16, 0, 0, 1))
        model.add(verts, faces, lambda n: heat[n], {"head": 1.0}, side, outward=False)
        _add_eyeball(model, side)


def _add_eyeball(model, side):
    """A flat, slanted ember with a hotter middle."""
    outer = [(-1.55, -0.6), (-0.8, 0.7), (0.5, 1.3), (1.5, 0.8), (1.25, -0.6), (0.0, -1.2)]
    verts = [EYE + Vector((x, 0.35 + abs(x) * 0.28, z)) for x, z in outer]
    verts += [EYE + Vector((x * 0.55, -0.25, z * 0.55)) for x, z in outer]
    verts.append(EYE + Vector((0, -0.45, 0)))
    faces, heat = [], []
    for n in range(6):
        m = (n + 1) % 6
        faces += [(n, m, 6 + m, 6 + n), (6 + n, 6 + m, 12)]
        heat += [(0.62, 0, 0, 1), (1.0, 0, 0, 1)]
    model.add([layout.skull(*v) for v in verts], faces, lambda n: heat[n], {"head": 1.0}, side)


def _add_named(model, points, faces, color, bone, side):
    names = list(points)
    verts = [layout.skull(*points[name]) for name in names]
    indices = [tuple(names.index(name) for name in face.split()) for face in faces]
    model.add(verts, indices, color, {bone: 1.0}, side, outward=MIDDLE)


def _add_nose_and_teeth(model, side):
    hole = [(0, -11.25, 11.75), (0, -10.05, 9.6), (0.3, -10.05, 9.6), (1.5, -9.75, 8.95), (0.5, -8.2, 10.0), (0, -8.2, 10.6)]
    verts = [layout.skull(*p) for p in hole]
    model.add(verts, [(0, 3, 4, 5), (3, 2, 4), (2, 1, 5, 4)], rgba("bone_ink"), {"head": 1.0}, side, outward=MIDDLE)
    for x in TEETH:
        depth = -10.38 + max(x - 0.1, 0.0) ** 2 * 0.135
        for low, high, bone in ((6.2, 7.7, "head"), (4.7, 6.0, "jaw")):
            if x == 0.0 and side == -1:
                continue
            width = 0.10
            strip = [(x - width, depth, low), (x + width, depth, low), (x + width * 0.4, depth + 0.02, high), (x - width * 0.4, depth + 0.02, high)]
            if bone == "jaw":
                strip = [(x - width * 0.4, depth + 0.1, low), (x + width * 0.4, depth + 0.1, low), (x + width, depth + 0.1, high), (x - width, depth + 0.1, high)]
            model.add([layout.skull(*p) for p in strip], [(0, 1, 2, 3)], rgba("bone_ink"), {bone: 1.0}, side, outward=MIDDLE)


def _add_neck(model):
    """A dry neck: a spine in front and two cords that run down to the collar."""
    x, y = Vector((1, 0, 0)), Vector((0, 1, 0))
    rings = []
    levels = [(1.50, 0.042), (1.545, 0.033), (1.575, 0.037), (1.605, 0.030), (1.635, 0.035), (1.665, 0.029), (1.705, 0.035), (1.73, 0.03)]
    for z, radius in levels:
        rings.append(ring((0, 0.026, z), x, y, radius, radius, 7, 0.25))
    verts, faces = loft(rings, True, True)
    blend = lambda n, p: {"neck": 1.0} if p.z < 1.65 else {"head": 1.0}
    model.add(verts, faces, rgba("bone_dark", 0.8), blend)
    for side in (1, -1):
        path = [(0.054, -0.012, 1.52, 0.015), (0.042, -0.002, 1.60, 0.0095), (0.047, 0.026, 1.70, 0.013)]
        cord = [ring(p[:3], x, y, p[3], p[3] * 1.25, 4, 0.5) for p in path]
        verts, faces = loft(cord, True, True)
        model.add(verts, faces, rgba("bone_dark"), blend, side)
