extends ManualSkill
## Kinetic Leap, the Force movement skill. Launches the player up and
## forward. The take-off throws nearby enemies away.
##
## Values read from the data file: cooldown, up, forward, radius, damage,
## force.

## Seconds the forward speed is held before normal air control returns.
const _HOLD_TIME: float = 0.4
const _STROKES: int = 8
const _CRACK_RADIUS: float = 2.2

var _wanted: bool = false
var _hold_left: float = 0.0
var _launch: Vector3 = Vector3.ZERO


func _on_pressed() -> void:
	_wanted = true
	start_cooldown()


func ignores_crowd() -> bool:
	return _hold_left > 0.0


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _wanted:
		_wanted = false
		_hold_left = _HOLD_TIME
		_launch = player.get_move_direction() * value("forward", 13.0)
		var hit: HitInfo = make_hit(HitInfo.Kind.BLUNT, value("damage"), value("force"))
		hit.throws = true
		hit.impact_damage = hit.damage
		var radius: float = value("radius", 3.5) * player.stats.get_area_multiplier()
		KineticBlast.detonate(self, player.global_position, radius, hit)
		ForceFx.burst(self, player.global_position, radius)
		_show_jump()
		return Vector3(_launch.x, value("up", 13.0), _launch.z)
	if _hold_left > 0.0:
		_hold_left -= delta
		velocity.x = _launch.x
		velocity.z = _launch.z
	return velocity


## Strokes of force shoot up around the player and leave the body free. The
## ground cracks where they stood.
func _show_jump() -> void:
	var foot: Vector3 = player.global_position
	GroundMarks.crack(self, foot, _CRACK_RADIUS, Schools.School.FORCE)
	var up: Vector3 = (Vector3.UP * value("up", 13.0) + _launch * 0.6).normalized()
	for n in _STROKES:
		var out: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _STROKES + randf_range(-0.2, 0.2))
		var length: float = randf_range(2.0, 3.6)
		var way: Vector3 = (up + out * 0.18).normalized()
		SlashStrokes.draw(self, foot + out * randf_range(0.8, 1.15) + way * length * 0.55, way, length, 0.11, 0.32, Schools.School.FORCE)
