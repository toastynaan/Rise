class_name FireWhirl
extends Node3D
## The tornado of Fire Whirl: flames that run up in three strands around an empty
## middle, so that one sees the bodies it has caught. Visual only.
## burning_field.gd sets the values on every tick.

const _HEIGHT: float = 5.0
const _STRANDS: int = 3
## Seconds between two flames of a strand, and how long each one burns.
const _GAP: float = 0.036
const _FLAME_TIME: float = 0.42
## How fast a strand climbs, in shares of the height, and turns, in radians.
const _CLIMB: float = 1.5
const _SPIN: float = 8.5
## Its width at the foot and at the top, in meters.
const _WIDTHS: Vector2 = Vector2(0.55, 1.9)
const _ROPE_CHANCE: float = 0.3

var radius: float = 2.6
## 0 to 1 as it rises and dies.
var strength: float = 0.0

var _age: float = 0.0
var _wait: float = 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	_wait -= delta
	FireLights.offer(self, global_position + Vector3.UP * 1.5, 3.0 * strength)
	while _wait <= 0.0:
		_wait += _GAP
		for n in _STRANDS:
			_add_flame(n)


func _add_flame(strand: int) -> void:
	var up: float = fmod(_age * _CLIMB + float(strand) / _STRANDS, 1.0)
	var angle: float = -_age * _SPIN + TAU * strand / _STRANDS
	var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, angle)
	var onward: Vector3 = out.rotated(Vector3.UP, -PI * 0.5)
	var wide: float = lerpf(_WIDTHS.x, _WIDTHS.y, up * up) * clampf(radius / 2.6, 0.8, 1.5)
	# The whole whirl sways.
	var sway: Vector3 = Vector3(sin(_age * 2.3), 0.0, cos(_age * 1.9)) * 0.35 * up
	var place: Vector3 = global_position + out * wide + sway + Vector3.UP * up * _HEIGHT * strength
	FlameBatch.of(self).add(place, lerpf(0.75, 0.6, up) * strength, lerpf(1.7, 1.3, up) * strength, onward * 0.8, _FLAME_TIME)
	if randf() < _ROPE_CHANCE:
		FireShed.of(self).ropes.add(place, onward * 9.0 + Vector3.UP * 3.0, randf_range(0.05, 0.1))
