extends ManualSkill
## Reaper's Stride, the movement skill of both Soul classes. A dash that
## Marks everything it passes. Each Fading enemy in the way is executed and
## carries the player further.
##
## Values read from the data file: cooldown, distance, bonus (meters for each
## execution), most (the longest it can get), speed, radius, status_time,
## status_power.

const _END_SPEED: float = 7.0
const _GHOST_GAP: float = 1.6

var _left: float = 0.0
var _total: float = 0.0
var _is_ending: bool = false
var _direction: Vector3 = Vector3.FORWARD
var _last: Vector3 = Vector3.ZERO
var _last_ghost: Vector3 = Vector3.INF


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_total = value("distance", 7.0)
	_left = _total
	_last = player.global_position
	_last_ghost = Vector3.INF
	player.health.block_damage_for(_total / value("speed", 24.0) + 0.1)
	SoulFx.ring(self, _last, 1.6)
	Sfx.play(&"dash")
	start_cooldown()


## Meters the dash has got so far, with what executions have added.
func get_total() -> float:
	return _total


func ignores_crowd() -> bool:
	return _left > 0.0


func blocks_jump() -> bool:
	return _left > 0.0


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _is_ending:
		_is_ending = false
		return Vector3(_direction.x * _END_SPEED, velocity.y, _direction.z * _END_SPEED)
	if _left <= 0.0:
		return velocity
	(player.get_node("VisualRoot") as PlayerFacing).turn_toward(_direction, delta)
	var speed: float = value("speed", 24.0)
	return Vector3(_direction.x * speed, minf(velocity.y, 0.0), _direction.z * speed)


func after_move(_on_floor: bool) -> void:
	if _left <= 0.0:
		return
	var here: Vector3 = player.global_position
	var moved: float = RiftSpots.flat_distance(here, _last)
	# A wall counts as if it had been run through, so that the dash ends.
	_left -= maxf(moved, value("speed", 24.0) * get_physics_process_delta_time() * 0.5)
	_pass(_last, here + _direction * 0.6)
	_last = here
	if _last_ghost == Vector3.INF or _last_ghost.distance_to(here) >= _GHOST_GAP:
		_last_ghost = here
		SoulFx.tear(self, here, atan2(-_direction.x, -_direction.z))
	_is_ending = _left <= 0.0


func _pass(from: Vector3, to: Vector3) -> void:
	var marks: MarkRules = MarkRules.find(self)
	if marks == null:
		return
	for foe in LightningTargets.along(self, from, to, value("radius", 1.2), {}):
		marks.mark_foe(foe, value("status_time", 6.0) * player.stats.get_duration_multiplier())
		if marks.execute_foe(foe, definition.id, _direction, 5.0):
			var more: float = minf(value("bonus", 1.0), value("most", 14.0) - _total)
			_total += more
			_left += more
			player.health.block_damage_for(_left / value("speed", 24.0) + 0.1)
