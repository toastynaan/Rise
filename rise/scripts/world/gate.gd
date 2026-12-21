class_name Gate
extends StaticBody3D
## A barrier that blocks the way until open() is called.
##
## Expected children:
##
##   Gate (StaticBody3D)    <- this script. On the "world" physics layer.
##   ├── CollisionShape3D   <- what blocks the player
##   └── Visual (Node3D)    <- what the player sees. It sinks into the ground.

signal opened

## How far the visual sinks when the gate opens, in meters.
@export var sink_distance: float = 5.0
@export var open_time: float = 1.5

var _is_open: bool = false

@onready var _collision: CollisionShape3D = $CollisionShape3D
@onready var _visual: Node3D = $Visual


func is_open() -> bool:
	return _is_open


func open() -> void:
	if _is_open:
		return
	_is_open = true
	# Deferred, because physics may be in the middle of a step.
	_collision.set_deferred("disabled", true)

	var tween: Tween = create_tween().set_ease(Tween.EASE_IN)
	tween.tween_property(_visual, "position:y", _visual.position.y - sink_distance, open_time)
	tween.tween_callback(_visual.hide)
	opened.emit()
