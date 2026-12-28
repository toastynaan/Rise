class_name JumpMeter
extends RefCounted
## Measures how far and how high the player's last jump went. Call step()
## once per physics tick.

## Shorter than this is a bump and not a jump, in seconds.
const _LEAST_SECONDS: float = 0.25
## Further than this in one tick the player was put somewhere else.
const _MOST_STEP: float = 3.0

## Of the last jump: meters over the ground, and above the place it began.
var distance: float = 0.0
var height: float = 0.0

var _from: Vector3 = Vector3.ZERO
var _last: Vector3 = Vector3.ZERO
var _peak: float = 0.0
var _seconds: float = 0.0


func step(player: PlayerController, delta: float) -> void:
	var here: Vector3 = player.global_position
	var was_moved: bool = here.distance_to(_last) > _MOST_STEP
	_last = here
	if was_moved:
		_begin(here)
	elif not player.is_on_floor():
		_seconds += delta
		_peak = maxf(_peak, here.y)
	else:
		if _seconds >= _LEAST_SECONDS:
			distance = Vector2(here.x - _from.x, here.z - _from.z).length()
			height = _peak - _from.y
		_begin(here)


func _begin(place: Vector3) -> void:
	_from = place
	_peak = place.y
	_seconds = 0.0
