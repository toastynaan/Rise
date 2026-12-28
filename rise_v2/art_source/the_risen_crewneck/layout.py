"""Where the joints of the Risen are, in meters. The left side only."""
from mathutils import Vector

ROOT = Vector((0, 0, 0))
HIPS = Vector((0, 0.005, 1.025))
SPINE = Vector((0, 0.005, 1.125))
CHEST = Vector((0, 0.01, 1.275))
NECK = Vector((0, 0.025, 1.530))
HEAD = Vector((0, 0.014, 1.695))
HEAD_TOP = Vector((0, 0.014, 1.89))
JAW = Vector((0, 0.008, 1.725))
JAW_TIP = Vector((0, -0.090, 1.63))

COLLAR_BONE = Vector((0.035, 0.01, 1.475))
SHOULDER = Vector((0.172, 0.018, 1.456))
ELBOW = Vector((0.342, 0.028, 1.228))
WRIST = Vector((0.500, -0.004, 1.005))

THIGH = Vector((0.090, 0.005, 0.985))
KNEE = Vector((0.106, -0.012, 0.555))
ANKLE = Vector((0.114, 0.022, 0.115))
BALL = Vector((0.120, -0.108, 0.035))
TOE = Vector((0.122, -0.205, 0.035))

POCKET = Vector((0.190, 0.005, 0.800))
CHAIN_TOP = Vector((0, -0.060, 1.55))
PENDANT = Vector((0, -0.165, 1.345))
PENDANT_TIP = Vector((0, -0.170, 1.30))

## The skull is drawn in centimeters with the chin at zero.
SKULL_SCALE = 0.0106
SKULL_BASE = 6.6


def skull(x, y, z):
    return Vector((x * SKULL_SCALE, y * SKULL_SCALE + HEAD.y, (z - SKULL_BASE) * SKULL_SCALE + HEAD.z))
