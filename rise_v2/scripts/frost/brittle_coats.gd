class_name BrittleCoats
extends RefCounted
## The ice on every Brittle enemy. Owned by IceRules, which others call.
##
## An enemy is known by a key: its serial, or a boss's instance id made
## negative.

const STORED_SHARE: float = 0.3
const HEAVY_PACE: float = 0.5
const BOSS_PACE: float = 0.6
## The most one break deals, as a share of full health.
const HEAVY_LIMIT: float = 0.25
const BOSS_LIMIT: float = 0.05
## Seconds after a break before the enemy can be Brittle again.
const GUARD: float = 6.0
const _LOOK_RISE: float = 5.0

var _sim: HordeSim
var _status: HordeStatus
var _coats: Dictionary = {}
## The tick from which an enemy can be Brittle again.
var _guards: Dictionary = {}


func _init(sim: HordeSim, status: HordeStatus) -> void:
	_sim = sim
	_status = status


func is_empty() -> bool:
	return _coats.is_empty()


func has(key: int) -> bool:
	return _coats.has(key)


func find(key: int) -> BrittleIce:
	return _coats.get(key)


func can_cover(key: int) -> bool:
	return not _coats.has(key) and Engine.get_physics_frames() >= int(_guards.get(key, 0))


func cover(index: int, seconds: float) -> BrittleIce:
	var agents: HordeAgents = _sim.agents
	var ice: BrittleIce = _add(agents.serials[index], seconds, agents.max_healths[index] * HEAVY_LIMIT)
	if ice != null:
		ice.pace = HEAVY_PACE
		_status.refresh_slow(index)
	return ice


func cover_boss(enemy: BigEnemy, seconds: float) -> BrittleIce:
	if not enemy.is_alive():
		return null
	var ice: BrittleIce = _add(-enemy.get_instance_id(), seconds, enemy.health.max_health * BOSS_LIMIT)
	if ice != null:
		ice.pace = BOSS_PACE
		ice.boss = enemy
	return ice


## Forgets the ice of an enemy that died.
func drop(key: int) -> void:
	_coats.erase(key)


## Breaks the ice: the enemy takes what is stored. False if there was none.
func shatter(key: int, strength: float) -> bool:
	var ice: BrittleIce = _coats.get(key)
	if ice == null:
		return false
	_coats.erase(key)
	_forget_old_guards()
	_guards[key] = Engine.get_physics_frames() + ceili(GUARD * Engine.physics_ticks_per_second)
	var hit: HitInfo = HitInfo.new()
	hit.damage = minf(ice.stored * strength, ice.limit)
	hit.is_secondary = true
	hit.school = Schools.School.FROST
	hit.source = &"brittle"
	var dealt: float = hit.damage
	var place: Vector3
	var size: float
	# The limit counts what the enemy really loses, so a state that makes it
	# take more is taken out again.
	if key < 0:
		if not is_instance_valid(ice.boss) or not ice.boss.is_alive():
			return false
		place = ice.boss.global_position
		size = ice.boss.body_scale
		ice.boss.status.ice_pace = 1.0
		hit.damage /= ice.boss.status.get_damage_scale()
		ice.boss.take_hit(hit, Vector3.ZERO)
	else:
		var index: int = _sim.agents.find(key)
		if index == -1:
			return false
		place = _sim.agents.positions[index]
		size = _sim.enemy_types[_sim.agents.type_ids[index]].body_scale
		_status.refresh_slow(index)
		hit.damage /= _status.get_damage_scale(index)
		_sim.damage_agent(index, hit, Vector3.ZERO)
	IceShatter.break_ice(_sim, place, size, clampf(dealt / maxf(ice.limit, 1.0), 0.0, 1.0))
	_status.shatter(place)
	if ice.on_break.is_valid():
		ice.on_break.call(place, dealt)
	return true


func step(delta: float, preserves: bool) -> void:
	var due: Array[int] = []
	for key: int in _coats:
		var ice: BrittleIce = _coats[key]
		ice.age += delta
		ice.time_left -= delta
		if ice.time_left <= 0.0:
			due.append(key)
		elif key > 0:
			_show_on_swarm(key, ice)
		elif not is_instance_valid(ice.boss) or not ice.boss.is_alive():
			due.append(key)
	for key in due:
		shatter(key, 1.0)
	_show_on_bosses(preserves)


func _add(key: int, seconds: float, limit: float) -> BrittleIce:
	if not can_cover(key):
		return null
	var ice: BrittleIce = BrittleIce.new()
	ice.time_left = seconds
	ice.share = STORED_SHARE
	ice.limit = limit
	_coats[key] = ice
	return ice


func _get_look(ice: BrittleIce) -> int:
	return clampi(ceili(ice.age * _LOOK_RISE * 15.0), 1, 15) << IceRules.LOOK_SHIFT | ceili(ice.get_fill() * 7.0) << IceRules.CRACK_SHIFT


func _show_on_swarm(serial: int, ice: BrittleIce) -> void:
	var index: int = _sim.agents.find(serial)
	if index != -1:
		_sim.agents.frosts[index] = minf(ice.age * _LOOK_RISE, 1.0)
		_sim.agents.ice_looks[index] = _get_look(ice)


func _show_on_bosses(preserves: bool) -> void:
	for enemy in Hits.get_big_enemies(_sim):
		var ice: BrittleIce = find(-enemy.get_instance_id())
		var look: int = 0
		enemy.status.ice_pace = 1.0
		enemy.status.is_preserved = preserves and ice != null
		if ice != null:
			enemy.status.ice_pace = ice.pace
			look = _get_look(ice)
		elif enemy.status.has(Status.Kind.CHILLED):
			look = 5 << IceRules.LOOK_SHIFT
		enemy.show_ice(look)


func _forget_old_guards() -> void:
	if _guards.size() < 80:
		return
	for key: int in _guards.keys():
		if int(_guards[key]) < Engine.get_physics_frames():
			_guards.erase(key)
