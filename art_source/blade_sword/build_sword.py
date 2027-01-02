"""The sword of the Blade school: black steel with light in it.

    /Applications/Blender.app/Contents/MacOS/Blender --background \
        --python art_source/blade_sword/build_sword.py -- [picture.png]

writes schools/blade/shared/spirit_sword.glb and blade_sword.blend beside this file.
With a picture it also renders one, to look at.

The sword lies along +Y here, which is -Z in Godot: guard at 0, point at 1, pommel
below 0. Its flat sides look along Z. It is slender: the blade is hardly broader than
the one in the picture it was made after.

The game paints it itself (spirit_steel.gdshader), so each corner says what it is:
    UVMap.x   0 at the cutting edge, 1 at the middle of the blade
    UVMap.y   0 at the guard, 1 at the point
    Part.x    0 for the blade, 1 for guard, grip and pommel
    Part.y    1 where it is made of light
    Color     the way outward, for the dark outline
"""
import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
TARGET = os.path.join(ROOT, "schools", "blade", "shared", "spirit_sword.glb")

BLADE, HILT, LIGHT = 0, 1, 2

# Distance from the guard, half the width.
BLADE_LINE = [(0.05, 0.033), (0.10, 0.037), (0.20, 0.030), (0.35, 0.0265), (0.60, 0.0235),
              (0.80, 0.0205), (0.90, 0.0155), (0.96, 0.0085), (1.0, 0.0)]
BLADE_THICK = 0.009
# The right half of each plate, from the grip to the point: x, y.
SHOULDERS = [(0.0, 0.0), (0.031, 0.010), (0.036, 0.024), (0.047, 0.034), (0.042, 0.045), (0.046, 0.055),
             (0.041, 0.065), (0.044, 0.077), (0.039, 0.104), (0.024, 0.090), (0.0, 0.066)]
COLLAR = [(0.0, -0.040), (0.018, -0.036), (0.024, -0.019), (0.046, -0.010), (0.046, 0.010), (0.029, 0.020),
          (0.019, 0.040), (0.0, 0.062)]
GEM = [(0.0, -0.024), (0.0145, 0.002), (0.0, 0.028)]
# Light: a swallow's tail below the gem, then a thread down the blade.
INLAY = [(0.0, 0.092), (0.017, 0.068), (0.0155, 0.108), (0.0125, 0.225), (0.0062, 0.262), (0.0048, 0.45), (0.0, 0.86)]


class Mesh:
    def __init__(self):
        self.corners, self.faces, self.parts, self.groups = [], [], [], []
        self.group = 0

    def part(self):
        self.group += 1

    def add(self, points, part):
        start = len(self.corners)
        self.corners += [Vector(p) for p in points]
        self.faces.append(list(range(start, start + len(points))))
        self.parts.append(part)
        self.groups.append(self.group)

    def out(self, points, part, middle):
        """A face that looks away from `middle`."""
        points = [Vector(p) for p in points]
        normal = Vector((0, 0, 0))
        for n in range(len(points)):
            a, b = points[n], points[(n + 1) % len(points)]
            normal += a.cross(b)
        center = sum(points, Vector((0, 0, 0))) / len(points)
        if normal.dot(center - Vector(middle)) < 0:
            points.reverse()
        self.add(points, part)


def mirrored(half):
    return half + [(-x, y) for x, y in reversed(half) if x > 0]


def inset(border, by):
    """The border moved inward, each corner along the middle of its two sides."""
    area = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(border, border[1:] + border[:1]))
    turn = 1 if area > 0 else -1
    result = []
    for n, here in enumerate(border):
        here = Vector(here)
        before = (here - Vector(border[n - 1])).normalized()
        after = (Vector(border[(n + 1) % len(border)]) - here).normalized()
        way = Vector((-before.y - after.y, before.x + after.x)) * turn
        if way.length < 0.01:
            result.append(tuple(here))
            continue
        result.append(tuple(here + way.normalized() * by))
    return result


def plate(mesh, border, thick, rim, bevel, part):
    """A flat piece with both faces, cut out along `border`, with a slanted rim."""
    mesh.part()
    top = inset(border, bevel) if bevel else border
    for face in (1, -1):
        points = [(x, y, face * thick) for x, y in top]
        flat = Vector((0, 0, 0))
        for n in range(len(points)):
            flat += Vector(points[n]).cross(Vector(points[(n + 1) % len(points)]))
        if flat.z * face < 0:
            points.reverse()
        mesh.add(points, part)
    for n in range(len(border)):
        m = (n + 1) % len(border)
        a, b, c, d = border[n], border[m], top[m], top[n]
        side = Vector((b[0] - a[0], b[1] - a[1]))
        # Inward is where the top border lies, or to the left of the way round.
        area = sum(p[0] * q[1] - q[0] * p[1] for p, q in zip(border, border[1:] + border[:1]))
        inward = Vector((-side.y, side.x)).normalized() * (1 if area > 0 else -1)
        middle = Vector(((a[0] + b[0]) / 2 + inward.x, (a[1] + b[1]) / 2 + inward.y, 0))
        mesh.out([(*a, -rim), (*b, -rim), (*b, rim), (*a, rim)], part, middle)
        if bevel:
            for face in (1, -1):
                mesh.out([(*a, face * rim), (*b, face * rim), (*c, face * thick), (*d, face * thick)], part, middle * 1.0)


def gem(mesh, half, rim, thick, part):
    """A cut stone: its faces rise from the border to a point."""
    mesh.part()
    border = mirrored(half)
    top = (0.0, sum(y for _, y in border) / len(border))
    for face in (1, -1):
        for n in range(len(border)):
            a, b = border[n], border[(n + 1) % len(border)]
            mesh.out([(*a, face * rim), (*b, face * rim), (*top, face * thick)], part, (top[0], top[1], 0))


def blade(mesh):
    """Two cutting edges, a slope to each, and a flat between them."""
    mesh.part()
    for (y0, w0), (y1, w1) in zip(BLADE_LINE, BLADE_LINE[1:]):
        rows = []
        for y, w in ((y0, w0), (y1, w1)):
            t = BLADE_THICK * min(w / 0.03, 1.0)
            rows.append([(w, y, 0), (w * 0.55, y, t), (0, y, t * 0.82), (-w * 0.55, y, t), (-w, y, 0)])
        middle = (0, (y0 + y1) / 2, 0)
        for face in (1, -1):
            near = [(x, y, z * face) for x, y, z in rows[0]]
            far = [(x, y, z * face) for x, y, z in rows[1]]
            for n in range(4):
                points = [near[n], near[n + 1], far[n + 1], far[n]]
                if w1 == 0:
                    points = [near[n], near[n + 1], (0, y1, 0)]
                mesh.out(points, BLADE, middle)


def lathe(mesh, line, sides, part, along_x=0, turn=0.0):
    """Rings around a line. `line` has (distance, radius). Along X if `along_x` is 1 or -1."""
    mesh.part()
    rings = []
    for at, radius in line:
        ring = []
        for n in range(sides):
            angle = math.tau * n / sides + turn
            u, v = math.cos(angle) * radius, math.sin(angle) * radius
            ring.append((at * along_x, u + 0.001, v) if along_x else (u, at, v))
        rings.append(ring)
    for (a, ra), (b, rb), (at0, _), (at1, _) in zip(rings_with(rings), rings_with(rings)[1:], line, line[1:]):
        middle_at = (at0 + at1) / 2
        middle = (middle_at * along_x, 0.001, 0) if along_x else (0, middle_at, 0)
        for n in range(sides):
            m = (n + 1) % sides
            mesh.out([a[n], a[m], b[m], b[n]], part, middle)
    last, (end, _) = rings[-1], line[-1]
    inside = (end * along_x * 0.9, 0.001, 0) if along_x else (0, end + 0.01, 0)
    mesh.out(last, part, inside)


def rings_with(rings):
    return [(ring, 0) for ring in rings]


def grip(mesh):
    """Wound like a rope."""
    mesh.part()
    rings, sides, strands, turns = 23, 12, 3, 2.4
    start, end = -0.040, -0.262
    rows = []
    for r in range(rings):
        share = r / (rings - 1)
        y = start + (end - start) * share
        belly = 0.0145 + 0.0025 * math.sin(share * math.pi)
        row = []
        for n in range(sides):
            angle = math.tau * n / sides
            wound = math.cos(strands * angle - turns * math.tau * share * strands / 2)
            radius = belly * (1 + 0.17 * wound)
            row.append((math.cos(angle) * radius, y, math.sin(angle) * radius))
        rows.append(row)
    for r in range(rings - 1):
        middle = (0, (rows[r][0][1] + rows[r + 1][0][1]) / 2, 0)
        for n in range(sides):
            m = (n + 1) % sides
            mesh.out([rows[r][n], rows[r][m], rows[r + 1][m], rows[r + 1][n]], HILT, middle)


def pommel(mesh):
    """A disc with a spiral on both faces."""
    center, radius = -0.286, 0.026
    plate(mesh, [(math.cos(math.tau * n / 14) * radius, center + math.sin(math.tau * n / 14) * radius) for n in range(14)],
          0.012, 0.007, 0.005, HILT)
    mesh.part()
    steps, turns = 18, 1.55
    line = []
    for n in range(steps + 1):
        share = n / steps
        angle = share * turns * math.tau + 0.6
        far = 0.019 * (1 - share) + 0.003
        line.append((math.cos(angle) * far, math.sin(angle) * far, 0.0036 * (1 - share * 0.5)))
    for face in (1, -1):
        for a, b in zip(line, line[1:]):
            def side(p, k):
                away = math.hypot(p[0], p[1])
                return (p[0] * (1 + k * p[2] / away), center + p[1] * (1 + k * p[2] / away), face * 0.0116)
            top = [(p[0], center + p[1], face * 0.0155) for p in (a, b)]
            middle = ((a[0] + b[0]) / 2, center + (a[1] + b[1]) / 2, face * 0.0116)
            mesh.out([side(a, 1), side(b, 1), top[1], top[0]], HILT, middle)
            mesh.out([side(a, -1), side(b, -1), top[1], top[0]], HILT, middle)


def build():
    mesh = Mesh()
    blade(mesh)
    plate(mesh, mirrored(SHOULDERS), 0.013, 0.007, 0.0045, HILT)
    plate(mesh, mirrored(COLLAR), 0.018, 0.011, 0.0055, HILT)
    for side in (1, -1):
        lathe(mesh, [(0.038, 0.0105), (0.066, 0.0080), (0.136, 0.0070), (0.140, 0.0125), (0.147, 0.0150), (0.157, 0.0125), (0.165, 0.0060)],
              6, HILT, side, math.pi / 6)
    grip(mesh)
    pommel(mesh)
    gem(mesh, GEM, 0.0175, 0.024, LIGHT)
    plate(mesh, mirrored(INLAY), 0.0142, 0.0142, 0, LIGHT)
    return mesh


def get_ways(mesh):
    """Outward at each place: the middle of the faces that meet there."""
    sums = {}
    normals = []
    for face, group in zip(mesh.faces, mesh.groups):
        points = [mesh.corners[n] for n in face]
        normal = Vector((0, 0, 0))
        for n in range(len(points)):
            normal += points[n].cross(points[(n + 1) % len(points)])
        normal.normalize()
        normals.append(normal)
        for point in points:
            key = (group, *(round(c, 5) for c in point))
            sums[key] = sums.get(key, Vector((0, 0, 0))) + normal
    return sums


def to_object(mesh):
    data = bpy.data.meshes.new("SpiritSword")
    data.from_pydata(mesh.corners, [], mesh.faces)
    uv = data.uv_layers.new(name="UVMap")
    part_uv = data.uv_layers.new(name="Part")
    ways = data.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    sums = get_ways(mesh)
    for polygon, face, part, group in zip(data.polygons, mesh.faces, mesh.parts, mesh.groups):
        polygon.use_smooth = False
        for loop, corner in zip(polygon.loop_indices, face):
            place = mesh.corners[corner]
            across = 0.5
            if part == BLADE:
                across = {True: 0.0, False: 1.0 if abs(place.x) < 1e-6 else 0.5}[abs(place.z) < 1e-6 and abs(place.x) > 1e-6]
            # The exporter turns V over.
            uv.data[loop].uv = (across, 1.0 - max(min(place.y, 1.0), 0.0))
            part_uv.data[loop].uv = (0.0 if part == BLADE else 1.0, 0.0 if part == LIGHT else 1.0)
            way = sums[(group, *(round(c, 5) for c in place))]
            way = way.normalized() if way.length > 0.001 else Vector((0, 1, 0))
            if part == LIGHT:
                way = Vector((0, 0, 0))
            # As Godot sees it: X, then up, then toward the grip.
            ways.data[loop].color = (way.x * 0.5 + 0.5, way.z * 0.5 + 0.5, -way.y * 0.5 + 0.5, 1.0)
    data.color_attributes.active_color = ways
    thing = bpy.data.objects.new("SpiritSword", data)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def show(thing, path):
    """A picture, with paints that stand in for those of the game."""
    dark = bpy.data.materials.new("steel")
    dark.use_nodes = True
    shader = dark.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (0.03, 0.032, 0.038, 1)
    shader.inputs["Metallic"].default_value = 0.6
    shader.inputs["Roughness"].default_value = 0.42
    light = bpy.data.materials.new("light")
    light.use_nodes = True
    shader = light.node_tree.nodes["Principled BSDF"]
    shader.inputs["Emission Color"].default_value = (1, 1, 1, 1)
    shader.inputs["Emission Strength"].default_value = 2.5
    thing.data.materials.append(dark)
    thing.data.materials.append(light)
    for polygon in thing.data.polygons:
        polygon.material_index = 1 if thing.data.uv_layers["Part"].data[polygon.loop_start].uv.y < 0.5 else 0
    scene = bpy.context.scene
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 1.45
    camera.location = (0, 0.33, 3)
    camera.rotation_euler = (0, 0, math.pi)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for place, power in (((-1.5, -0.6, 2.5), 90), ((1.8, 1.6, 1.5), 60)):
        lamp = bpy.data.objects.new("Lamp", bpy.data.lights.new("Lamp", "AREA"))
        lamp.data.energy = power
        lamp.data.size = 1.5
        lamp.location = place
        lamp.rotation_euler = (Vector((0, 0.3, 0)) - Vector(place)).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(lamp)
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.1, 0.115, 0.14, 1)
    scene.world = world
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.render.resolution_x, scene.render.resolution_y = 600, 1100
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    thing = to_object(build())
    bpy.ops.object.select_all(action="DESELECT")
    thing.select_set(True)
    bpy.ops.export_scene.gltf(filepath=TARGET, export_format="GLB", use_selection=True, export_yup=True, export_normals=True,
                              export_materials="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(HERE, "blade_sword.blend"), compress=True)
    thing.data.calc_loop_triangles()
    print("SWORD triangles", len(thing.data.loop_triangles))
    extra = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if extra:
        show(thing, extra[0])


main()
