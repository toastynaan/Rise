extends ManualSkill
## Give Up the Ghost, the class skill of the Ghostguard (Afterlife). The player
## leaves the barrier standing where it is, as an empty suit of light, and
## flies out of it as a ghost. They are Broken from that moment. See EmptySuit.
## If they are Broken already they only make the flight.
##
## The player can be hurt during the flight.
##
## Values read from the data file: cooldown, distance, speed.

const _END_SPEED: float = 6.0

var _left: float = 0.0
var _way: Vector3 = Vector3.FORWARD


func is_flying() -> bool:
	return _left > 0.0


func _exit_tree() -> void:
	_left = 0.0


func _on_pressed() -> void:
	var rule: AfterlifeRule = AfterlifeRule.find(self)
	if rule == null or is_flying():
		return
	_way = SkillAim.get_flat_direction(player)
	_left = value("distance", 12.0)
	var place: Vector3 = player.global_position
	if player.barrier.break_now(definition.id, false) != null:
		rule.leave_suit(place, atan2(-_way.x, -_way.z))
	SoulFx.ring(self, place, 2.4)
	GameEvents.camera_shake_requested.emit(0.2)
	Sfx.play(&"dash")
	start_cooldown()


func ignores_crowd() -> bool:
	return is_flying()


func blocks_jump() -> bool:
	return is_flying()


func adjust_velocity(velocity: Vector3, _on_floor: bool, _delta: float) -> Vector3:
	if not is_flying():
		return velocity
	var speed: float = value("speed", 27.0)
	_left -= speed / Engine.physics_ticks_per_second
	if _left <= 0.0:
		# The player keeps what they leave with, so end at a run.
		speed = _END_SPEED
	return Vector3(_way.x * speed, minf(velocity.y, 0.0), _way.z * speed)
