extends TraitRule
## Pack Leader (Summoner). A skeleton warrior always follows the player. When
## it falls, another one climbs up a little later.

const _COUNT: float = 1.0
const _BETTER_COUNT: float = 3.0
const _AGAIN_AFTER: float = 5.0
## As good as forever.
const _LIFE: float = 100000.0

var _pack: Array[Summon] = []
var _wait: float = 0.0


func _step(delta: float) -> void:
	_wait -= delta
	var army: ArmySim = ArmySim.find(self)
	if army == null or _wait > 0.0:
		return
	_pack = _pack.filter(func(summon: Summon) -> bool: return summon in army.summons)
	if _pack.size() >= int(grade(_COUNT, _BETTER_COUNT)):
		return
	_wait = _AGAIN_AFTER
	var summon: Summon = army.raise_passing(player.global_position - player.get_facing_direction() * 1.5, _LIFE, &"pack_leader")
	if summon != null:
		_pack.append(summon)


func _end() -> void:
	var army: ArmySim = ArmySim.find(self)
	if army == null:
		return
	for summon in _pack:
		if summon in army.summons:
			army.dismiss(summon)
