"""Shared helpers for enemy bodies: shapes, colours and the export.

An enemy file (goblin.py) makes one `Body`, adds closed shapes to its seven
parts and calls save(). Run it with --factory-startup, so that no add-on of an
open Blender is disturbed. The game reads the .glb through BodyKind
(scripts/mannequin/body_kind.gd), so the names below must stay as they are.

Rules for every body:
- Z is up, it faces +Y, and its left is -X. In Godot that is facing -Z.
- It is about 1.82 m tall, like the old mannequin. The real size is
  `body_scale` in the enemy's file. Ice, sparks and ghosts are laid over the
  body at the mannequin's height, so they fit.
- Every shape is closed. The faces inside a joint are "meat": they show when
  the body is cut there.
- Few, flat faces. Keep it under about 1000 triangles: 400 are drawn at once.
- `glow` on a shape makes it shine: eyes, candles, lava. One bright detail for
  each body, and never in the danger colour.
- Two parts are extra: "carried" is held in the right hand, "shield" is worn in
  front and can be broken off.
"""
import math
import os

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
GAME_FOLDER = os.path.normpath(os.path.join(HERE, "../../assets/characters/enemies"))

PARTS = ["pelvis", "chest", "head", "arm_left", "arm_right", "leg_left", "leg_right"]
CARRIED = "carried"
SHIELD = "shield"
SEAMS = ["seam_waist", "seam_neck", "seam_shoulder_left", "seam_shoulder_right", "seam_hip_left", "seam_hip_right"]

MEAT = "5E0B10"


def linear(code, shade=1.0):
    """A hex colour as Blender and Godot calculate with it."""
    out = []
    for n in (0, 2, 4):
        value = int(code[n:n + 2], 16) / 255.0 * shade
        out.append(value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4)
    return (*out, 1.0)


# ------------------------------------------------------------------ Shapes
# A shape is (points, faces). A face is (point numbers, band). The band says
# where on the shape the face is, so that a colour can depend on it.

START, END = -1, -2


def ring(center, rx, ry, sides=8, turn=None, phase=0.5):
    """An oval of points. Flat, unless `turn` (a 3x3 matrix) tips it."""
    points = []
    for n in range(sides):
        angle = math.tau * (n + phase) / sides
        point = Vector((math.cos(angle) * rx, math.sin(angle) * ry, 0.0))
        points.append(Vector(center) + (turn @ point if turn else point))
    return points


def loft(rings):
    """Joins ovals into a skin with both ends closed."""
    points = [point for one in rings for point in one]
    sides = len(rings[0])
    faces = []
    for level in range(len(rings) - 1):
        for n in range(sides):
            m = (n + 1) % sides
            low, high = level * sides, (level + 1) * sides
            faces.append(((low + n, low + m, high + m, high + n), level))
    faces.append((tuple(reversed(range(sides))), START))
    last = (len(rings) - 1) * sides
    faces.append((tuple(range(last, last + sides)), END))
    return points, faces


def limb(path, sides=6):
    """A skin around a bent line. `path` is [(place, radius), ...]."""
    places = [Vector(place) for place, _ in path]
    rings = []
    for n, (_, radius) in enumerate(path):
        way = places[min(n + 1, len(path) - 1)] - places[max(n - 1, 0)]
        turn = way.to_track_quat("Z", "Y").to_matrix()
        rings.append(ring(places[n], radius, radius, sides, turn))
    return loft(rings)


def spike(base, tip, radius, sides=4):
    way = Vector(tip) - Vector(base)
    turn = way.to_track_quat("Z", "Y").to_matrix()
    points = ring(base, radius, radius, sides, turn) + [Vector(tip)]
    faces = [((n, (n + 1) % sides, sides), 0) for n in range(sides)]
    return points, faces + [(tuple(reversed(range(sides))), START)]


def blade(outline, middle, thickness):
    """A thin plate with a ridge on both sides: ears, knives, leaves. The
    faces of the front are band 0, those of the back band 1."""
    outline = [Vector(point) for point in outline]
    middle = Vector(middle)
    normal = Vector()
    for a, b in zip(outline, outline[1:] + outline[:1]):
        normal += (a - middle).cross(b - middle)
    normal.normalize()
    count = len(outline)
    points = outline + [middle + normal * thickness, middle - normal * thickness]
    faces = []
    for n in range(count):
        m = (n + 1) % count
        faces += [((n, m, count), 0), ((m, n, count + 1), 1)]
    return points, faces


def box(center, size, turn=None, top=1.0):
    """`top` makes the upper end narrower (below 1) or wider."""
    half = Vector(size) * 0.5
    points = []
    for z in (-1, 1):
        share = top if z > 0 else 1.0
        for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            point = Vector((x * half.x * share, y * half.y * share, z * half.z))
            points.append(Vector(center) + (turn @ point if turn else point))
    sides = [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    return points, [(face, n) for n, face in enumerate(sides)]


def turned(x=0.0, y=0.0, z=0.0):
    """A turn in degrees, for box() and ring()."""
    return (Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y") @ Matrix.Rotation(math.radians(x), 3, "X"))


# ------------------------------------------------------------------ The body


class Body:
    def __init__(self, name):
        self.name = name
        self.centers = {}
        self.seams = {}
        self.meshes = {}

    def part(self, name, center):
        """Starts a part. It turns around `center` when it flies."""
        self.centers[name] = Vector(center)
        self.meshes[name] = bmesh.new()
        self.meshes[name].loops.layers.float_color.new("paint")
        self.meshes[name].loops.layers.uv.new("flop")

    def seam(self, name, place):
        self.seams[name] = Vector(place)

    def add(self, part, shape, color, flop=0.0, mirror=False, glow=0.0):
        """`color` is a hex colour or a function of (band, middle of the face).
        `flop` from 0 to 1 is how loosely a point hangs, or a function of it.
        `mirror` puts the shape on the other side. `glow` from 0 to 1 is how
        much it shines by itself."""
        mesh = self.meshes[part]
        paint, loose = mesh.loops.layers.float_color["paint"], mesh.loops.layers.uv["flop"]
        points, faces = shape
        points = [Vector((-p.x if mirror else p.x, p.y, p.z)) for p in (Vector(point) for point in points)]
        corners = [mesh.verts.new(point) for point in points]
        made = []
        for order, band in faces:
            face = mesh.faces.new([corners[n] for n in order])
            face.smooth = False
            code = color(band, face.calc_center_median()) if callable(color) else color
            for loop in face.loops:
                loop[paint] = linear(code)
                loop[loose].uv = (flop(loop.vert.co) if callable(flop) else flop, glow)
            made.append(face)
        bmesh.ops.recalc_face_normals(mesh, faces=made)

    def add_pair(self, part, shape, color, flop=0.0, glow=0.0):
        """The same shape on both sides of one part."""
        self.add(part, shape, color, flop, glow=glow)
        self.add(part, shape, color, flop, mirror=True, glow=glow)

    def save(self, keep_blend=True):
        for group in (bpy.data.objects, bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
            for one in list(group):
                group.remove(one)
        missing = [name for name in PARTS + SEAMS if name not in self.meshes and name not in self.seams]
        assert not missing, f"{self.name} lacks {missing}"
        # The exporter leaves out the colours of a mesh without a material.
        paint = bpy.data.materials.new("paint")
        total = 0
        for name, mesh in self.meshes.items():
            bmesh.ops.triangulate(mesh, faces=mesh.faces)
            bmesh.ops.translate(mesh, vec=-self.centers[name], verts=mesh.verts)
            data = bpy.data.meshes.new(name)
            mesh.to_mesh(data)
            data.color_attributes.active_color_index = 0
            data.color_attributes.render_color_index = 0
            data.materials.append(paint)
            thing = bpy.data.objects.new(name, data)
            thing.location = self.centers[name]
            bpy.context.scene.collection.objects.link(thing)
            total += len(data.polygons)
        for name, place in self.seams.items():
            thing = bpy.data.objects.new(name, None)
            thing.location = place
            thing.empty_display_size = 0.05
            bpy.context.scene.collection.objects.link(thing)
        os.makedirs(GAME_FOLDER, exist_ok=True)
        path = os.path.join(GAME_FOLDER, self.name + ".glb")
        bpy.ops.export_scene.gltf(
            filepath=path, export_format="GLB", use_selection=False, export_yup=True, export_normals=True,
            export_tangents=False, export_texcoords=True, export_vertex_color="ACTIVE",
            export_all_vertex_colors=False,
            export_animations=False, export_skins=False, export_morph=False)
        with open(path, "rb") as file:
            assert b"COLOR_0" in file.read(), "the paint did not reach the .glb"
        if keep_blend:
            bpy.context.preferences.filepaths.save_version = 0
            bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, self.name + ".blend"), check_existing=False)
        print(f"{self.name}: {total} triangles, saved {path}")
