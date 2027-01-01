class_name Foe
extends RefCounted
## One enemy, of the swarm or a boss, remembered from tick to tick. For
## attacks that follow their target.
##
##   for foe in Foe.toughest(self, global_position, 14.0, 2):
##       if foe.is_alive(): strike(foe.get_position())

var _horde: HordeSim
var _serial: int = -1
var _boss: BigEnemy
var _key: int = 0
var _last_place: Vector3 = Vector3.ZERO


static func from_swarm(horde: HordeSim, index: int) -> Foe:
	var foe: Foe = Foe.new()
	foe._horde = horde
	foe._serial = horde.agents.serials[index]
	foe._key = foe._serial
	foe._last_place = horde.agents.positions[index]
	return foe


static func from_boss(boss: BigEnemy) -> Foe:
	var foe: Foe = Foe.new()
	foe._boss = boss
	foe._key = -boss.get_instance_id()
	foe._last_place = boss.global_position
	return foe


func is_alive() -> bool:
	if _serial != -1:
		return get_index() != -1
	return is_instance_valid(_boss) and _boss.is_alive()


## Its place in the swarm's arrays now. -1 for a boss or a dead enemy.
func get_index() -> int:
	if _serial == -1 or not is_instance_valid(_horde):
		return -1
	return _horde.agents.find(_serial)


## Where it stands, or where it was last seen alive.
func get_position() -> Vector3:
	if is_alive():
		var index: int = get_index()
		_last_place = _horde.agents.positions[index] if index != -1 else _boss.global_position
	return _last_place


## The shape of its body, for effects that copy it.
func get_body() -> BodyKind:
	var index: int = get_index()
	if index == -1:
		return BodyKind.plain()
	return _horde.get_body(index)


## How big its body is. 1 is an enemy of normal size.
func get_body_scale() -> float:
	var index: int = get_index()
	if index != -1:
		return _horde.enemy_types[_horde.agents.type_ids[index]].body_scale
	return _boss.body_scale if is_instance_valid(_boss) else 1.0


## The boss it is, or null.
func get_boss() -> BigEnemy:
	return _boss if is_instance_valid(_boss) else null


## Health left, from 0 to 1.
func get_health_share() -> float:
	if not is_alive():
		return 0.0
	var index: int = get_index()
	if index != -1:
		return _horde.agents.healths[index] / maxf(_horde.agents.max_healths[index], 1.0)
	return _boss.health.get_ratio()


## Its serial, or a boss's instance id made negative.
func get_key() -> int:
	return _key


## Hits it, if it still lives. `direction` is flat.
func strike(hit: HitInfo, direction: Vector3) -> void:
	if not is_alive():
		return
	var index: int = get_index()
	if index != -1:
		_horde.damage_agent(index, hit, direction)
	else:
		_boss.take_hit(hit, direction)


## Up to `count` enemies in range: bosses first, then those with the most
## health, the nearer ones first among equals. No two stand closer together
## than `gap`.
static func toughest(source: Node, origin: Vector3, reach: float, count: int, gap: float = 2.5) -> Array[Foe]:
	var found: Array[Foe] = []
	for enemy in Hits.get_big_enemies(source):
		if found.size() < count and enemy.get_flat_distance_to(origin) <= reach + enemy.radius:
			found.append(from_boss(enemy))
	var horde: HordeSim = HordeSim.find(source)
	if horde == null:
		return found
	var in_range: PackedInt32Array = horde.query_circle(origin, reach)
	var healths: PackedFloat32Array = horde.agents.healths
	var positions: PackedVector3Array = horde.agents.positions
	while found.size() < count:
		var best: int = -1
		var best_score: float = 0.0
		for index in in_range:
			var score: float = healths[index] * (1.2 - 0.4 * positions[index].distance_to(origin) / reach)
			if score > best_score and _is_apart(positions[index], found, gap):
				best_score = score
				best = index
		if best == -1:
			break
		found.append(from_swarm(horde, best))
	return found


static func _is_apart(place: Vector3, found: Array[Foe], gap: float) -> bool:
	for foe in found:
		if foe._last_place.distance_to(place) < gap:
			return false
	return true
