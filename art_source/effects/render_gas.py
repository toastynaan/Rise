"""Simulates burning gas and renders it frame by frame, for the sprites of the attacks.

    Blender -b -P render_gas.py -- blast /some/folder
    Blender -b -P render_gas.py -- flame /some/folder

`blast` is one burst, `flame` a fire that keeps burning. In each picture red is how hot
a place is, green how much light its smoke gets, and alpha how thick it is.
tools/make_effects.py puts the pictures together.
"""
import math
import os
import shutil
import sys

import bpy

KIND, FOLDER = sys.argv[sys.argv.index("--") + 1:][:2]
IS_BLAST = KIND == "blast"
FRAMES = range(2, 38, 3) if IS_BLAST else range(40, 64, 2)
LAST = max(FRAMES)


def add_domain(cache):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 2.0))
    box = bpy.context.object
    box.scale = (3.6, 3.6, 4.0) if IS_BLAST else (2.0, 2.0, 4.0)
    bpy.ops.object.transform_apply(scale=True)
    bpy.ops.object.modifier_add(type="FLUID")
    box.modifiers[0].fluid_type = "DOMAIN"
    gas = box.modifiers[0].domain_settings
    gas.domain_type = "GAS"
    gas.resolution_max = 80
    gas.use_noise = True
    gas.noise_scale = 2
    gas.noise_strength = 2.0
    gas.cache_directory = cache
    gas.cache_type = "ALL"
    gas.cache_frame_start = 1
    gas.cache_frame_end = LAST
    gas.vorticity = 0.7 if IS_BLAST else 0.6
    gas.burning_rate = 0.62 if IS_BLAST else 1.1
    gas.flame_smoke = 4.0 if IS_BLAST else 0.0
    gas.flame_vorticity = 1.6 if IS_BLAST else 1.4
    gas.flame_max_temp = 2.6
    gas.beta = 1.6 if IS_BLAST else 2.2
    gas.use_adaptive_domain = False
    gas.use_dissolve_smoke = True
    gas.dissolve_speed = 40 if IS_BLAST else 10
    return box


def add_source():
    place = (0, 0, 1.25) if IS_BLAST else (0, 0, 0.32)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=0.55 if IS_BLAST else 0.62, location=place)
    ball = bpy.context.object
    if not IS_BLAST:
        ball.scale.z = 0.25
    cloud = bpy.data.textures.new("lumps", "CLOUDS")
    cloud.noise_scale = 0.35
    lumps = ball.modifiers.new("lumps", "DISPLACE")
    lumps.texture = cloud
    lumps.strength = 0.8 if IS_BLAST else 0.7
    bpy.ops.object.modifier_add(type="FLUID")
    ball.modifiers[-1].fluid_type = "FLOW"
    flow = ball.modifiers[-1].flow_settings
    flow.flow_type = "FIRE"
    flow.flow_behavior = "INFLOW"
    flow.fuel_amount = 2.6 if IS_BLAST else 1.0
    flow.use_initial_velocity = True
    flow.velocity_normal = 5.0 if IS_BLAST else 0.1
    flow.velocity_coord[2] = 0.5 if IS_BLAST else 0.8
    if IS_BLAST:
        flow.use_inflow = True
        flow.keyframe_insert("use_inflow", frame=1)
        flow.keyframe_insert("use_inflow", frame=6)
        flow.use_inflow = False
        flow.keyframe_insert("use_inflow", frame=7)
    ball.hide_render = True


def paint(box):
    """Smoke only scatters green and fire only shines red, so one picture holds both."""
    material = bpy.data.materials.new("gas")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    nodes.clear()
    done = nodes.new("ShaderNodeOutputMaterial")
    volume = nodes.new("ShaderNodeVolumePrincipled")
    smoke = nodes.new("ShaderNodeAttribute")
    smoke.attribute_name = "density"
    fire = nodes.new("ShaderNodeAttribute")
    fire.attribute_name = "flame"
    thick = nodes.new("ShaderNodeMath")
    thick.operation = "MULTIPLY_ADD"
    thick.inputs[1].default_value = 9.0
    bright = nodes.new("ShaderNodeMath")
    bright.operation = "MULTIPLY"
    bright.inputs[1].default_value = 1.7 if IS_BLAST else 1.5
    body = nodes.new("ShaderNodeMath")
    body.operation = "MULTIPLY"
    body.inputs[1].default_value = 1.6
    volume.inputs["Color"].default_value = (0.0, 1.0, 0.0, 1.0)
    volume.inputs["Density Attribute"].default_value = ""
    volume.inputs["Emission Color"].default_value = (1.0, 0.0, 0.0, 1.0)
    links.new(smoke.outputs["Fac"], thick.inputs[0])
    links.new(fire.outputs["Fac"], body.inputs[0])
    links.new(body.outputs[0], thick.inputs[2])
    links.new(thick.outputs[0], volume.inputs["Density"])
    links.new(fire.outputs["Fac"], bright.inputs[0])
    links.new(bright.outputs[0], volume.inputs["Emission Strength"])
    links.new(volume.outputs[0], done.inputs["Volume"])
    box.data.materials.append(material)


def set_stage():
    scene = bpy.context.scene
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 7.0
    sun.rotation_euler = (math.radians(40), math.radians(-28), 0)
    scene.collection.objects.link(sun)
    eye = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    eye.data.type = "ORTHO"
    eye.data.ortho_scale = 3.6 if IS_BLAST else 3.2
    eye.location = (0, -9, 1.85 if IS_BLAST else 1.6)
    eye.rotation_euler = (math.radians(90), 0, 0)
    scene.collection.objects.link(eye)
    scene.camera = eye
    world = bpy.data.worlds.new("dim")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.0, 0.25, 0.0, 1.0)
    scene.world = world
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 40
    scene.cycles.use_denoising = True
    scene.cycles.volume_bounces = 1
    scene.render.resolution_x = scene.render.resolution_y = 160
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.image_settings.color_depth = "16"
    scene.view_settings.view_transform = "Raw"
    scene.frame_end = LAST


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    cache = os.path.join(FOLDER, KIND + "_cache")
    shutil.rmtree(cache, ignore_errors=True)
    set_stage()
    box = add_domain(cache)
    add_source()
    paint(box)
    bpy.context.view_layer.objects.active = box
    bpy.ops.fluid.bake_all()
    for number, frame in enumerate(FRAMES):
        bpy.context.scene.frame_set(frame)
        bpy.context.scene.render.filepath = os.path.join(FOLDER, "%s_%02d.png" % (KIND, number))
        bpy.ops.render.render(write_still=True)


main()
