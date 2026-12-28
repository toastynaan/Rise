"""Builds the Risen from nothing: model, skeleton, clips, .blend and .glb.

In Blender's Text Editor: open this file and press Run Script. It empties the
open scene first. Edit the numbers in the other files, then run it again.
"""
import importlib
import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(bpy.path.abspath(globals().get("__file__", ""))))
MODULES = [
    "palette", "layout", "mesh_kit", "skull", "hands", "sneakers", "sweater", "trousers", "necklace", "assemble", "preview",
    "rig", "curves", "pose", "clips_ground", "clips_air", "clips_moves", "clips_upper", "clips_death", "animate", "export",
]


def _load():
    sys.dont_write_bytecode = True
    if HERE not in sys.path:
        sys.path.insert(0, HERE)
    # Forget old versions, so that an edit counts without a restart.
    for name in MODULES:
        sys.modules.pop(name, None)
    return {name: importlib.import_module(name) for name in MODULES}


def _clear():
    for group in (bpy.data.objects, bpy.data.meshes, bpy.data.armatures, bpy.data.actions, bpy.data.materials, bpy.data.lights, bpy.data.cameras):
        for one in list(group):
            group.remove(one)


def main():
    kit = _load()
    _clear()
    body, eyes = kit["assemble"].build_body(), kit["assemble"].build_eyes()
    kit["preview"].set_up()
    body.data.materials.append(bpy.data.materials["RisenBody"])
    eyes.data.materials.append(bpy.data.materials["RisenEyes"])
    rig = kit["rig"].build([body, eyes])
    kit["animate"].build(rig)
    kit["export"].save(rig, [body, eyes])
    print("triangles:", len(body.data.polygons), "bones:", len(rig.data.bones), "clips:", len(bpy.data.actions))


main()
