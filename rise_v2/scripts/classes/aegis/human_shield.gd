extends AegisStep
## Human Shield, the Bulwark's Mythic: while Broken every second blow lands on
## the nearest Branded enemy in place of the player and uses up its Brand. At
## most eight for each break.

const _MOST: int = 8
const _REACH: float = 10.0
const _WORTH: float = 2.0

var _blows: int = 0
var _taken: int = 0
var _due: Array[Foe] = []


func _on_horde_ready() -> void:
	super()
	barrier.diverters.append(_divert)


func _end() -> void:
	barrier.diverters.erase(_divert)


func _on_broke(_broken: BarrierBreak) -> void:
	_blows = 0
	_taken = 0


func _divert(_blow: AegisBlow) -> bool:
	_blows += 1
	if _blows % 2 == 1 or _taken >= _MOST:
		return false
	var found: Array[Foe] = AegisBrand.find(self, player.global_position, _REACH, 1)
	if found.is_empty():
		return false
	_taken += 1
	AegisBrand.take_off(horde, found[0])
	_due.append(found[0])
	return true


func _step(_delta: float) -> void:
	var due: Array[Foe] = _due
	_due = []
	for foe in due:
		var way: Vector3 = RiftSpots.flat(foe.get_position() - player.global_position).normalized()
		AegisFx.streak(self, player.global_position, foe.get_position())
		AegisFx.stamp(self, foe.get_position(), way, 1.4)
		foe.strike(aegis.make_hit(&"human_shield", aegis.get_answer_damage() * _WORTH, 9.0), way)
