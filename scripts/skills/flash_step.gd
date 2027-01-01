extends ManualSkill
## Flash Step, the Blade movement skill. A short dash that cannot be hit
## and that cuts every enemy it passes through, each one once.
##
## Values read from the data file: cooldown, speed, time, damage.

const _CUT_REACH: float = 1.5
const _CUT_FORCE: float = 3.0

var _time_left: float = 0.0
var _direction: Vector3 = Vector3.FORWARD
var _start: Vector3 = Vector3.ZERO
var _last_place: Vector3 = Vector3.ZERO
var _hit: HitInfo
var _cuts: CutOnce = CutOnce.new()


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.16)
	_start = player.global_position
	_last_place = _start
	_hit = make_hit(HitInfo.Kind.CUT, value("damage"), _CUT_FORCE)
	_cuts.forget()
	player.health.block_damage_for(_time_left + 0.1)
	player.offense.report_cut(_direction)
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
	return _direction * value("speed", 32.0)


func after_move(_on_floor: bool) -> void:
	if _hit == null:
		return
	_cuts.strip(self, _last_place, player.global_position, _CUT_REACH, _hit, _direction)
	_last_place = player.global_position
	if _time_left <= 0.0:
		SearingEdgeRule.leave(self, _start + Vector3.UP, _last_place + Vector3.UP, _hit)
		_hit = null
		_show_path()


## Two thin lines of steel along the way the dash went.
func _show_path() -> void:
	var offset: Vector3 = _last_place - _start
	if offset.length() < 0.5:
		return
	var side: Vector3 = _direction.cross(Vector3.UP)
	for n: float in [-1.0, 1.0]:
		var middle: Vector3 = (_start + _last_place) * 0.5 + side * n * 0.5 + Vector3.UP * (1.0 + 0.25 * n)
		SlashFlash.along(Level.of(self), middle, offset + side * n * 0.6, offset.length() * 1.15)
