"""The skeleton. Two kinds of bones:

  Bones that move the mesh. Only these reach the game.
  ctrl_ bones, for animating by hand. Move ctrl_foot.L and the whole leg
  follows. ctrl_knee.L is what the knee points at.
"""
import math

import bpy
from mathutils import Vector

import hands
import layout

NAME = "TheRisen"
FINGERS = ["thumb", "index", "middle", "ring", "little"]
SIDES = {".L": 1, ".R": -1}


def build(objects):
    data = bpy.data.armatures.new(NAME)
    rig = bpy.data.objects.new(NAME, data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    _add_middle(data)
    for letter, side in SIDES.items():
        _add_side(data, letter, side)
    bpy.ops.object.mode_set(mode="POSE")
    for letter in SIDES:
        _add_leg_control(rig, letter)
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    bpy.ops.object.mode_set(mode="OBJECT")
    for body in objects:
        body.parent = rig
        body.modifiers.new("Armature", "ARMATURE").object = rig
    _set_pole_angles(rig)
    return rig


def _add_bone(data, name, head, tail, parent=None, is_control=False):
    bone = data.edit_bones.new(name)
    bone.head, bone.tail = head, tail
    bone.use_deform = not is_control
    if parent is not None:
        bone.parent = data.edit_bones[parent]
    return bone


def _add_middle(data):
    _add_bone(data, "root", (0, 0, 0), (0, 0.15, 0))
    _add_bone(data, "hips", layout.HIPS, layout.SPINE, "root")
    _add_bone(data, "spine", layout.SPINE, layout.CHEST, "hips")
    _add_bone(data, "chest", layout.CHEST, layout.NECK, "spine")
    _add_bone(data, "neck", layout.NECK, layout.HEAD, "chest")
    _add_bone(data, "head", layout.HEAD, layout.HEAD_TOP, "neck")
    _add_bone(data, "jaw", layout.JAW, layout.JAW_TIP, "head")
    _add_bone(data, "chain", layout.CHAIN_TOP, layout.PENDANT, "chest")
    _add_bone(data, "pendant", layout.PENDANT, layout.PENDANT_TIP, "chain")
    _add_bone(data, "hem_front", (0, -0.115, 1.05), (0, -0.135, 0.955), "hips")
    _add_bone(data, "hem_back", (0, 0.130, 1.05), (0, 0.150, 0.955), "hips")


def _add_side(data, letter, side):
    at = lambda place: Vector((place.x * side, place.y, place.z))
    _add_bone(data, "shoulder" + letter, at(layout.COLLAR_BONE), at(layout.SHOULDER), "chest")
    _add_bone(data, "upper_arm" + letter, at(layout.SHOULDER), at(layout.ELBOW), "shoulder" + letter)
    _add_bone(data, "forearm" + letter, at(layout.ELBOW), at(layout.WRIST), "upper_arm" + letter)
    joints = hands.finger_joints()
    _add_bone(data, "hand" + letter, at(layout.WRIST), at(joints["middle"][0]), "forearm" + letter)
    for finger in FINGERS:
        places = joints[finger]
        _add_bone(data, finger + "_1" + letter, at(places[0]), at(places[1]), "hand" + letter)
        _add_bone(data, finger + "_2" + letter, at(places[1]), at(places[3]), finger + "_1" + letter)
    _add_bone(data, "thigh" + letter, at(layout.THIGH), at(layout.KNEE), "hips")
    _add_bone(data, "shin" + letter, at(layout.KNEE), at(layout.ANKLE), "thigh" + letter)
    _add_bone(data, "foot" + letter, at(layout.ANKLE), at(layout.BALL), "shin" + letter)
    _add_bone(data, "toe" + letter, at(layout.BALL), at(layout.TOE), "foot" + letter)
    _add_bone(data, "pocket" + letter, at(layout.POCKET), at(layout.POCKET - Vector((0, 0, 0.12))), "thigh" + letter)
    _add_bone(data, "ctrl_foot" + letter, at(layout.ANKLE), at(layout.BALL), "root", True)
    _add_bone(data, "ctrl_knee" + letter, at(layout.KNEE + Vector((0, -0.6, 0))), at(layout.KNEE + Vector((0, -0.7, 0))), "root", True)


def _add_leg_control(rig, letter):
    reach = rig.pose.bones["shin" + letter].constraints.new("IK")
    reach.name = "Leg"
    reach.target = reach.pole_target = rig
    reach.subtarget = "ctrl_foot" + letter
    reach.pole_subtarget = "ctrl_knee" + letter
    reach.chain_count = 2
    reach.use_stretch = False
    turn = rig.pose.bones["foot" + letter].constraints.new("COPY_ROTATION")
    turn.target = rig
    turn.subtarget = "ctrl_foot" + letter


def _set_pole_angles(rig):
    """Finds the angle at which the legs at rest stay where they were drawn."""
    for letter in SIDES:
        bone = rig.pose.bones["shin" + letter]
        rest = rig.data.bones["shin" + letter].head_local
        best = None
        for step in range(-180, 180, 2):
            bone.constraints["Leg"].pole_angle = math.radians(step)
            bpy.context.view_layer.update()
            error = (bone.head - rest).length
            if best is None or error < best[0]:
                best = (error, step)
        bone.constraints["Leg"].pole_angle = math.radians(best[1])
        print("knee", letter, "off by %.4f m at %d degrees" % best)
    bpy.context.view_layer.update()
