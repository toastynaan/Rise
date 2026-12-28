class_name MarkRules
extends RefCounted
## Who is Marked, who is Fading, and what taking a soul means. Owned by
## HordeStatus (`horde.status.marks`). Find it with MarkRules.find(self).
##
## Marked. mark(index), mark_boss(enemy), is_marked(index),
##   is_boss_marked(enemy), find_marked_near(place, radius)
##   Every hit with the status Marked does it too. Souls pays for the dead.
##
## Fading. A Marked enemy whose health is at or below the line.
##   is_fading(index), is_boss_fading(enemy), find_fading_near(place, radius)
##   `fading` holds all of them, made anew each tick.
##   `line` is the same for every Soul power. raise_line(index, share, seconds)
##   lifts it for one enemy. Nothing lifts it above MOST_LINE.
##
## Taking souls.
##   execute(index, source)               a Fading normal enemy dies. A Marked
##                                        heavy one is bitten instead
##   execute_near(place, radius, source)  the same for all in a circle, bosses
##                                        too. Returns where the dead stood
##   execute_foe(foe, source)             the same for a Foe
##   bite(index, source), bite_boss(enemy, source)
##                                        5% and 1% of full health, once every
##                                        three seconds for one enemy
##   kill(index, source)                  a normal enemy dies at any health.
##                                        Not counted as an execution
## `executed` is sent for each execution. Do not hit anybody from a handler:
## note it, and act in the next tick.
##
## `damage_listeners` hear what each hit really took from the swarm, side
## effects included: func(index, hit, amount). `boss_damage_listeners` the
## same for bosses: func(enemy, hit, amount). They must not deal damage.
##
## SoulRules, on the player, sets the numbers of ranks, passives and class
## steps. The grey body is in the mannequin shader, the soul in FadingView.

signal executed(serial: int, place: Vector3, source: StringName)
## A Marked boss lost enough health to give this many Souls.
signal boss_drained(enemy: BigEnemy, souls: int)

const BASE_LINE: float = 0.3
const MOST_LINE: float = 0.5
const MARK_TIME: float = 6.0
const MARK_POWER: float = 0.15
const HEAVY_BITE: float = 0.05
const BOSS_BITE: float = 0.01
const BITE_AGAIN: float = 3.0
## A Marked boss gives a Soul each time it loses this share of its health.
const BOSS_SOUL_SHARE: float = 0.02
## Seconds in which a body turns grey.
const _GREY_TIME: float = 0.25
const _LOOK_SHIFT: int = 22
const _PRUNE_TICKS: int = 120
const _MARKED: int = 1 << Status.Kind.MARKED

var line: float = BASE_LINE
## Weary Flesh: the line for an enemy with a state of another school. 0 is off.
var weary_line: float = 0.0
## Made anew every tick. An enemy may have died since: check is_fading().
var fading: PackedInt32Array = PackedInt32Array()
var damage_listeners: Array[Callable] = []
var boss_damage_listeners: Array[Callable] = []
## Beheads the Condemned. Null without the Death Warrant Fusion.
var warrant: DeathWarrantRule

var _sim: HordeSim
var _status: HordeStatus
var _view: FadingView
var _tick: int = 0
## Lines raised for single enemies, by serial: [share, last tick].
var _raised: Dictionary = {}
## The tick from which each can be bitten again. Bosses by instance id, made
## negative.
var _bite_ticks: Dictionary = {}
## Health each boss lost while Marked that has not paid for a Soul yet.
var _boss_losses: Dictionary = {}


static func find(node: Node) -> MarkRules:
	var horde: HordeSim = HordeSim.find(node)
	return horde.status.marks if horde != null and horde.status != null else null


func _init(sim: HordeSim, status: HordeStatus) -> void:
	_sim = sim
	_status = status


# --- Marked -----------------------------------------------------------------

func mark(index: int, seconds: float = MARK_TIME, power: float = MARK_POWER) -> void:
	if _sim.agents.healths[index] > 0.0:
		_status.put(index, Status.Kind.MARKED, seconds, power)


func mark_boss(enemy: BigEnemy, seconds: float = MARK_TIME) -> void:
	enemy.status.put(Status.Kind.MARKED, seconds, MARK_POWER)


func mark_foe(foe: Foe, seconds: float = MARK_TIME) -> void:
	if foe.get_index() != -1:
		mark(foe.get_index(), seconds)
	elif foe.is_alive():
		mark_boss(foe.get_boss(), seconds)


func is_marked(index: int) -> bool:
	return _sim.agents.status_flags[index] & _MARKED != 0


func is_boss_marked(enemy: BigEnemy) -> bool:
	return enemy.status.has(Status.Kind.MARKED)


func find_marked_near(place: Vector3, radius: float) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for index in _sim.query_circle(place, radius):
		if is_marked(index):
			found.append(index)
	return found


# --- Fading -----------------------------------------------------------------

## The share of its health at which this enemy starts Fading.
func get_line(index: int) -> float:
	var share: float = line
	if weary_line > share and _sim.agents.status_flags[index] & ~_MARKED != 0:
		share = weary_line
	if not _raised.is_empty():
		var entry: Array = _raised.get(_sim.agents.serials[index], [])
		if not entry.is_empty() and int(entry[1]) >= _tick:
			share = maxf(share, entry[0])
	return minf(share, MOST_LINE)


## Heavy enemies fade too, but nothing executes them.
func is_fading(index: int) -> bool:
	var health: float = _sim.agents.healths[index]
	return health > 0.0 and is_marked(index) and health <= _sim.agents.max_healths[index] * get_line(index)


func is_boss_fading(enemy: BigEnemy) -> bool:
	return enemy.is_alive() and is_boss_marked(enemy) and enemy.health.get_ratio() <= minf(line, MOST_LINE)


func is_foe_fading(foe: Foe) -> bool:
	if foe.get_index() != -1:
		return is_fading(foe.get_index())
	return foe.is_alive() and is_boss_fading(foe.get_boss())


func find_fading_near(place: Vector3, radius: float) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for index in _sim.query_circle(place, radius):
		if is_fading(index):
			found.append(index)
	return found


func raise_line(index: int, share: float, seconds: float) -> void:
	_raised[_sim.agents.serials[index]] = [share, _tick + _ticks(seconds)]


# --- Taking souls -----------------------------------------------------------

## True if it died. `direction` and `force` throw the body. With `vanishes`
## it leaves none.
func execute(index: int, source: StringName, direction: Vector3 = Vector3.ZERO, force: float = 2.0, vanishes: bool = false) -> bool:
	if _sim.is_agent_heavy(index):
		bite(index, source)
		return false
	if not is_fading(index):
		return false
	var serial: int = _sim.agents.serials[index]
	var place: Vector3 = _sim.agents.positions[index]
	kill(index, source, direction, force, vanishes)
	executed.emit(serial, place, source)
	return true


## The places of those that died.
func execute_near(place: Vector3, radius: float, source: StringName) -> PackedVector3Array:
	var dead: PackedVector3Array = PackedVector3Array()
	for index in _sim.query_circle(place, radius):
		var stood: Vector3 = _sim.agents.positions[index]
		if execute(index, source, RiftSpots.flat(stood - place).normalized()):
			dead.append(stood)
	for enemy in Hits.get_big_enemies(_sim):
		if enemy.get_flat_distance_to(place) <= radius + enemy.radius:
			bite_boss(enemy, source)
	return dead


func execute_foe(foe: Foe, source: StringName, direction: Vector3 = Vector3.ZERO, force: float = 2.0) -> bool:
	if foe.get_index() != -1:
		return execute(foe.get_index(), source, direction, force)
	if foe.is_alive():
		bite_boss(foe.get_boss(), source)
	return false


func can_bite(index: int) -> bool:
	return is_marked(index) and _sim.agents.healths[index] > 0.0 and _is_past(_sim.agents.serials[index])


func can_bite_boss(enemy: BigEnemy) -> bool:
	return enemy.is_alive() and is_boss_marked(enemy) and _is_past(-enemy.get_instance_id())


## Takes 5% of the full health of a Marked heavy enemy, `scale` times.
func bite(index: int, source: StringName, scale: float = 1.0) -> bool:
	if not can_bite(index):
		return false
	_bite_ticks[_sim.agents.serials[index]] = _tick + _ticks(BITE_AGAIN)
	SoulFx.bite(_sim, _sim.agents.positions[index], _sim.enemy_types[_sim.agents.type_ids[index]].body_scale)
	_sim.damage_agent(index, _make_hit(_sim.agents.max_healths[index] * HEAVY_BITE * scale, source), Vector3.ZERO)
	return true


## Takes 1% of the full health of a Marked boss, `scale` times. Never kills.
func bite_boss(enemy: BigEnemy, source: StringName, scale: float = 1.0) -> bool:
	var key: int = -enemy.get_instance_id()
	if not enemy.is_alive() or not is_boss_marked(enemy) or not _is_past(key):
		return false
	_bite_ticks[key] = _tick + _ticks(BITE_AGAIN)
	SoulFx.bite(_sim, enemy.global_position, enemy.body_scale)
	var most: float = (enemy.health.get_current_health() - 1.0) / enemy.status.get_damage_scale()
	var hit: HitInfo = _make_hit(minf(enemy.health.max_health * BOSS_BITE * scale, most), source)
	if hit.damage > 0.0:
		enemy.take_hit(hit, Vector3.ZERO)
	return true


## Bites a heavy enemy or a boss. False for a normal enemy.
func bite_foe(foe: Foe, source: StringName, scale: float = 1.0) -> bool:
	var index: int = foe.get_index()
	if index != -1:
		return _sim.is_agent_heavy(index) and bite(index, source, scale)
	return foe.is_alive() and bite_boss(foe.get_boss(), source, scale)


func kill(index: int, source: StringName, direction: Vector3 = Vector3.ZERO, force: float = 2.0, vanishes: bool = false) -> void:
	var hit: HitInfo = _make_hit(_sim.agents.healths[index] + 1.0, source)
	hit.is_secondary = false
	hit.execute_below = 1.0
	hit.force = force
	hit.vanishes = vanishes
	SoulFx.tear(_sim, _sim.agents.positions[index], _sim.agents.yaws[index], _sim.get_body(index))
	_sim.damage_agent(index, hit, direction)


func _make_hit(damage: float, source: StringName) -> HitInfo:
	var hit: HitInfo = HitInfo.new()
	hit.school = Schools.School.SOUL
	hit.damage = damage
	hit.source = source
	hit.is_secondary = true
	return hit


# --- Inside -----------------------------------------------------------------

## HordeDamage reports every hit here, before the health is gone.
func note_damage(index: int, hit: HitInfo, damage: float) -> void:
	for listener in damage_listeners:
		listener.call(index, hit, minf(damage, _sim.agents.healths[index]))


## BigEnemy reports every hit here.
func note_boss_hit(enemy: BigEnemy, hit: HitInfo, damage: float) -> void:
	for listener in boss_damage_listeners:
		listener.call(enemy, hit, damage)


## BigEnemy reports all health it loses here, from burning too.
func note_boss_loss(enemy: BigEnemy, amount: float) -> void:
	if not is_boss_marked(enemy):
		return
	var id: int = enemy.get_instance_id()
	var price: float = enemy.health.max_health * BOSS_SOUL_SHARE
	var owed: float = float(_boss_losses.get(id, 0.0)) + amount
	var souls: int = floori(owed / price)
	_boss_losses[id] = owed - souls * price
	if souls > 0:
		boss_drained.emit(enemy, souls)


## Called once per tick by HordeStatus.
func step(delta: float) -> void:
	_tick += 1
	fading.clear()
	var agents: HordeAgents = _sim.agents
	var flags: PackedInt32Array = agents.status_flags
	for i in agents.count:
		if flags[i] & _MARKED == 0:
			if agents.soul_looks[i] != 0:
				agents.fade_times[i] = 0.0
				agents.soul_looks[i] = 0
			continue
		if is_fading(i):
			fading.append(i)
			agents.fade_times[i] += delta
			agents.soul_looks[i] = (3 if agents.fade_times[i] >= _GREY_TIME else 2) << _LOOK_SHIFT
		else:
			agents.fade_times[i] = 0.0
			agents.soul_looks[i] = 1 << _LOOK_SHIFT
	if _view == null and not fading.is_empty():
		_view = FadingView.new()
		_view.horde = _sim
		_sim.add_child(_view)
	if _tick % _PRUNE_TICKS == 0:
		_forget_old()


func _forget_old() -> void:
	for serial: int in _raised.keys():
		if int(_raised[serial][1]) < _tick:
			_raised.erase(serial)
	for key: int in _bite_ticks.keys():
		if int(_bite_ticks[key]) < _tick:
			_bite_ticks.erase(key)
	for id: int in _boss_losses.keys():
		if not is_instance_id_valid(id):
			_boss_losses.erase(id)


func _is_past(key: int) -> bool:
	return int(_bite_ticks.get(key, 0)) <= _tick


func _ticks(seconds: float) -> int:
	return roundi(seconds * Engine.physics_ticks_per_second)
