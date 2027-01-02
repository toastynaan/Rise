"""What the Necromancy attacks throw and raise: a skull, a spear, a shard, a hand
and an arrow. Black bone with green fire in the cracks. See build.py.

Each is one mesh around its own middle. Whatever flies points along +Y here, which
is -Z in Godot. The hand stands up from the floor at z = 0. The paint is in the
colours, and the second number of the UV says how much a point glows.
"""
import math
import os

import bmesh
import bpy
from mathutils import Vector

import body_kit
from body_kit import Body, blade, box, limb, loft, ring, spike, turned
from dead_paint import FIRE, FIRE_HOT

## What flies is blacker than the bodies, so that only its fire is seen.
BONE, BONE_DARK, SOCKET, IRON_EDGE = "2A3331", "161C1C", "050708", "52645E"

PART = "prop"


def _begin(name):
    thing = Body(name)
    thing.part(PART, (0, 0, 0))
    return thing


def _save(thing):
    for group in (bpy.data.objects, bpy.data.meshes, bpy.data.materials):
        for one in list(group):
            group.remove(one)
    mesh = thing.meshes[PART]
    bmesh.ops.triangulate(mesh, faces=mesh.faces)
    data = bpy.data.meshes.new(thing.name)
    mesh.to_mesh(data)
    data.color_attributes.active_color_index = 0
    data.color_attributes.render_color_index = 0
    data.materials.append(bpy.data.materials.new("paint"))
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(thing.name, data))
    os.makedirs(body_kit.GAME_FOLDER, exist_ok=True)
    path = os.path.join(body_kit.GAME_FOLDER, thing.name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=False, export_yup=True, export_normals=True,
        export_tangents=False, export_texcoords=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        export_animations=False, export_skins=False, export_morph=False)
    print(f"{thing.name}: {len(data.polygons)} triangles, saved {path}")


def skull():
    """The Skull Bomb: a horned skull, 0.5 m across, that burns from inside."""
    thing, r = _begin("skull"), 0.20
    add = lambda shape, color, glow=0.0: thing.add(PART, shape, color, glow=glow)
    pair = lambda shape, color, glow=0.0: thing.add_pair(PART, shape, color, glow=glow)
    add(loft([ring((0, r * 0.1, -r * 0.45), r * 0.68, r * 0.84), ring((0, 0, r * 0.05), r * 1.02, r * 1.10), ring((0, -r * 0.1, r * 0.62), r * 0.96, r * 1.06), ring((0, -r * 0.14, r * 1.05), r * 0.42, r * 0.5)]), lambda band, at: BONE if at.z > r * 0.5 else BONE_DARK)
    # Cracks over the crown, with the fire in them.
    for a, b, c in (((0.1, 0.75, 0.86), (-0.12, 0.3, 1.09), (0.1, -0.3, 1.07)), ((-0.12, 0.3, 1.09), (-0.55, 0.2, 0.92), (-0.8, 0.0, 0.62)), ((0.1, -0.3, 1.07), (0.5, -0.45, 0.9), (0.72, -0.5, 0.55))):
        add(limb([(Vector(a) * r, r * 0.045), (Vector(b) * r, r * 0.06), (Vector(c) * r, r * 0.02)], 4), FIRE_HOT, 0.95)
    pair(box((r * 0.42, r * 0.98, r * 0.08), (r * 0.58, r * 0.26, r * 0.48), turned(y=-24, z=-14)), SOCKET)
    pair(box((r * 0.42, r * 1.10, r * 0.07), (r * 0.46, r * 0.14, r * 0.32), turned(y=-24, z=-14)), FIRE_HOT, 1.0)
    add(spike((0, r * 1.08, -r * 0.36), (0, r * 1.05, -r * 0.05), r * 0.14, 3), FIRE, 0.9)
    pair(box((r * 0.64, r * 0.74, -r * 0.27), (r * 0.44, r * 0.48, r * 0.22), turned(y=16, z=-24)), BONE)
    pair(box((r * 0.40, r * 1.06, r * 0.44), (r * 0.72, r * 0.30, r * 0.18), turned(y=-22, z=-12)), BONE)
    add(box((0, r * 0.66, -r * 0.72), (r * 0.84, r * 0.56, r * 0.42)), FIRE, 0.95)
    for n in range(5):
        x = (n - 2) * r * 0.20
        add(spike((x, r * 1.02, -r * 0.44), (x, r * 1.02, -r * 0.74), r * 0.095, 3), BONE)
        add(spike((x + r * 0.05, r * 0.98, -r * 1.04), (x + r * 0.05, r * 1.0, -r * 0.76), r * 0.09, 3), BONE)
    add(loft([ring((0, r * 0.52, -r * 1.36), r * 0.26, r * 0.36, 6), ring((0, r * 0.52, -r * 1.12), r * 0.54, r * 0.60, 6), ring((0, r * 0.46, -r * 0.92), r * 0.64, r * 0.62, 6)]), BONE_DARK)
    # Short horns that sweep back.
    pair(limb([((r * 0.7, -r * 0.05, r * 0.55), r * 0.26), ((r * 1.3, -r * 0.35, r * 0.95), r * 0.20), ((r * 1.45, -r * 0.95, r * 1.45), r * 0.02)], 5), lambda band, at: IRON_EDGE if band == 1 else BONE_DARK)
    _save(thing)


def bone_spear():
    """1.9 m of one long black bone, split to a point, with thorns that lean back."""
    thing = _begin("bone_spear")
    add = lambda shape, color, glow=0.0: thing.add(PART, shape, color, glow=glow)
    add(limb([((0, -0.95, 0), 0.016), ((0.012, -0.55, 0.01), 0.040), ((-0.008, -0.05, -0.006), 0.050), ((0, 0.36, 0), 0.066)], 6), lambda band, at: BONE if band == 1 else BONE_DARK)
    # The head: four long splinters around a core of fire.
    add(spike((0, 0.30, 0), (0, 0.92, 0), 0.062, 5), FIRE_HOT, 1.0)
    for n in range(4):
        a = math.tau * (n + 0.5) / 4
        out = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-math.sin(a), 0, math.cos(a))) * 0.042
        root, far = Vector((0, 0.26, 0)) + out * 0.052, Vector((0, 0.95 - 0.07 * (n % 2), 0)) + out * 0.010
        mid = root.lerp(far, 0.34) + out * 0.045
        add(blade([root - side, root + side, mid + side * 0.9, far, mid - side * 0.9], mid + out * 0.012, 0.012), BONE if n % 2 else IRON_EDGE)
    for n, y in enumerate((0.20, 0.02, -0.18, -0.40)):
        a = n * 2.1
        out = Vector((math.cos(a), 0, math.sin(a)))
        add(spike(Vector((0, y, 0)) + out * 0.03, Vector((0, y - 0.19, 0)) + out * 0.17, 0.026), BONE)
        # A crack full of fire across from each thorn.
        add(limb([(Vector((0, y + 0.09, 0)) - out * 0.046, 0.008), (Vector((0, y, 0)) - out * 0.054, 0.014), (Vector((0, y - 0.10, 0)) - out * 0.042, 0.005)], 4), FIRE, 0.9)
    _save(thing)


def bone_shard():
    """A splinter, 0.5 m long: one dark side, one bright edge."""
    thing = _begin("bone_shard")
    add = lambda shape, color, glow=0.0: thing.add(PART, shape, color, glow=glow)
    add(blade([(0, 0.30, 0.01), (0.058, 0.06, 0), (0.040, -0.14, 0.01), (0.008, -0.22, 0), (-0.030, -0.12, 0), (-0.046, 0.04, 0.01)], (0.004, 0.02, 0), 0.034), lambda band, at: BONE if at.x > 0 else BONE_DARK)
    add(limb([((-0.006, 0.20, 0.022), 0.005), ((0.006, 0.05, 0.036), 0.010), ((-0.004, -0.12, 0.022), 0.004)], 4), FIRE_HOT, 1.0)
    add(limb([((-0.006, 0.20, -0.016), 0.005), ((0.006, 0.05, -0.036), 0.010), ((-0.004, -0.12, -0.020), 0.004)], 4), FIRE, 1.0)
    _save(thing)


def grave_hand():
    """A hand as tall as a man's chest: forearm, palm, and fingers that hook forward."""
    thing = _begin("grave_hand")
    add = lambda shape, color, glow=0.0: thing.add(PART, shape, color, glow=glow)
    # Two bones with fire between them.
    add(limb([((-0.075, 0, -0.25), 0.050), ((-0.085, -0.01, 0.15), 0.036), ((-0.055, 0, 0.56), 0.052)], 6), BONE_DARK)
    add(limb([((0.075, 0.01, -0.25), 0.044), ((0.080, 0.02, 0.15), 0.032), ((0.055, 0.01, 0.56), 0.048)], 6), BONE)
    add(limb([((0, 0, -0.15), 0.046), ((0, 0.005, 0.20), 0.030), ((0, 0, 0.55), 0.050)], 5), FIRE, 0.7)
    add(loft([ring((0, 0, 0.53), 0.10, 0.055, 7), ring((0, 0.01, 0.64), 0.155, 0.065, 7), ring((0, 0.03, 0.76), 0.165, 0.055, 7)]), BONE_DARK)
    add(limb([((0, 0.085, 0.60), 0.014), ((0.01, 0.100, 0.69), 0.030), ((0, 0.085, 0.77), 0.012)], 4), FIRE_HOT, 0.9)
    for n in range(4):
        x = -0.125 + 0.083 * n
        long = (0.88, 1.0, 0.97, 0.80)[n]
        a = Vector((x, 0.03, 0.75))
        b = Vector((x * 1.35, 0.02, 0.75 + 0.20 * long))
        c = Vector((x * 1.50, 0.13, 0.75 + 0.33 * long))
        tip = Vector((x * 1.35, 0.33, 0.75 + 0.24 * long))
        add(limb([(a, 0.032), (b, 0.029)], 5), BONE)
        add(limb([(b, 0.034), (c, 0.026)], 5), BONE_DARK)
        add(spike(c, tip, 0.030), IRON_EDGE)
        add(box(b, (0.050, 0.050, 0.030)), FIRE, 0.8)
    add(limb([((0.13, 0.03, 0.62), 0.036), ((0.27, 0.07, 0.72), 0.030)], 5), BONE)
    add(spike((0.27, 0.07, 0.71), (0.26, 0.28, 0.84), 0.032), IRON_EDGE)
    _save(thing)


def dead_arrow():
    """The archer's arrow: a thin black shaft, a burning head, three ragged feathers."""
    thing = _begin("dead_arrow")
    add = lambda shape, color, glow=0.0: thing.add(PART, shape, color, glow=glow)
    add(limb([((0, -0.48, 0), 0.012), ((0, 0.34, 0), 0.014)], 5), BONE_DARK)
    add(blade([(0, 0.62, 0), (0.055, 0.34, 0), (0, 0.39, 0), (-0.055, 0.34, 0)], (0, 0.44, 0), 0.020), FIRE_HOT, 1.0)
    for n in range(3):
        a = math.tau * n / 3
        out = Vector((math.cos(a), 0, math.sin(a)))
        add(blade([Vector((0, -0.24, 0)), Vector((0, -0.34, 0)) + out * 0.065, Vector((0, -0.56, 0)) + out * 0.085, Vector((0, -0.46, 0))], Vector((0, -0.40, 0)) + out * 0.035, 0.005), FIRE, 0.8)
    _save(thing)


PROPS = [skull, bone_spear, bone_shard, grave_hand, dead_arrow]
