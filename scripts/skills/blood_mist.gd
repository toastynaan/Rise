extends ManualSkill
## Blood Mist, the Blood movement skill. The player becomes a red mist for
## half a second: nothing can hurt them, and they pass through enemies and
## wound each one.
##
## Values read from the data file: cooldown, speed, time, damage, wounds.

const _REACH: float = 1.5
const _SAFE_AFTER: float = 0.1
const _PUFF_GAP: float = 0.06

var _time_left: float = 0.0
var _puff_wait: float = 0.0
var _direction: Vector3 = Vector3.FORWARD
var _last_place: Vector3 = Vector3.ZERO
var _hit: HitInfo
var _cuts: CutOnce = CutOnce.new()

@onready var _body: Node3D = player.get_node("VisualRoot")


func _exit_tree() -> void:
	_body.show()


func _on_pressed() -> void:
	_direction = player.get_move_direction()
	if _direction.length() < 0.1:
		_direction = player.get_facing_direction()
	_direction = _direction.normalized()
	_time_left = value("time", 0.5)
	_last_place = player.global_position
	_hit = make_hit(HitInfo.Kind.BLUNT, value("damage"), 0.0)
	_hit.wounds = int(value("wounds", 1.0))
	_cuts.forget()
	player.health.block_damage_for(_time_left + _SAFE_AFTER)
	_body.hide()
	BloodFx.burst(self, player.global_position, 1.6)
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
	_puff_wait -= delta
	if _puff_wait <= 0.0:
		_puff_wait = _PUFF_GAP
		BloodFx.mist(self, player.global_position + Vector3.UP * randf_range(0.7, 1.3), 0.75)
	return _direction * value("speed", 17.0)


func after_move(_on_floor: bool) -> void:
	if _hit == null:
		return
	_cuts.strip(self, _last_place, player.global_position, _REACH, _hit, _direction)
	_last_place = player.global_position
	if _time_left <= 0.0:
		_hit = null
		_body.show()
		BloodFx.burst(self, player.global_position, 1.6)
