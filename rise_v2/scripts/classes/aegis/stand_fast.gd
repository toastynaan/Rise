extends AegisStep
## Stand Fast, the Bulwark's Specialization: while the player stands still the
## crowd cannot push them, and each blow is answered against everyone who
## touches them.

const _STILL: float = 0.6
const _TOUCH: float = 1.7
const _WHO: StringName = &"stand_fast"

var _is_still: bool = false

@onready var _crowd: PlayerCrowdPush = player.get_node("CrowdPush") as PlayerCrowdPush


func _step(_delta: float) -> void:
	_is_still = player.is_on_floor() and player.get_move_direction().length() < 0.1 and player.get_horizontal_speed() < _STILL
	if _is_still:
		_crowd.ignored_by[_WHO] = true
	elif player.get_move_direction().length() > 0.1:
		_crowd.ignored_by.erase(_WHO)


func _end() -> void:
	_crowd.ignored_by.erase(_WHO)


func _on_answered(blow: AegisBlow, _foes: Dictionary) -> void:
	if not _is_still:
		return
	var hit: HitInfo = aegis.make_hit(&"stand_fast", aegis.get_answer_damage(), 6.0)
	var here: Vector3 = player.global_position
	for foe in LightningTargets.around(self, here, _TOUCH):
		if blow.striker == null or foe.get_key() != blow.striker.get_key():
			foe.strike(hit, RiftSpots.flat(foe.get_position() - here).normalized())
	AegisFx.ring(self, here, _TOUCH)
