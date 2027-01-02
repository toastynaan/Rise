"""Saves the .blend and writes the .glb that the game loads."""
import os

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
BLEND = os.path.join(HERE, "the_risen.blend")
GAME_FILE = os.path.normpath(os.path.join(HERE, "../../assets/characters/the_risen/the_risen.glb"))


def save(rig, objects, game_file=GAME_FILE, blend=BLEND, has_textures=False):
    """The Kindled is built on the same skeleton and is saved here too."""
    rig.animation_data.action = bpy.data.actions["idle-loop"]
    bpy.context.scene.frame_set(0)
    os.makedirs(os.path.dirname(game_file), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for one in [rig, *objects]:
        one.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(
        filepath=game_file,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_normals=True,
        export_tangents=False,
        export_texcoords=has_textures,
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_skins=True,
        export_def_bones=True,
        export_influence_nb=4,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=True,
        export_frame_step=1,
        export_optimize_animation_size=True,
        export_anim_single_armature=True,
        export_reset_pose_bones=True,
        export_morph=False,
    )
    bpy.ops.wm.save_as_mainfile(filepath=blend, check_existing=False)
