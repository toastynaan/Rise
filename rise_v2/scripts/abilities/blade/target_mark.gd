class_name TargetMark
extends RefCounted
## Remembers the enemy that stands at a place, to ask after an attack
## whether it died. Only good within the same physics tick.

const _REACH: float = 0.5

var _horde: HordeSim
var _index: int = -1
var _boss: BigEnemy


func _init(source: Node, position: Vector3) -> void:
	for enemy in Hits.get_big_enemies(source):
		if enemy.global_position.distance_to(position) < _REACH:
			_boss = enemy
			return
	_horde = HordeSim.find(source)
	if _horde != null:
		_index = _horde.find_nearest(position, _REACH)


func is_dead() -> bool:
	if _boss != null:
		return not is_instance_valid(_boss) or not _boss.is_alive()
	return _index != -1 and _horde.get_agent_health(_index) <= 0.0
