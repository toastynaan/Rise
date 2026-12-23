class_name KickTargets
extends RefCounted
## Finds the enemies the player can kick off in the White Crane Fusion, and
## remembers which were kicked. Each can be kicked once for each time it is
## iced. Used by WhiteCraneRule.
##
##   targets.find_below()            the one the player has come down on
##   targets.find_next(8.0, look)    the one to fly to
##   targets.kicked                  Foe keys

## How close the player must come to an iced enemy, flat and in height.
const _REACH: float = 1.35
const _LOWEST: float = 0.4
const _HIGHEST: float = 2.5
## Half the angle in which a flight bends toward the next iced enemy.
const _AIM: float = 0.5
const _NEAREST_LANDING: float = 2.2

var kicked: Dictionary = {}

var _horde: HordeSim
var _player: PlayerController


func _init(horde: HordeSim, player: PlayerController) -> void:
	_horde = horde
	_player = player


## The iced enemy that lies closest to the way the player looks.
func find_next(distance: float, look: Vector3) -> Foe:
	var here: Vector3 = _player.global_position
	var best: Foe = null
	var best_score: float = INF
	for foe in LightningTargets.around(_player, here, distance):
		var offset: Vector3 = RiftSpots.flat(foe.get_position() - here)
		if offset.length() < _NEAREST_LANDING or offset.angle_to(look) > _AIM or not _can_kick(foe):
			continue
		# Far ones are better: they carry the player across the room.
		var score: float = offset.angle_to(look) * 6.0 - offset.length() * 0.3
		if score < best_score:
			best_score = score
			best = foe
	return best


func find_below() -> Foe:
	var here: Vector3 = _player.global_position
	var height: float = here.y - _horde.nav.height_at(here)
	var foes: Array[Foe] = LightningTargets.around(_player, here, _REACH)
	foes.sort_custom(func(a: Foe, b: Foe) -> bool: return RiftSpots.flat_distance(a.get_position(), here) < RiftSpots.flat_distance(b.get_position(), here))
	for foe in foes:
		var top: float = _HIGHEST
		if foe.get_boss() != null:
			top += foe.get_boss().body_scale
		if height >= _LOWEST and height <= top and _can_kick(foe):
			return foe
	return null


func _can_kick(foe: Foe) -> bool:
	return not kicked.has(foe.get_key()) and is_iced(foe)


func is_iced(foe: Foe) -> bool:
	var ice: IceRules = _horde.status.ice
	if foe.get_index() != -1:
		return ice.is_iced(foe.get_index())
	return foe.is_alive() and ice.get_boss_ice(foe.get_boss()) != null


## Whoever thaws can be kicked again after the next freeze.
func forget_thawed() -> void:
	var ice: IceRules = _horde.status.ice
	for key: int in kicked.keys():
		var is_still_iced: bool = false
		if key >= 0:
			var index: int = _horde.agents.find(key)
			is_still_iced = index != -1 and ice.is_iced(index)
		else:
			var enemy: BigEnemy = instance_from_id(-key) as BigEnemy
			is_still_iced = enemy != null and ice.get_boss_ice(enemy) != null
		if not is_still_iced:
			kicked.erase(key)
