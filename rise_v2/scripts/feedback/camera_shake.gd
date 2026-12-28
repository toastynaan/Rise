class_name CameraShake
extends Camera3D
## Shakes the camera when something heavy happens.
##
## Attach to the player's Camera3D. Any script can ask for a shake with:
##   GameEvents.camera_shake_requested.emit(strength)
## Visual only. Removing it changes nothing about gameplay.
##
## The view swings and never jumps, at any frame rate. A shake is news. A build
## that shakes the camera all the time gets less and less of it, so the player
## can still aim, and the next big blow after a calm moment counts again.

## How far the view moves at full strength, in meters.
@export var max_offset: float = 0.3
## How quickly a shake dies down. Higher is shorter.
@export var decay: float = 3.5

## Two swings on top of each other, in radians a second. They do not fit
## together, so it never looks like a pattern.
const _FAST: float = 71.0
const _SLOW: float = 43.0
## How long the camera remembers the last shakes, in seconds.
const _MEMORY: float = 3.0
## How much of a shake is left at least, and how soon it gets there.
const _LEAST_SHARE: float = 0.35
const _WEAR: float = 1.8

var _strength: float = 0.0
## The average strength of the last seconds.
var _recent: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	GameEvents.camera_shake_requested.connect(_on_shake_requested)


func _process(delta: float) -> void:
	_clock += delta
	_strength = maxf(_strength - decay * delta, 0.0)
	_recent = lerpf(_recent, _strength, 1.0 - exp(-delta / _MEMORY))
	# Squaring makes small shakes gentle and big shakes sharp.
	var amount: float = _strength * _strength * max_offset * maxf(1.0 - _recent * _WEAR, _LEAST_SHARE)
	h_offset = _swing(0.0) * amount
	v_offset = _swing(2.1) * amount


## Between -1 and 1.
func _swing(start: float) -> float:
	return sin(_clock * _FAST + start) * 0.6 + sin(_clock * _SLOW + start * 1.7) * 0.4


func _on_shake_requested(strength: float) -> void:
	_strength = minf(maxf(_strength, strength), 1.0)
