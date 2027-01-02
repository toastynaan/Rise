"""Changes the Risen's skeleton for the Kindled: the bones of the sweater, the
chain and the pockets go, and the bones of the cloak come. All others stay, so
that every clip of the Risen fits.

KindledCloak swings the new ones in the game. They have no clips.
"""
import bpy

import cloak

NOT_WORN = ["pendant", "chain", "hem_front", "hem_back", "pocket.L", "pocket.R"]


def change(rig):
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for name in NOT_WORN:
        bones.remove(bones[name])
    for name, angle in cloak.CAPE_ANGLES.items():
        _add_chain(bones, name, "chest", cloak.MANTLE, cloak.CHAINS["cape"], angle)
    _add_chain(bones, "apron", "spine", cloak.MANTLE, cloak.CHAINS["apron"], 0.0)
    for name, angle in cloak.WING_ANGLES.items():
        _add_chain(bones, name, "upper_arm.L" if angle > 0.0 else "upper_arm.R", cloak.MANTLE, cloak.CHAINS["wing"], angle)
    for name, angle in cloak.ROBE_ANGLES.items():
        _add_chain(bones, name, "hips", cloak.ROBE, cloak.CHAINS["robe"], angle)
    bpy.ops.object.mode_set(mode="POSE")
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    bpy.ops.object.mode_set(mode="OBJECT")


def _add_chain(bones, name, parent, table, heights, angle):
    above = bones[parent]
    for n in range(len(heights) - 1):
        bone = bones.new("%s_%d" % (name, n + 1))
        bone.head = cloak.place_on(table, heights[n], angle)
        bone.tail = cloak.place_on(table, heights[n + 1], angle)
        bone.parent = above
        above = bone
