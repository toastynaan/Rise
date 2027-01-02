"""The colours of the player's dead, and the shading that is baked into them.

Black is the body, green is the fire in it. The bones are ash, so that a skull can be
read from far away. Fire is whatever has a glow: the game paints it (raised_body.gdshader)
and only looks at how bright the green is here.
"""
import math

from mathutils import Vector
from mathutils.bvhtree import BVHTree

from body_kit import linear

BONE, BONE_LIT, BONE_DARK = "2C3733", "47554E", "18211E"
INK = "050708"
IRON, IRON_LIT, IRON_EDGE = "14191C", "242D31", "4C5C58"
CLOTH, CLOTH_LIT, CLOTH_GREEN = "0E1316", "192225", "0D221B"
LEATHER, LEATHER_LIT = "1E1A17", "3A3129"
BRONZE, BRONZE_LIT = "6A5533", "A08350"
FIRE, FIRE_HOT, FIRE_DEEP = "12DB8C", "86FFC8", "0A6B47"

## Parts that stand still against each other shade each other. Arms and legs move.
_STILL = ("pelvis", "chest", "head")
_RAYS = 22
_REACH = 0.20
_DARKEST = 0.30
## How far the fire lights what is beside it, and how much of its green it leaves there.
_LIGHT = 0.020
_MOST_LIGHT = 0.055


def _rays():
    """Directions over half a ball around +Z, spread evenly."""
    made = []
    for n in range(_RAYS):
        z = math.sqrt(1 - (n + 0.5) / _RAYS)
        a, flat = n * 2.39996, math.sqrt(1 - z * z)
        made.append(Vector((math.cos(a) * flat, math.sin(a) * flat, z)))
    return made


def bake(meshes):
    """Darkens every corner that sees little sky, and lets the fire shine on what is
    close to it. `meshes` are the parts by name, all in one place."""
    groups = [[name for name in _STILL if name in meshes]] + [[name] for name in meshes if name not in _STILL]
    rays = _rays()
    fire_tone = Vector(linear(FIRE)[:3])
    for names in groups:
        points, faces, fires = [], [], []
        for name in names:
            mesh = meshes[name]
            mesh.normal_update()
            loose = mesh.loops.layers.uv["flop"]
            first = len(points)
            mesh.verts.index_update()
            points += [v.co.copy() for v in mesh.verts]
            for face in mesh.faces:
                faces.append([first + v.index for v in face.verts])
                if face.loops[0][loose].uv[1] > 0.01:
                    fires.append((face.calc_center_median(), face.calc_area()))
        tree = BVHTree.FromPolygons(points, faces)
        for name in names:
            _bake_part(meshes[name], tree, rays, fires, fire_tone)


def _bake_part(mesh, tree, rays, fires, fire_tone):
    paint, loose = mesh.loops.layers.float_color["paint"], mesh.loops.layers.uv["flop"]
    known = {}
    for face in mesh.faces:
        if face.loops[0][loose].uv[1] > 0.01:
            continue
        for loop in face.loops:
            normal = loop.vert.normal if face.smooth else face.normal
            key = (loop.vert, -1 if face.smooth else face)
            if key not in known:
                known[key] = _look_around(loop.vert.co, normal, tree, rays, fires)
            shade, light = known[key]
            # A little more light from above than there is, as it is painted.
            shade *= 0.86 + 0.26 * max(normal.z, 0.0)
            tone = Vector(loop[paint][:3]) * shade + fire_tone * light
            loop[paint] = (*[min(part, 1.0) for part in tone], 1.0)


def _look_around(place, normal, tree, rays, fires):
    turn = normal.to_track_quat("Z", "Y").to_matrix() if normal.length > 0.5 else None
    if turn is None:
        return 1.0, 0.0
    start = place + normal * 0.004
    hidden = 0.0
    for ray in rays:
        _, _, _, far = tree.ray_cast(start, turn @ ray, _REACH)
        if far is not None:
            hidden += 1.0 - far / _REACH * 0.6
    light = 0.0
    for middle, size in fires:
        way = middle - place
        far = way.length_squared
        if far < 0.09 and far > 1e-8:
            light += size * max(normal.dot(way.normalized()), 0.0) / (far + 0.0015)
    return 1.0 - (1.0 - _DARKEST) * min(hidden / len(rays) * 1.15, 1.0), min(light * _LIGHT * 6.0, _MOST_LIGHT)
