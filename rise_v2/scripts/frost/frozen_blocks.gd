class_name FrozenBlocks
extends RefCounted
## One Block, the Cryomancer's Core: Frozen enemies that stand close
## together feel a share of each other's hits. Owned by IceRules, which
## holds the numbers that class steps change.
##
## A hit is written down and passed on in the next tick, a few at a time.
## What is passed on is not passed on again.

## Frozen enemies this close together are one block, in meters.
const GAP: float = 1.4
## How many others feel a hit.
const OTHERS: int = 5
const _MAX_WAITING: int = 60
const _PER_TICK: int = 14

var _sim: HordeSim
var _ice: IceRules
## Each: [serial, damage, source, place].
var _waiting: Array[Array] = []


func _init(sim: HordeSim, ice: IceRules) -> void:
	_sim = sim
	_ice = ice


func get_block(index: int, most: int) -> PackedInt32Array:
	var positions: PackedVector3Array = _sim.agents.positions
	var found: PackedInt32Array = PackedInt32Array()
	var seen: Dictionary = {index: true}
	var open: Array[int] = [index]
	while not open.is_empty() and found.size() < most:
		var from: int = open.pop_front()
		for other in _sim.query_circle(positions[from], GAP):
			if seen.has(other) or not _belongs(other):
				continue
			seen[other] = true
			open.append(other)
			found.append(other)
			if found.size() >= most:
				break
	return found


func book(index: int, hit: HitInfo) -> void:
	if _waiting.size() < _MAX_WAITING and _belongs(index):
		_waiting.append([_sim.agents.serials[index], hit.damage * _ice.block_share, hit.source, _sim.agents.positions[index]])


func step() -> void:
	for n in mini(_waiting.size(), _PER_TICK):
		var share: Array = _waiting.pop_front()
		var hit: HitInfo = HitInfo.new()
		hit.damage = share[1]
		hit.is_secondary = true
		hit.school = Schools.School.FROST
		hit.source = share[2]
		# If the hit killed the enemy, the block goes on from the nearest.
		var index: int = _sim.agents.find(share[0])
		var left: int = OTHERS
		if index == -1:
			index = _find_near(share[3])
			if index == -1:
				continue
			_sim.damage_agent(index, hit, Vector3.ZERO)
			left -= 1
		for other in get_block(index, left):
			_sim.damage_agent(other, hit, Vector3.ZERO)
		if _ice.block_takes_brittle:
			_reach_bosses(share[3], hit)


func _reach_bosses(place: Vector3, hit: HitInfo) -> void:
	for enemy in Hits.get_big_enemies(_sim):
		if _ice.get_boss_ice(enemy) != null and enemy.get_flat_distance_to(place) <= enemy.radius + GAP * 1.5:
			enemy.take_hit(hit, Vector3.ZERO)


func _find_near(place: Vector3) -> int:
	for index in _sim.query_circle(place, GAP):
		if _belongs(index):
			return index
	return -1


func _belongs(index: int) -> bool:
	return _ice.is_frozen(index) or (_ice.block_takes_brittle and _ice.is_brittle(index))
