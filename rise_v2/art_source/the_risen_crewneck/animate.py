"""Puts every clip on the rig as a Blender action.

A name that ends in "-loop" makes Godot play the clip in a loop.
"""
import bpy

import clips_air
import clips_death
import clips_ground
import clips_moves
import clips_upper
from pose import Pose

FPS = 60
## A key on every second frame. Blender smooths what is between.
STEP = 2
## Name, function and length in seconds.
CLIPS = [
    ("idle-loop", clips_ground.idle, 4.8),
    ("jog-loop", clips_ground.jog, 0.6),
    ("run-loop", clips_ground.run, 0.6),
    ("fidget_neck", clips_ground.fidget_neck, 2.4),
    ("fidget_hand", clips_ground.fidget_hand, 3.4),
    ("rise-loop", clips_air.rise, 0.8),
    ("fall-loop", clips_air.fall, 0.8),
    ("slide-loop", clips_moves.slide, 0.8),
    ("dash-loop", clips_moves.dash, 0.4),
    ("surf-loop", clips_moves.surf, 1.6),
    ("cast_right", clips_upper.cast_right, 0.5),
    ("cast_left", clips_upper.cast_left, 0.5),
    ("cast_slash", clips_upper.cast_slash, 0.5),
    ("cast_both", clips_upper.cast_both, 0.8),
    ("hurt", clips_upper.hurt, 0.4),
    ("death", clips_death.death, 2.0),
]


def build(rig):
    bpy.context.scene.render.fps = FPS
    rig.animation_data_create()
    for name, function, seconds in CLIPS:
        _bake(rig, name, function, seconds)


def _bake(rig, name, function, seconds):
    old = bpy.data.actions.get(name)
    if old is not None:
        bpy.data.actions.remove(old)
    for bone in rig.pose.bones:
        bone.matrix_basis.identity()
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    rig.animation_data.action = action
    last = round(seconds * FPS)
    turns = {}
    for frame in range(0, last + 1, STEP):
        pose = Pose()
        function(frame / last, pose)
        pose.write(rig, frame, turns)
    action.use_frame_range = True
    action.frame_start, action.frame_end = 0, last
    action.use_cyclic = name.endswith("-loop")
