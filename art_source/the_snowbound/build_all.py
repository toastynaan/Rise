"""Builds the Snowbound from nothing: model, skeleton, clips and textures.

    cd art_source/the_snowbound
    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build_all.py
    ... -- model        only the model, or -- drawings for only the textures

The joints, the skeleton and most clips are the Risen's, from
art_source/the_risen_crewneck/. The helpers that join surfaces (parts.py) and
draw lines (drawing.py) are the Kindled's, from art_source/the_kindled/.
After a new clip or bone, also run: godot --headless -s tools/build_risen.gd
"""
import os
import sys

import bpy

sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.normpath(os.path.join(HERE, "../the_kindled")), os.path.normpath(os.path.join(HERE, "../the_risen_crewneck"))]
FOLDER = os.path.normpath(os.path.join(HERE, "../../assets/characters/the_snowbound"))

import animate  # noqa: E402
import board  # noqa: E402
import board_paint  # noqa: E402
import boots  # noqa: E402
import clips_board  # noqa: E402
import clothes  # noqa: E402
import export  # noqa: E402
import rig as skeleton  # noqa: E402
import sheet  # noqa: E402
import sheet_bones  # noqa: E402
import sheet_paint  # noqa: E402
from parts import Parts  # noqa: E402

OWN_CLIPS = [("slide-loop", clips_board.ride, 0.8), ("show-loop", clips_board.show, 4.8)]


def build_model():
    for one in list(bpy.data.objects):
        bpy.data.objects.remove(one)
    body, eyes = Parts(), Parts()
    for part in (clothes, boots, board, sheet):
        part.build(body)
    sheet.build_eyes(eyes)
    objects = [body.to_object("Body"), eyes.to_object("Eyes")]
    rig = skeleton.build(objects)
    sheet_bones.change(rig)
    animate.CLIPS = [clip for clip in animate.CLIPS if clip[0] not in [own[0] for own in OWN_CLIPS]] + OWN_CLIPS
    animate.build(rig)
    export.save(rig, objects, os.path.join(FOLDER, "the_snowbound.glb"), os.path.join(HERE, "the_snowbound.blend"), True)
    print("triangles:", len(objects[0].data.polygons), "bones:", len([b for b in rig.data.bones if b.use_deform]))


os.makedirs(FOLDER, exist_ok=True)
if "drawings" not in sys.argv:
    build_model()
if "model" not in sys.argv:
    sheet_paint.draw(FOLDER)
    board_paint.draw(FOLDER)
