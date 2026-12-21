extends ManualSkill
## Flash Step, the Blade movement skill. A short dash that cannot be hit
## and that cuts the enemies it passes through.
##
## Values read from the data file: cooldown, speed, time, damage.

const _CUT_REACH: float = 1.5
## The dash cuts once every this many physics ticks.
const _CUT_EVERY_TICKS: int = 3

var _time_left: float = 0.0
var _direction: Vector3 = Vector3.FORWARD
var _tick: int = 0


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.16)
	_tick = 0
	player.health.block_damage_for(_time_left + 0.1)
	start_cooldown()
	Sfx.play(&"dash")


func ignores_crowd() -> bool:
	return _time_left > 0.0


func blocks_jump() -> bool:
	return _time_left > 0.0


func adjust_velocity(velocity: Vector3, _on_floor: bool, delta: float) -> Vector3:
	if _time_left <= 0.0:
		return velocity
	_time_left -= delta
	_tick += 1
	if _tick % _CUT_EVERY_TICKS == 1:
		var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.CUT, value("damage"), 3.0)
		Hits.circle(self, player.global_position, _CUT_REACH, hit)
	return _direction * value("speed", 32.0)
