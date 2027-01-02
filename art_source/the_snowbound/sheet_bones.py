"""Changes the Risen's skeleton for the Snowbound: the bones of the sweater, the
chain and the pockets go, and the bones of the sheet and of the snowboard come.
All others stay, so that every clip of the Risen fits.

In the game SnowboundSheet swings the sheet and SnowboundBoard carries the board.
Neither has clips.
"""
import bpy

import sheet

NOT_WORN = ["pendant", "chain", "hem_front", "hem_back", "pocket.L", "pocket.R"]


def change(rig):
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for name in NOT_WORN:
        bones.remove(bones[name])
    for name, angle in sheet.CAPE_ANGLES.items():
        _add_chain(bones, name, "chest", sheet.CHAINS["cape"], angle)
    for name, angle in sheet.APRON_ANGLES.items():
        _add_chain(bones, name, "spine", sheet.CHAINS["apron"], angle)
    for name, angle in sheet.WING_ANGLES.items():
        _add_chain(bones, name, "upper_arm.L" if angle > 0.0 else "upper_arm.R", sheet.CHAINS["wing"], angle)
    board = bones.new("board")
    board.head, board.tail = (0.0, 0.0, 0.0), (0.0, -0.3, 0.0)
    board.parent = bones["root"]
    bpy.ops.object.mode_set(mode="POSE")
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
    bpy.ops.object.mode_set(mode="OBJECT")


def _add_chain(bones, name, parent, heights, angle):
    above = bones[parent]
    for n in range(len(heights) - 1):
        bone = bones.new("%s_%d" % (name, n + 1))
        bone.head = sheet.place_on(heights[n], angle)
        bone.tail = sheet.place_on(heights[n + 1], angle)
        bone.parent = above
        above = bone
