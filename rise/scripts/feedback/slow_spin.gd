class_name SlowSpin
extends Node3D
## Turns a node around its up axis at a steady speed. Used by auras and
## other floating evolution pieces.
##
## Presentation only.

## Degrees per second. Negative turns the other way.
@export var speed_degrees: float = 30.0


func _process(delta: float) -> void:
	rotate_y(deg_to_rad(speed_degrees) * delta)
