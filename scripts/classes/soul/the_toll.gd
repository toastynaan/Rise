extends TraitRule
## The Toll, the Soulreaper's Core step. On every tenth execution a ghostly
## scythe sweeps once round the player and executes the Fading within 4 m.
## What it executes does not count. Made by SoulRules.

const _EVERY: int = 10
const _RADIUS: float = 4.0
const _SOURCE: StringName = &"the_toll"
## The shortest time between two sweeps, in seconds.
const _GAP: float = 0.4

var _count: int = 0
var _wait: float = 0.0


func get_count() -> int:
	return _count


func _on_horde_ready() -> void:
	horde.status.marks.executed.connect(_on_executed)


func _end() -> void:
	horde.status.marks.executed.disconnect(_on_executed)


func _on_executed(_serial: int, _place: Vector3, source: StringName) -> void:
	if source != _SOURCE:
		_count += 1


func _step(delta: float) -> void:
	_wait -= delta
	if _count < _EVERY or _wait > 0.0:
		return
	_count = mini(_count - _EVERY, _EVERY)
	_wait = _GAP
	var reach: float = _RADIUS * player.stats.get_area_multiplier()
	horde.status.marks.execute_near(player.global_position, reach, _SOURCE)
	SoulFx.sweep(self, player.global_position, player.get_facing_direction(), reach)
	Sfx.play(&"judgement", -9.0)
