class_name Prey
extends RefCounted
## One enemy that a Blood power has its teeth in, swarm or boss, kept from
## one tick to the next.
##
##   var prey: Prey = Prey.toughest(self, place, 14.0)
##   if prey != null and prey.is_alive():
##       prey.strike(hit, direction)
##
## The finders return null when nothing is in range. Pass the keys of
## enemies to leave out in `skip`. Several powers can hold the same enemy.

## Bosses and heavy enemies count as this much more wounded or tough.
const _BOSS_WEIGHT: float = 100.0
const _HEAVY_WEIGHT: float = 2.0

## The enemy's serial, or a boss's instance id made negative.
var key: int = 0

var _horde: HordeSim
var _boss: BigEnemy
## Where it was last seen alive.
var _place: Vector3 = Vector3.ZERO


static func nearest(source: Node, origin: Vector3, max_range: float, skip: Dictionary = {}) -> Prey:
	return _find(source, origin, max_range, skip, func(_horde: HordeSim, _index: int, distance: float) -> float: return 1000.0 - distance, func(_enemy: BigEnemy, distance: float) -> float: return 1000.0 - distance)


## The one with the most health. A boss comes first.
static func toughest(source: Node, origin: Vector3, max_range: float, skip: Dictionary = {}) -> Prey:
	return _find(source, origin, max_range, skip, func(horde: HordeSim, index: int, _distance: float) -> float: return horde.get_agent_health(index), func(enemy: BigEnemy, _distance: float) -> float: return enemy.health.get_current_health() * _BOSS_WEIGHT)


## The one with the most wounds. A wound on a tough enemy counts for more.
static func most_wounded(source: Node, origin: Vector3, max_range: float, skip: Dictionary = {}) -> Prey:
	var weigh: Callable = func(horde: HordeSim, index: int, _distance: float) -> float:
		var count: float = horde.wounds.get_count(index)
		if horde.is_agent_heavy(index):
			count *= _HEAVY_WEIGHT
		return count
	return _find(source, origin, max_range, skip, weigh, func(enemy: BigEnemy, _distance: float) -> float: return enemy.status.wounds * _BOSS_WEIGHT)


static func of_index(horde: HordeSim, index: int) -> Prey:
	var prey: Prey = Prey.new()
	prey._horde = horde
	prey.key = horde.agents.serials[index]
	prey._place = horde.get_agent_position(index)
	return prey


static func of_boss(source: Node, enemy: BigEnemy) -> Prey:
	var prey: Prey = Prey.new()
	prey._horde = HordeSim.find(source)
	prey._boss = enemy
	prey.key = -enemy.get_instance_id()
	prey._place = enemy.global_position
	return prey


func is_alive() -> bool:
	if is_boss():
		return is_instance_valid(_boss) and _boss.is_alive()
	return is_instance_valid(_horde) and _horde.agents.find(key) != -1


func is_boss() -> bool:
	return key < 0


## True for a boss or a heavy enemy.
func is_tough() -> bool:
	if is_boss():
		return true
	var index: int = get_index()
	return index != -1 and _horde.is_agent_heavy(index)


## Its place in the swarm in this tick. -1 for a boss, or once it is dead.
func get_index() -> int:
	if is_boss():
		return -1
	return _horde.agents.find(key)


## Where its feet are. Once dead, where it died.
func get_place() -> Vector3:
	if is_alive():
		if is_boss():
			_place = _boss.global_position
		else:
			_place = _horde.get_agent_position(get_index())
	return _place


## The size of its body. 1 is a Crawler.
func get_size() -> float:
	if not is_alive():
		return 1.0
	if is_boss():
		return _boss.body_scale
	return _horde.enemy_types[_horde.agents.type_ids[get_index()]].body_scale


func get_health() -> float:
	if not is_alive():
		return 0.0
	if is_boss():
		return _boss.health.get_current_health()
	return _horde.get_agent_health(get_index())


func get_wounds() -> int:
	if not is_alive():
		return 0
	if is_boss():
		return _horde.wounds.get_boss_count(_boss)
	return _horde.wounds.get_count(get_index())


func open(amount: int, damage: float) -> void:
	if not is_alive():
		return
	if is_boss():
		_horde.wounds.open_boss(_boss, amount, damage)
	else:
		_horde.wounds.open(get_index(), amount, damage)


## Shares its wounds with a swarm enemy. See Wounds.join().
func join(index: int) -> void:
	if not is_alive():
		return
	if is_boss():
		_horde.wounds.join_boss(_boss, index)
	else:
		_horde.wounds.join(get_index(), index)


## See Wounds.burst().
func burst(per_wound: float, keep: float, source: StringName) -> int:
	if not is_alive():
		return 0
	if is_boss():
		return _horde.wounds.burst_boss(_boss, per_wound, keep, source)
	return _horde.wounds.burst(get_index(), per_wound, keep, source)


## Slows a boss, by a share, for a short time.
func boss_slow(share: float, seconds: float) -> void:
	if is_alive() and is_boss() and _boss.status.get_time(Status.Kind.CHILLED) < seconds:
		_boss.status.put(Status.Kind.CHILLED, seconds, share)


func strike(hit: HitInfo, direction: Vector3) -> void:
	if not is_alive():
		return
	if is_boss():
		_boss.take_hit(hit, direction)
	else:
		_horde.damage_agent(get_index(), hit, direction)


## The enemy in range that weighs the most, if it weighs anything.
static func _find(source: Node, origin: Vector3, max_range: float, skip: Dictionary, weigh: Callable, weigh_boss: Callable) -> Prey:
	var horde: HordeSim = HordeSim.find(source)
	if horde == null:
		return null
	var best_index: int = -1
	var best_boss: BigEnemy = null
	var best: float = 0.0
	for index in horde.query_circle(origin, max_range):
		if skip.has(horde.agents.serials[index]):
			continue
		var weight: float = weigh.call(horde, index, origin.distance_to(horde.get_agent_position(index)))
		if weight > best:
			best = weight
			best_index = index
	for enemy in Hits.get_big_enemies(source):
		var distance: float = enemy.get_flat_distance_to(origin) - enemy.radius
		if distance > max_range or skip.has(-enemy.get_instance_id()):
			continue
		var weight: float = weigh_boss.call(enemy, distance)
		if weight > best:
			best = weight
			best_boss = enemy
	if best_boss != null:
		return of_boss(source, best_boss)
	if best_index != -1:
		return of_index(horde, best_index)
	return null
