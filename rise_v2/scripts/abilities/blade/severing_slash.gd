extends Ability
## Severing Slash (Blade). Sends cutting waves at the nearest enemy.
##
## Values read from the data file: damage, cooldown, pierce (enemies one
## wave cuts), waves, range, size (wave width), cuts_walls (1 once the
## wave slices breakable walls), rear (1 with the Crosscut form: the same
## waves also go out behind the player).
## With the "wave_pierce" trait each wave cuts one more enemy.
## With the "slash_echo" trait the three skeleton warriors nearest to the
## player each send one wave of their own.

const _WAVE_HEIGHT: float = 1.0
## How far apart the waves of a fan are, in radians.
const _FAN_ANGLE: float = 0.32
const _HALF_WIDTH: float = 1.7
const _CUT_FORCE: float = 3.5
const _ECHO_COUNT: int = 3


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
	for n in waves:
		var aim: Vector3 = direction.rotated(Vector3.UP, (n - (waves - 1) * 0.5) * _FAN_ANGLE)
		_launch(global_position, aim)
		if value("rear", 0.0) >= 1.0:
			_launch(global_position, -aim)
	_echo(direction)
	Sfx.play(&"slash", -4.0)
	return true


func _echo(direction: Vector3) -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null or not player.traits.has(&"slash_echo"):
		return
	for position in army.get_nearest_positions(ArmySim.Unit.WARRIOR, global_position, _ECHO_COUNT):
		_launch(position, direction)


func _launch(origin: Vector3, direction: Vector3) -> void:
	var wave: SlashWave = SlashWave.new()
	wave.max_hits = int(value("pierce", 1.0))
	wave.max_distance = value("range", 13.0)
	wave.cuts_walls = value("cuts_walls", 0.0) >= 1.0
	if player.traits.has(&"wave_pierce"):
		wave.max_hits += 1
	wave.half_width = scaled_area(_HALF_WIDTH * value("size", 1.0))
	Level.of(self).add_child(wave)
	var hit: HitInfo = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	wave.launch(origin + Vector3.UP * _WAVE_HEIGHT, direction, hit)
