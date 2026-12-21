class_name CameraShake
extends Camera3D
## Shakes the camera when something heavy happens.
##
## Attach to the player's Camera3D. Any script can ask for a shake with:
##   GameEvents.camera_shake_requested.emit(strength)
## Visual only. Removing it changes nothing about gameplay.

## How far the view moves at full strength, in meters.
@export var max_offset: float = 0.3
## How quickly a shake dies down. Higher is shorter.
@export var decay: float = 3.5

var _strength: float = 0.0


func _ready() -> void:
	GameEvents.camera_shake_requested.connect(_on_shake_requested)


func _process(delta: float) -> void:
	_strength = maxf(_strength - decay * delta, 0.0)
	# Squaring makes small shakes gentle and big shakes sharp.
	var amount: float = _strength * _strength * max_offset
	h_offset = randf_range(-1.0, 1.0) * amount
	v_offset = randf_range(-1.0, 1.0) * amount


func _on_shake_requested(strength: float) -> void:
	_strength = minf(maxf(_strength, strength), 1.0)
