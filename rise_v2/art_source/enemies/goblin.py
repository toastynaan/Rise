"""The Goblin. Small, hunched, ears wider than its shoulders, a stolen knife.

    /Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python goblin.py

Writes assets/characters/enemies/goblin.glb and goblin.blend. Change a number,
run it again, and let Godot import the file.
"""
import os
import sys

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from body_kit import END, MEAT, START, Body, blade, box, limb, loft, ring, spike, turned

SKIN = "4C4630"
SKIN_DARK = "332F20"
SKIN_PALE = "605439"
EAR_INSIDE = "4C2F28"
NOSE = "5A3F31"
RAG = "262026"
RAG_DARK = "1C181D"
BELT = "3C2B1F"
MOUTH = "150C0E"
TOOTH = "8F866A"
EYE = "8F7E3C"
PUPIL = "0E0A0A"
STEEL = "66757C"
STEEL_EDGE = "8E9DA3"
WOOD = "32231A"


def build():
    body = Body("goblin")
    _hips(body)
    _chest(body)
    _head(body)
    for side, name in ((-1, "left"), (1, "right")):
        _arm(body, side, name)
        _leg(body, side, name)
    _knife(body)
    body.save()


def _hips(body):
    body.part("pelvis", (0.0, -0.02, 0.78))
    body.seam("seam_waist", (0.0, 0.0, 0.88))
    rings = [ring((0, -0.03, 0.62), 0.13, 0.11), ring((0, -0.02, 0.72), 0.22, 0.17), ring((0, 0.0, 0.83), 0.20, 0.16), ring((0, 0.0, 0.90), 0.155, 0.125)]
    body.add("pelvis", loft(rings), lambda band, at: MEAT if band == END else RAG)
    # The red face of a cut lies inside the belly until it is cut.
    belt = [ring((0, -0.005, 0.82), 0.225, 0.185), ring((0, 0.0, 0.885), 0.22, 0.18)]
    body.add("pelvis", loft(belt), BELT)
    # The rag hangs in front and behind, torn at the hem.
    front = [(-0.13, 0.17, 0.84), (0.13, 0.17, 0.84), (0.15, 0.20, 0.56), (0.06, 0.21, 0.61), (0.0, 0.21, 0.47), (-0.08, 0.21, 0.58), (-0.14, 0.20, 0.52)]
    back = [(-0.14, -0.17, 0.84), (0.14, -0.17, 0.84), (0.13, -0.23, 0.50), (0.03, -0.24, 0.58), (-0.06, -0.24, 0.46), (-0.15, -0.22, 0.57)]
    for outline, middle in ((front, (0.0, 0.20, 0.70)), (back, (0.0, -0.215, 0.70))):
        body.add("pelvis", blade(outline, middle, 0.018), RAG_DARK, flop=lambda at: max(0.0, (0.84 - at.z) * 2.2))


def _chest(body):
    body.part("chest", (0.0, 0.03, 1.12))
    body.seam("seam_neck", (0.0, 0.17, 1.38))
    # A round belly low down, then the back bends over it.
    rings = [
        ring((0, 0.0, 0.84), 0.17, 0.14), ring((0, 0.04, 0.95), 0.235, 0.205), ring((0, 0.03, 1.09), 0.25, 0.20),
        ring((0, 0.02, 1.25), 0.285, 0.19, turn=turned(x=-14)), ring((0, 0.06, 1.38), 0.21, 0.15, turn=turned(x=-26)),
        ring((0, 0.13, 1.45), 0.10, 0.08, turn=turned(x=-34)),
    ]

    def paint(band, at):
        if band in (START, END):
            return MEAT
        if band >= 2 and at.y < 0.12:
            return RAG
        return SKIN_PALE if at.y > 0.12 and band < 2 else SKIN
    body.add("chest", loft(rings), paint)
    # A strap from the left shoulder to the right hip.
    strap = [(-0.21, 0.185, 1.32), (-0.13, 0.215, 1.33), (0.22, 0.20, 0.93), (0.15, 0.235, 0.90)]
    body.add("chest", blade(strap, (0.01, 0.245, 1.12), 0.012), BELT)
    # Knots of the spine push through the rag.
    for y, z in ((-0.165, 1.30), (-0.185, 1.18), (-0.165, 1.06)):
        body.add("chest", spike((0, y + 0.03, z), (0, y - 0.075, z + 0.035), 0.045), SKIN_DARK)


def _head(body):
    body.part("head", (0.0, 0.24, 1.55))
    rings = [
        ring((0, 0.33, 1.33), 0.085, 0.075), ring((0, 0.29, 1.40), 0.175, 0.165), ring((0, 0.25, 1.50), 0.225, 0.205),
        ring((0, 0.235, 1.60), 0.225, 0.205), ring((0, 0.20, 1.72), 0.175, 0.175), ring((0, 0.165, 1.80), 0.08, 0.09),
    ]
    body.add("head", loft(rings), lambda band, at: SKIN_DARK if band == START or at.z < 1.38 else SKIN)
    neck = [ring((0, 0.12, 1.36), 0.085, 0.08, 6), ring((0, 0.22, 1.47), 0.10, 0.09, 6)]
    body.add("head", loft(neck), lambda band, at: MEAT if band == START else SKIN_DARK)
    # The ears are the outline: long, flat, swept back a little.
    whole = [(0.17, 0.25, 1.49), (0.34, 0.20, 1.49), (0.60, 0.10, 1.62), (0.80, 0.02, 1.76), (0.56, 0.11, 1.75), (0.32, 0.18, 1.71), (0.18, 0.22, 1.66)]
    bitten = [(0.17, 0.25, 1.49), (0.34, 0.20, 1.49), (0.47, 0.15, 1.55), (0.49, 0.13, 1.64), (0.60, 0.10, 1.61), (0.78, 0.03, 1.74), (0.56, 0.11, 1.75), (0.32, 0.18, 1.71), (0.18, 0.22, 1.66)]
    for outline, is_left in ((whole, False), (bitten, True)):
        body.add("head", blade(outline, (0.36, 0.165, 1.61), 0.035), _paint_ear, flop=lambda at: max(0.0, (abs(at.x) - 0.2) / 0.6), mirror=is_left)
    # A long nose that hangs over the grin.
    nose = [ring((0, 0.40, 1.555), 0.05, 0.05, 5, turned(x=-70)), ring((0, 0.50, 1.525), 0.058, 0.055, 5, turned(x=-80)), ring((0, 0.60, 1.455), 0.022, 0.022, 5, turned(x=-120))]
    body.add("head", loft(nose), NOSE)
    # Brows that meet in the middle, small eyes under them.
    body.add_pair("head", box((0.10, 0.425, 1.605), (0.17, 0.07, 0.05), turned(y=-20, z=-14)), SKIN_DARK)
    body.add_pair("head", box((0.105, 0.418, 1.552), (0.075, 0.05, 0.048), turned(y=-12, z=-16)), EYE)
    body.add_pair("head", box((0.098, 0.440, 1.551), (0.022, 0.03, 0.036), turned(z=-16)), PUPIL)
    # The grin goes from cheek to cheek.
    grin = [(-0.165, 0.375, 1.475), (-0.06, 0.455, 1.445), (0.06, 0.455, 1.445), (0.165, 0.375, 1.475), (0.09, 0.42, 1.385), (0.0, 0.44, 1.37), (-0.09, 0.42, 1.385)]
    body.add("head", blade(grin, (0.0, 0.445, 1.41), 0.012), MOUTH)
    for x, z, tip in ((-0.11, 1.452, 1.405), (-0.045, 1.440, 1.40), (0.05, 1.440, 1.395), (0.115, 1.452, 1.41)):
        y = 0.462 - abs(x) * 0.42
        body.add("head", spike((x, y, z), (x, y + 0.012, tip), 0.022, 3), TOOTH)
    for x in (-0.08, 0.075):
        body.add("head", spike((x, 0.432, 1.385), (x * 1.1, 0.46, 1.47), 0.024, 3), TOOTH)


def _paint_ear(band, at):
    # The inside of the ear looks forward.
    return EAR_INSIDE if band == 1 and 0.24 < abs(at.x) < 0.62 else SKIN


def _arm(body, side, name):
    part = "arm_" + name
    shoulder = Vector((0.27 * side, 0.08, 1.30))
    body.part(part, (0.36 * side, 0.08, 1.02))
    body.seam("seam_shoulder_" + name, shoulder)
    # It starts inside the chest, on the line the arm turns around. The red face
    # of a cut would show there with every swing otherwise.
    path = [((0.17, 0.08, 1.30), 0.070), ((0.30, 0.07, 1.285), 0.088), ((0.375, 0.04, 1.03), 0.050), ((0.385, 0.05, 0.97), 0.056), ((0.385, 0.11, 0.78), 0.048), ((0.385, 0.125, 0.735), 0.056)]
    body.add(part, limb(path), lambda band, at: MEAT if band == START else (BELT if band == 3 and at.z < 0.9 else SKIN), mirror=side < 0)
    body.add(part, box((0.385, 0.14, 0.685), (0.085, 0.13, 0.11), turned(x=12)), SKIN, mirror=side < 0)
    for y in (0.095, 0.145, 0.19):
        body.add(part, spike((0.385, y, 0.645), (0.375, y + 0.035, 0.545), 0.026, 4), SKIN_DARK, mirror=side < 0)


def _leg(body, side, name):
    part = "leg_" + name
    body.part(part, (0.15 * side, 0.02, 0.40))
    body.seam("seam_hip_" + name, (0.13 * side, 0.0, 0.74))
    # Bandy legs: the knees point outward.
    path = [((0.10, -0.01, 0.775), 0.078), ((0.15, 0.02, 0.66), 0.105), ((0.205, 0.07, 0.43), 0.070), ((0.20, 0.05, 0.36), 0.074), ((0.165, -0.03, 0.12), 0.046), ((0.165, -0.03, 0.05), 0.055)]
    body.add(part, limb(path), lambda band, at: MEAT if band == START else (RAG if band == 0 else SKIN), mirror=side < 0)
    # Feet too large for the rest of it.
    foot = [ring((0.165, -0.085, 0.045), 0.05, 0.045, 6, turned(x=-90)), ring((0.168, 0.03, 0.055), 0.075, 0.055, 6, turned(x=-90)), ring((0.185, 0.17, 0.035), 0.095, 0.035, 6, turned(x=-90))]
    body.add(part, loft(foot), SKIN_DARK, mirror=side < 0)
    for x in (0.115, 0.185, 0.25):
        body.add(part, spike((x, 0.15, 0.036), (x + (x - 0.18) * 0.35, 0.285, 0.018), 0.034, 4), SKIN, mirror=side < 0)


def _knife(body):
    """A cook's knife, far too large for it. The one bright thing."""
    body.part("carried", (0.385, 0.42, 0.72))
    body.add("carried", box((0.385, 0.14, 0.695), (0.052, 0.24, 0.062)), WOOD)
    body.add("carried", box((0.385, 0.272, 0.70), (0.066, 0.03, 0.09)), BELT)
    steel = [(0.385, 0.28, 0.655), (0.385, 0.28, 0.755), (0.385, 0.66, 0.775), (0.385, 0.83, 0.735), (0.385, 0.70, 0.66), (0.385, 0.58, 0.635)]
    body.add("carried", blade(steel, (0.385, 0.52, 0.715), 0.014), lambda band, at: STEEL_EDGE if at.z < 0.70 else STEEL)


build()
