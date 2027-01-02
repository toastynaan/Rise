"""Builds the view behind the main menu: a ruined castle on a hill across the
valley, floating islands, and a ledge with an old tree close by.

  /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build_all.py

It writes assets/menu/vista.glb. The game gives each object a material by its
name, and grows leaves at every empty: see scripts/menu/vista.gd.
"""
import math
import os
import random
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import castle
import near
from shapes import Model, boulder, mass, ruin_top, wall

OUT = os.path.join(HERE, "..", "..", "assets", "menu", "vista.glb")
## x, y, height of the top, reach, depth.
ISLANDS = [(-14.0, 92.0, 25.0, 5.6, 11.0), (-26.0, 104.0, 17.0, 3.8, 8.5), (4.0, 150.0, 47.0, 3.0, 6.0), (47.0, 96.0, 36.0, 9.0, 17.0), (62.0, 112.0, 27.0, 3.0, 6.0), (76.0, 120.0, 45.0, 5.0, 10.0), (-52.0, 150.0, 40.0, 6.0, 12.0), (-3.0, 112.0, 13.0, 1.9, 4.0)]
## Land on the far side of the valley, in the haze.
FAR = [(-74.0, 216.0, 46.0, 24.0, -14.0), (-20.0, 240.0, 40.0, 20.0, -20.0), (110.0, 200.0, 40.0, 26.0, -10.0), (60.0, 250.0, 50.0, 20.0, -6.0), (-120.0, 190.0, 34.0, 26.0, 2.0)]


def build_islands(model):
    for n, (x, y, top, reach, deep) in enumerate(ISLANDS):
        mass(model, (x, y), (reach, reach * 0.8), top, top - deep, 40 + n, sides=48, rows=12, point=True, bump=reach * 0.14, crags=0.30)
        if reach > 5.0:
            wall(model, (x - reach * 0.5, y), (x + reach * 0.1, y), top - 0.2, reach * 0.62, 0.7, [(reach * 0.3, reach * 0.26, 0.1, reach * 0.26)], ruin_top(n, reach * 0.3), n, step=0.5)


def build_far(model):
    for n, (x, y, wide, deep, top) in enumerate(FAR):
        mass(model, (x, y), (wide, deep), top, -70.0, 60 + n, sides=90, rows=12, waist=0.85, bump=5.0)


def add_falls():
    """Each fall is a strip that bends over the edge. Its UV is the share across
    and the meters down. The vertex colour holds width / 10 and a luck number."""
    falls = castle.FALLS + [(-62.0, 192.4, -14.0, 6.0), (-84.0, 193.0, -14.0, 4.0), (-14.6, 45.2, -3.0, 2.0), (98.0, 174.4, -10.0, 7.0)]
    verts, faces, uvs, colors = [], [], [], []
    luck = random.Random(4)
    across, rows = 6, 26
    for x, y, top, width in falls:
        first, own, down = len(verts), luck.random(), 0.0
        place = (y + 3.4, top + 0.5)
        for row in range(rows + 1):
            share = row / rows
            # Over the edge it goes forward, then it only falls.
            at = (y + 3.4 - 5.4 * min(share * 4.0, 1.0) ** 0.8, top + 0.5 - max(share - 0.10, 0.0) ** 1.35 * 62.0)
            down += math.hypot(at[0] - place[0], at[1] - place[1])
            place = at
            for k in range(across + 1):
                side = k / across
                wide = width * (1.0 + share * 0.35)
                verts.append((x + (side - 0.5) * wide, at[0] - 0.7 * math.sin(math.pi * side), at[1]))
                uvs.append((side, down))
                colors.append((width / 10.0, own, share, 1.0))
        for row in range(rows):
            for k in range(across):
                a = first + row * (across + 1) + k
                faces.append((a, a + 1, a + across + 2, a + across + 1))
    mesh = bpy.data.meshes.new("Falls")
    mesh.from_pydata(verts, [], faces)
    layer, paint = mesh.uv_layers.new(name="UVMap"), mesh.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
    for loop in mesh.loops:
        # The export turns V around, so it is turned here too.
        layer.data[loop.index].uv = (uvs[loop.vertex_index][0], 1.0 - uvs[loop.vertex_index][1])
        paint.data[loop.index].color = colors[loop.vertex_index]
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("Falls", mesh))


def add_leaves():
    """Empties at every place where leaves grow. Their size is how far they reach."""
    places = [(kind, place) for kind, all_places in near.LEAVES.items() for place in all_places]
    luck = random.Random(12)
    terraces = [(26.0, 112.0, 35.0, 21.0, castle.LOW, 34), (27.0, 132.0, 33.0, 18.0, castle.MIDDLE, 20), (64.0, 120.0, 17.0, 13.0, -6.0, 12), (-10.0, 128.0, 13.0, 10.0, -7.0, 9)]
    for x, y, rx, ry, top, count in terraces:
        for n in range(count):
            a = luck.uniform(math.pi * 1.02, math.pi * 1.98)
            share = luck.uniform(0.80, 1.0)
            reach = luck.uniform(0.9, 2.5)
            places.append(("far", (x + math.cos(a) * rx * share, y + math.sin(a) * ry * share, top + reach * 0.25, reach)))
    for x, y, top, reach, _ in ISLANDS:
        for n in range(3):
            places.append(("far", (x + luck.uniform(-0.6, 0.6) * reach, y - reach * 0.4, top + reach * 0.14, reach * luck.uniform(0.16, 0.30))))
    for n, (kind, (x, y, z, reach)) in enumerate(places):
        thing = bpy.data.objects.new("%s_%03d" % (kind, n), None)
        thing.location = (x, y, z)
        thing.scale = (reach, reach, reach)
        bpy.context.scene.collection.objects.link(thing)


bpy.ops.wm.read_factory_settings(use_empty=True)
for name, builders in [("Castle", [castle.build]), ("Near", [near.build_ledge]), ("Grass", [near.build_grass]), ("Ruins", [near.build_ruins]), ("Tree", [near.build_tree]), ("Islands", [build_islands]), ("Far", [build_far])]:
    model = Model()
    for build in builders:
        build(model)
    thing = model.to_object(name)
    print("vista", name, len(thing.data.polygons), "faces")
add_falls()
add_leaves()
os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_animations=False, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="NONE")
