"""Collects smooth surfaces and turns them into one Blender object.

A surface is a grid of points: rings around something, one below the other.
Every point has a colour and bone weights, and every corner of a face two
places on the textures:

  first    where it is on the emblem, seen flat from the front or the back
  second   around and down the cloth, for the torn hem and the ink folds

Places count from the top left, as in the game.
"""
import bmesh
import bpy
from mathutils import Vector

NOWHERE = (0.0, 0.0)


class Parts:
    def __init__(self):
        self.verts, self.colors, self.weights = [], [], []
        self.faces, self.flat, self.around = [], [], []

    def add(self, verts, faces, color, weights, flat=None, around=None, side=1):
        """`color` and `weights` are one value or a function of the number of the
        point and its place. `flat` and `around` are functions of the face, and
        give one place for each of its corners. side=-1 mirrors a left part."""
        first = len(self.verts)
        for n, place in enumerate(verts):
            place = Vector(place)
            self.colors.append(color(n, place) if callable(color) else color)
            share = weights(n, place) if callable(weights) else weights
            self.weights.append(_named_for(share, side))
            self.verts.append(Vector((place.x * side, place.y, place.z)))
        for face in faces:
            one = flat(face) if flat else [NOWHERE] * len(face)
            two = around(face) if around else [NOWHERE] * len(face)
            order = list(range(len(face))) if side == 1 else list(reversed(range(len(face))))
            self.faces.append([first + face[n] for n in order])
            self.flat.append([one[n] for n in order])
            self.around.append([two[n] for n in order])

    def to_object(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        mesh.shade_smooth()
        layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        flat, around = mesh.uv_layers.new(name="Flat"), mesh.uv_layers.new(name="Around")
        for polygon in mesh.polygons:
            for n, corner in enumerate(polygon.loop_indices):
                layer.data[corner].color = self.colors[mesh.loops[corner].vertex_index]
                u, v = self.flat[polygon.index][n]
                flat.data[corner].uv = (u, 1.0 - v)
                u, v = self.around[polygon.index][n]
                around.data[corner].uv = (u, 1.0 - v)
        body = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(body)
        for number, share in enumerate(self.weights):
            for bone, value in share.items():
                group = body.vertex_groups.get(bone) or body.vertex_groups.new(name=bone)
                group.add([number], value, "REPLACE")
        _cut_in_triangles(mesh)
        return body


def _cut_in_triangles(mesh):
    shell = bmesh.new()
    shell.from_mesh(mesh)
    bmesh.ops.triangulate(shell, faces=shell.faces[:], quad_method="SHORT_EDGE")
    shell.to_mesh(mesh)
    shell.free()


def _named_for(share, side):
    """Bones are written with ".S" for the side the part ends up on. Only the
    four strongest count: the game keeps no more."""
    letter = ".L" if side == 1 else ".R"
    best = sorted(((v, b) for b, v in share.items() if v > 0.004), reverse=True)[:4]
    total = sum(value for value, _ in best)
    return {bone.replace(".S", letter): value / total for value, bone in best}


def skin(rings, close_start=False, close_end=False):
    """Joins rings that run counterclockwise, seen from the end, into a tube that
    faces outward."""
    count = len(rings[0])
    verts = [point for one in rings for point in one]
    faces = []
    for level in range(len(rings) - 1):
        low, high = level * count, (level + 1) * count
        for n in range(count):
            m = (n + 1) % count
            faces.append((low + n, low + m, high + m, high + n))
    for closes, start in ((close_start, 0), (close_end, (len(rings) - 1) * count)):
        if not closes:
            continue
        middle = len(verts)
        verts.append(sum((Vector(verts[start + n]) for n in range(count)), Vector()) / count)
        for n in range(count):
            m = (n + 1) % count
            faces.append((start + m, start + n, middle) if start == 0 else (start + n, start + m, middle))
    return verts, faces


def row_of(n, count, rows):
    """The ring that point `n` of a closed skin() belongs to. The two points that
    close the ends come last."""
    if n < rows * count:
        return n // count
    return 0 if n == rows * count else rows - 1


def soft(low, high, value):
    share = min(max((value - low) / (high - low), 0.0), 1.0)
    return share * share * (3 - 2 * share)


def along(value, stops):
    """Reads a table [(position, numbers...)] at `value`, with soft corners."""
    if value <= stops[0][0]:
        return stops[0][1:]
    for n in range(len(stops) - 1):
        if value <= stops[n + 1][0]:
            before, a, b, after = stops[max(n - 1, 0)], stops[n], stops[n + 1], stops[min(n + 2, len(stops) - 1)]
            t = (value - a[0]) / (b[0] - a[0])
            return tuple(_bend(before[k], a[k], b[k], after[k], t) for k in range(1, len(a)))
    return stops[-1][1:]


def _bend(p, a, b, q, t):
    """A curve through a and b that looks back to p and ahead to q."""
    return 0.5 * (2 * a + (b - p) * t + (2 * p - 5 * a + 4 * b - q) * t * t + (3 * a - p - 3 * b + q) * t ** 3)
