class_name SkyCrossing
extends Node3D
## One cast of Crossed Skies. Pairs of normal enemies trade places, six
## pairs a second. Both are Shocked, and one bolt runs between the two. The
## pairs are chosen so that the bolts cross.
##
## Made by the ability: call find_pairs() before it is added to the level.

const _GAP_TICKS: int = 10
const _LEAST_APART: float = 5.0
const _MOST_TICKS: int = 240

var player: PlayerController
var hit: HitInfo
## Carries the charge that the enemies get. It is never dealt.
var shock: HitInfo
## Serials: [one near the player, one far off].
var pairs: Array[Array] = []

var _wait: int = 1
var _tick: int = 0


func find_pairs(horde: HordeSim, near_reach: float, far_reach: float, most: int) -> void:
	var center: Vector3 = player.global_position
	var agents: HordeAgents = horde.agents
	var near: Array[int] = []
	var far: Array[int] = []
	for index in horde.query_circle(center, far_reach):
		if not horde.status.rift.can_relocate(index) or not horde.is_reachable(agents.positions[index]):
			continue
		if RiftSpots.flat_distance(agents.positions[index], center) <= near_reach:
			near.append(index)
		else:
			far.append(index)
	var distances: Callable = func(a: int, b: int) -> bool: return agents.positions[a].distance_squared_to(center) < agents.positions[b].distance_squared_to(center)
	near.sort_custom(distances)
	far.sort_custom(distances)
	far.reverse()
	# Those furthest off that still leave some way to go.
	far = far.filter(func(index: int) -> bool: return RiftSpots.flat_distance(agents.positions[index], center) >= near_reach + _LEAST_APART * 0.5)
	var count: int = mini(most, mini(near.size(), far.size()))
	near.resize(count)
	far.resize(count)
	if count == 0:
		return
	# Sorted across the view in opposite ways, the lines cross.
	var middle: Vector3 = Vector3.ZERO
	for index in far:
		middle += agents.positions[index] / count
	var side: Vector3 = RiftSpots.flat(middle - center).normalized().cross(Vector3.UP)
	near.sort_custom(func(a: int, b: int) -> bool: return (agents.positions[a] - center).dot(side) < (agents.positions[b] - center).dot(side))
	far.sort_custom(func(a: int, b: int) -> bool: return (agents.positions[a] - center).dot(side) > (agents.positions[b] - center).dot(side))
	for n in count:
		pairs.append([agents.serials[near[n]], agents.serials[far[n]]])


func _physics_process(_delta: float) -> void:
	_tick += 1
	_wait -= 1
	if pairs.is_empty() or _tick > _MOST_TICKS:
		queue_free()
		return
	if _wait > 0:
		return
	var rule: DimensionalStormRule = DimensionalStormRule.find(self)
	if rule == null:
		queue_free()
		return
	var horde: HordeSim = HordeSim.find(self)
	var rift: RiftRules = horde.status.rift
	while not pairs.is_empty():
		var first: int = horde.agents.find(pairs[0][0])
		var second: int = horde.agents.find(pairs[0][1])
		if first == -1 or second == -1 or not rift.can_relocate(first) or not rift.can_relocate(second):
			pairs.pop_front()
			continue
		# All six bolts of this second are gone. It waits.
		if not rule.claim():
			return
		_trade(rule, horde, first, second)
		pairs.pop_front()
		_wait = _GAP_TICKS
		return


func _trade(rule: DimensionalStormRule, horde: HordeSim, first: int, second: int) -> void:
	var here: Vector3 = horde.agents.positions[first]
	var there: Vector3 = horde.agents.positions[second]
	var skip: Dictionary = {}
	for index: int in [first, second]:
		var serial: int = horde.agents.serials[index]
		skip[serial] = true
		rule.spare(serial)
		horde.status.shock.shock(index, shock.status_time, shock.status_power)
	horde.status.rift.relocate(first, there)
	horde.status.rift.relocate(second, here)
	rule.strike_line(here, there, hit, skip)
	Sfx.play(&"bolt", -8.0)
