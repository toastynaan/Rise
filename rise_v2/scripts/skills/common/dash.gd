extends ManualSkill
## Dash, the movement skill every Common class has. A short burst of speed
## through the crowd that cannot be hit. With the slide key held it turns into
## a slide when it ends. See PlayerSlide.
##
## Values read from the data file: cooldown, speed, time.

var _time_left: float = 0.0
var _direction: Vector3 = Vector3.FORWARD


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.16)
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
	return _direction * value("speed", 30.0)
