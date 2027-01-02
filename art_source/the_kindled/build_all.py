"""Builds the Kindled from nothing: model, skeleton, clips and textures.

    cd art_source/the_kindled
    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build_all.py
    ... -- model        only the model, or -- drawings for only the two textures

The joints, the skeleton and all clips are the Risen's, from
art_source/the_risen_crewneck/. A clip that changes there is new here after the
next build.
"""
import os
import sys

import bpy

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.normpath(os.path.join(HERE, "../the_risen_crewneck"))]
FOLDER = os.path.normpath(os.path.join(HERE, "../../assets/characters/the_kindled"))

import animate  # noqa: E402
import cloak  # noqa: E402
import cloak_bones  # noqa: E402
import cloth_paint  # noqa: E402
import emblem  # noqa: E402
import export  # noqa: E402
import head  # noqa: E402
import limbs  # noqa: E402
import rig as skeleton  # noqa: E402
from parts import Parts  # noqa: E402


def build_model():
    for one in list(bpy.data.objects):
        bpy.data.objects.remove(one)
    body, eyes = Parts(), Parts()
    for part in (limbs, head, cloak):
        part.build(body)
    head.build_eyes(eyes)
    objects = [body.to_object("Body"), eyes.to_object("Eyes")]
    rig = skeleton.build(objects)
    cloak_bones.change(rig)
    animate.build(rig)
    export.save(rig, objects, os.path.join(FOLDER, "the_kindled.glb"), os.path.join(HERE, "the_kindled.blend"), True)
    print("triangles:", len(objects[0].data.polygons), "bones:", len([b for b in rig.data.bones if b.use_deform]))


os.makedirs(FOLDER, exist_ok=True)
if "drawings" not in sys.argv:
    build_model()
if "model" not in sys.argv:
    emblem.draw(FOLDER)
    cloth_paint.draw(FOLDER)
