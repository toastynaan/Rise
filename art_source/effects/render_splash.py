"""Renders a splash of liquid frame by frame, for the sprites of Water and Blood.

    Blender -b -P render_splash.py -- /some/folder

Hundreds of drops are thrown out of one point. Each pulls a string of smaller ones behind
it, and all that touch melt into one body (metaballs). In each picture red is how much
light a place gets, green is its wet gleam, and alpha is where there is liquid.
tools/make_effects.py puts the pictures together.
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector

FOLDER = sys.argv[sys.argv.index("--") + 1:][0]
FRAMES = 12
SECONDS = 0.62
FALL = Vector((0, 0, -7.5))
STRINGS = 46
IN_A_STRING = 9


def throw():
    """For every drop: its speed, its size, and how long after the first it left."""
    random.seed(11)
    drops = []
    for _ in range(STRINGS):
        turn = random.uniform(0, math.tau)
        flat = random.uniform(0.3, 1.0)
        speed = Vector((math.cos(turn) * flat, math.sin(turn) * flat * 0.6, random.uniform(0.15, 1.15)))
        speed = speed.normalized() * random.uniform(1.4, 4.4)
        size = random.uniform(0.06, 0.15)
        for n in range(IN_A_STRING):
            back = n / IN_A_STRING
            wobble = Vector([random.uniform(-0.12, 0.12) for _ in range(3)])
            drops.append((speed * (1.0 - 0.62 * back) + wobble, size * (1.0 - 0.55 * back), 0.0))
    return drops


def build(drops, age):
    life = age / SECONDS
    family = bpy.data.metaballs.new("liquid")
    family.resolution = family.render_resolution = 0.035
    family.threshold = 0.32
    for speed, size, late in drops:
        t = max(age - late, 0.0)
        ball = family.elements.new()
        ball.co = speed * t + FALL * t * t * 0.5
        ball.radius = max(size * (1.55 - 1.05 * life) * (0.8 + 0.5 * min(t * 9.0, 1.0)), 0.02)
    body = bpy.data.objects.new("liquid", family)
    bpy.context.scene.collection.objects.link(body)
    return body


def paint():
    material = bpy.data.materials.new("liquid")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    nodes.clear()
    done = nodes.new("ShaderNodeOutputMaterial")
    both = nodes.new("ShaderNodeAddShader")
    dull = nodes.new("ShaderNodeBsdfDiffuse")
    dull.inputs["Color"].default_value = (0.85, 0.0, 0.0, 1.0)
    wet = nodes.new("ShaderNodeBsdfGlossy")
    wet.inputs["Color"].default_value = (0.0, 0.9, 0.0, 1.0)
    wet.inputs["Roughness"].default_value = 0.16
    links.new(dull.outputs[0], both.inputs[0])
    links.new(wet.outputs[0], both.inputs[1])
    links.new(both.outputs[0], done.inputs["Surface"])
    return material


def set_stage():
    scene = bpy.context.scene
    for name, power, turn, wide in (("sun", 3.2, (38, -30, 0), 0.25), ("back", 1.0, (-60, 40, 0), 0.6)):
        light = bpy.data.objects.new(name, bpy.data.lights.new(name, "SUN"))
        light.data.energy = power
        light.data.angle = wide
        light.rotation_euler = [math.radians(a) for a in turn]
        scene.collection.objects.link(light)
    eye = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    eye.data.type = "ORTHO"
    eye.data.ortho_scale = 3.3
    eye.location = (0, -8, 2.6)
    eye.rotation_euler = (math.radians(74), 0, 0)
    scene.collection.objects.link(eye)
    scene.camera = eye
    world = bpy.data.worlds.new("dim")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.28, 0.10, 0.0, 1.0)
    scene.world = world
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = 160
    scene.render.film_transparent = True
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Raw"


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    set_stage()
    material = paint()
    drops = throw()
    for number in range(FRAMES):
        body = build(drops, SECONDS * (number + 0.6) / FRAMES)
        body.data.materials.append(material)
        bpy.context.scene.render.filepath = os.path.join(FOLDER, "splash_%02d.png" % number)
        bpy.ops.render.render(write_still=True)
        bpy.data.objects.remove(body)


main()
