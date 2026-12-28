"""Renders the model from a few sides onto one sheet, to check it by eye."""
import math

import bpy
from mathutils import Vector

import assemble


def set_up():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Standard"
    world = scene.world or bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.045, 0.075, 0.17, 1)
    _add_light("Key", (-3, -4, 5), 3.4, (1.0, 0.93, 0.85))
    _add_light("Rim", (3, 4, 3), 3.0, (1.0, 0.55, 0.32))
    for name, make in (("RisenBody", _body_look), ("RisenEyes", _eye_look)):
        material = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        material.use_nodes = True
        make(material)
        material.use_backface_culling = True


def shoot(path, views, size=(520, 900), focus=(0, 0, 0.95), distance=7.0, lens=85):
    """`views` is a list of angles in degrees. 0 looks at the face."""
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = size
    camera = _get_camera()
    camera.data.lens = lens
    scene.camera = camera
    paths = []
    for n, view in enumerate(views):
        yaw, pitch = view if isinstance(view, tuple) else (view, 4)
        a, p = math.radians(yaw), math.radians(pitch)
        way = Vector((math.sin(a) * math.cos(p), -math.cos(a) * math.cos(p), math.sin(p)))
        camera.location = Vector(focus) + way * distance
        camera.rotation_euler = (-way).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = f"{path}_{n}.png"
        bpy.ops.render.render(write_still=True)
        paths.append(scene.render.filepath)
    return paths


def _get_camera():
    camera = bpy.data.objects.get("PreviewCamera")
    if camera is None:
        camera = bpy.data.objects.new("PreviewCamera", bpy.data.cameras.new("PreviewCamera"))
        bpy.context.scene.collection.objects.link(camera)
    return camera


def _add_light(name, place, energy, color):
    if bpy.data.objects.get(name):
        return
    light = bpy.data.lights.new(name, "SUN")
    light.energy, light.color, light.angle = energy, color, 0.05
    lamp = bpy.data.objects.new(name, light)
    lamp.rotation_euler = (-Vector(place)).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(lamp)


def _start(material):
    tree = material.node_tree
    tree.nodes.clear()
    color = tree.nodes.new("ShaderNodeVertexColor")
    color.layer_name = assemble.COLOR
    # The numbers are sRGB. See palette.py.
    curve = tree.nodes.new("ShaderNodeGamma")
    curve.inputs[1].default_value = 2.2
    tree.links.new(color.outputs[0], curve.inputs[0])
    return tree, curve.outputs[0], tree.nodes.new("ShaderNodeOutputMaterial")


def _body_look(material):
    tree, color, out = _start(material)
    diffuse = tree.nodes.new("ShaderNodeBsdfDiffuse")
    tree.links.new(color, diffuse.inputs[0])
    tree.links.new(diffuse.outputs[0], out.inputs[0])


def _eye_look(material):
    tree, color, out = _start(material)
    layer = [n for n in tree.nodes if n.type == "VERTEX_COLOR"][0]
    split = tree.nodes.new("ShaderNodeSeparateColor")
    tree.links.new(layer.outputs[0], split.inputs[0])
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    stops = ramp.color_ramp.elements
    stops[0].position, stops[0].color = 0.0, (0.02, 0.0, 0.0, 1)
    stops[1].position, stops[1].color = 1.0, (1.0, 0.75, 0.2, 1)
    middle = stops.new(0.55)
    middle.color = (1.0, 0.16, 0.0, 1)
    wall = stops.new(0.2)
    wall.color = (0.10, 0.004, 0.0, 1)
    glow = tree.nodes.new("ShaderNodeEmission")
    glow.inputs[1].default_value = 1.6
    tree.links.new(split.outputs[0], ramp.inputs[0])
    tree.links.new(ramp.outputs[0], glow.inputs[0])
    tree.links.new(glow.outputs[0], out.inputs[0])
