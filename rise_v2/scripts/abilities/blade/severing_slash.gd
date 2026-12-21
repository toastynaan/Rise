extends Ability
## Severing Slash (Blade). Sends cutting waves at the nearest enemy.
##
## Values read from the data file: damage, cooldown, pierce, waves, range.
## With the "wave_pierce" trait each wave cuts one more enemy.

const _WAVE_HEIGHT: float = 1.0
## How far apart the waves of a fan are, in radians.
const _FAN_ANGLE: float = 0.42
const _CUT_FORCE: float = 3.5


func _activate() -> bool:
	var target: Vector3 = Targeting.nearest(self, global_position, value("range", 14.0))
	if not Targeting.found(target):
		return false
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.0001:
		return false
	direction = direction.normalized()

	var waves: int = int(value("waves", 1.0))
	if waves == 2:
		# Two waves down the same line, tilted opposite ways: a cross.
		_launch(direction)
		_launch(direction)
	else:
		for n in waves:
			_launch(direction.rotated(Vector3.UP, (n - (waves - 1) * 0.5) * _FAN_ANGLE))
	Sfx.play(&"slash", -4.0)
	return true


func _launch(direction: Vector3) -> void:
	var wave: SlashWave = SlashWave.new()
	wave.max_hits = int(value("pierce", 4.0))
	if player.traits.has(&"wave_pierce"):
		wave.max_hits += 1
	wave.half_width = scaled_area(1.7)
	Level.of(self).add_child(wave)
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	wave.launch(global_position + Vector3.UP * _WAVE_HEIGHT, direction, hit)
