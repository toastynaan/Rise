"""Turns the collected faces into Blender objects, with baked soft shadows."""
import math
import random

import bmesh
import bpy
from mathutils import Vector, geometry
from mathutils.bvhtree import BVHTree

from mesh_kit import Model
from palette import CLOTH
import hands
import necklace
import skull
import sneakers
import sweater
import trousers

COLOR = "Color"
## How far a crease reaches, in meters, and how dark it gets.
SHADE_REACH = 0.16
SHADE_DEPTH = 0.62
## Every facet of cloth is a little lighter or darker than its neighbours, as
## if it had been painted.
PAINT_SPREAD = 0.03


def build_body():
    model = Model()
    trousers.build(model)
    sweater.build(model)
    necklace.build(model)
    skull.build(model)
    hands.build(model)
    sneakers.build(model)
    return _to_object(model, "Body", True)


def build_eyes():
    model = Model()
    skull.build_eyes(model)
    return _to_object(model, "Eyes", False)


def _to_object(model, name, is_shaded):
    faces, colors = _in_triangles(model, _facing_out(model))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(model.verts, [], faces)
    mesh.update()
    shades = _soft_shadows(mesh) if is_shaded else None
    brush = random.Random(3)
    layer = mesh.color_attributes.new(COLOR, "FLOAT_COLOR", "CORNER")
    for polygon in mesh.polygons:
        tone = brush.uniform(1 - PAINT_SPREAD, 1 + PAINT_SPREAD)
        for corner in polygon.loop_indices:
            color = list(colors[polygon.index])
            if shades is not None:
                shade = shades[polygon.index] * (tone if color[3] == CLOTH else 1.0)
                # Shadows on cloth and bone lean to violet, as in the concept.
                color = [color[0] * shade, color[1] * shade ** 1.06, color[2] * shade ** 0.90, color[3]]
            layer.data[corner].color = color
    _lay_flat(mesh)
    body = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(body)
    for number, share in enumerate(model.weights):
        for bone, value in share.items():
            group = body.vertex_groups.get(bone) or body.vertex_groups.new(name=bone)
            group.add([number], value, "REPLACE")
    return body


def _lay_flat(mesh):
    """Gives every face its place on the textures of the game, in meters, seen
    from the side it looks to. See shaders/psx/surface.gdshaderinc."""
    layer = mesh.uv_layers.new(name="UVMap")
    for polygon in mesh.polygons:
        polygon.use_smooth = True
        side = [abs(part) for part in polygon.normal]
        axis = side.index(max(side))
        for corner in polygon.loop_indices:
            x, y, z = mesh.vertices[mesh.loops[corner].vertex_index].co
            layer.data[corner].uv = [(y, z), (x, z), (x, y)][axis]


def _in_triangles(model, faces):
    """Cuts every face into triangles along its shorter side, so that the
    game shows the same facets as Blender."""
    result, colors = [], []
    for face, color in zip(faces, model.colors):
        if len(face) == 4:
            a, b, c, d = (model.verts[v] for v in face)
            if (a - c).length > (b - d).length:
                face = face[1:] + face[:1]
        for n in range(1, len(face) - 1):
            result.append((face[0], face[n], face[n + 1]))
            colors.append(color)
    return result, colors


def _facing_out(model):
    """Turns the faces of every part outward. A socket looks inward, and an
    open sheet of bone turns away from a point. See Model.add()."""
    result = []
    for start, end, outward in model.parts:
        faces = model.faces[start:end]
        if isinstance(outward, Vector):
            result += [_turned_from(model, face, outward) for face in faces]
            continue
        used = sorted({v for face in faces for v in face})
        index = {v: n for n, v in enumerate(used)}
        shell = bmesh.new()
        corners = [shell.verts.new(model.verts[v]) for v in used]
        made = [shell.faces.new([corners[index[v]] for v in face]) for face in faces]
        bmesh.ops.recalc_face_normals(shell, faces=made)
        if not outward:
            bmesh.ops.reverse_faces(shell, faces=made)
        shell.verts.index_update()
        result += [[used[v.index] for v in face.verts] for face in made]
        shell.free()
    return result


def _turned_from(model, face, middle):
    points = [model.verts[v] for v in face]
    if geometry.normal(points).dot(sum(points, Vector()) / len(points) - middle) < 0.0:
        return list(reversed(face))
    return face


def _soft_shadows(mesh):
    """How open each face is, from 0 to 1, by looking around from its middle."""
    tree = BVHTree.FromPolygons([v.co for v in mesh.vertices], [p.vertices for p in mesh.polygons])
    looks = _dome(48)
    shades = []
    for polygon in mesh.polygons:
        normal = polygon.normal
        side = normal.orthogonal().normalized()
        other = normal.cross(side)
        blocked = 0.0
        for x, y, z in looks:
            way = side * x + other * y + normal * z
            _, _, _, distance = tree.ray_cast(polygon.center + normal * 0.002, way, SHADE_REACH)
            if distance is not None:
                blocked += 1.0 - distance / SHADE_REACH
        shades.append(1.0 - SHADE_DEPTH * min(blocked / len(looks) * 1.5, 1.0))
    return shades


def _dome(count):
    looks = []
    for n in range(count):
        height = math.sqrt((n + 0.5) / count)
        angle = n * 2.399963
        flat = math.sqrt(1.0 - height * height)
        looks.append(Vector((math.cos(angle) * flat, math.sin(angle) * flat, height)))
    return looks
