extends ManualSkill
## Dash, the movement skill every Common class has. A short burst of speed
## through the crowd that cannot be hit. With the slide key held it turns into
## a slide when it ends. See PlayerSlide.
##
## Values read from the data file: cooldown, speed, time.

## Lines of wind stay behind where the player went, one for every so many ticks.
const _WIND_EVERY_TICKS: int = 2
const _WIND_LENGTH: float = 2.6
const _WIND_WIDTH: float = 0.08
const _WIND_TIME: float = 0.24
const _DUST_SIZE: float = 0.6

var _time_left: float = 0.0
var _tick: int = 0
var _direction: Vector3 = Vector3.FORWARD


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.16)
	player.health.block_damage_for(_time_left + 0.1)
	DustClouds.puff(self, player.global_position - _direction * 0.3 + Vector3.UP * 0.15, _DUST_SIZE)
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
	_leave_wind()
	return _direction * value("speed", 30.0)


func _leave_wind() -> void:
	_tick += 1
	if _tick % _WIND_EVERY_TICKS != 0:
		return
	var side: Vector3 = _direction.cross(Vector3.UP) * randf_range(-0.6, 0.6)
	var middle: Vector3 = player.global_position + side + Vector3.UP * randf_range(0.3, 1.7) - _direction * _WIND_LENGTH * 0.3
	SlashStrokes.draw(self, middle, _direction, _WIND_LENGTH, _WIND_WIDTH, _WIND_TIME, Schools.School.BLADE)
