class_name BossLook
extends Resource
## How one boss looks and moves. One .tres each in resources/enemies/bosses/.
##
## The model comes from art_source/enemies/boss_*.py. Its joints have the names
## that the poses below use. A pose turns joints, in degrees:
##   X  a hanging arm or leg forward (+), an upright back forward (-)
##   Y  to the left (+)
##   Z  a hanging right arm outward (+), a left arm outward (-)
## &"move" is no joint: it moves the whole body, in meters at scale 1.
##
## A pose only names what differs from the stance it stands on: "idle", or
## "idle_2" in the second half if there is one.

@export var model: PackedScene
@export var poses: Dictionary = {}
@export_group("Walk")
## Degrees that the legs swing, and how far the body goes in one full stride,
## in meters at scale 1.
@export var stride_angle: float = 26.0
@export var stride_length: float = 1.5
@export var knee_angle: float = 34.0
@export var arm_angle: float = 10.0
@export var bob: float = 0.03
@export var sway: float = 3.0
## Its arms are its front legs.
@export var on_fours: bool = false
@export_group("Loose")
## Joints that trail behind: name to how much, about 0 to 1.
@export var loose: Dictionary = {}
## Joints that turn by themselves: name to degrees per second.
@export var spins: Dictionary = {}
## Joints that are not shown until the second half.
@export var hidden: Array[StringName] = []
@export_group("Light")
@export var glow: float = 1.5
@export var second_glow: float = 2.6
## What comes out of it, like BodyKind.blood. Clear is red.
@export var blood: Color = Color(0.0, 0.0, 0.0, 0.0)
