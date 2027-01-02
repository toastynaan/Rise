class_name Electrocution
extends RefCounted
## What a current does to the one it runs through: they stand still and jerk, and
## they burn for a while longer. Nobody is pushed.
##
## Owned by ShockRules (`horde.status.shock.currents`). Any hit with a `stun_time`
## starts it. How long it burns and how hard are the hit's own `status_time` and
## `status_power` (damage a second).
##
##   Normal enemy   stands still for the whole stun and does no harm
##   Heavy enemy    the same, for half as long
##   Boss           walks at a third of its speed instead
##
## A steady current is milder (Lightning Aura, a hit with `slow`): they only walk
## slower, and their body is lit as long as it runs. Heavy enemies and bosses lose half
## as much speed.

const _BEAT: float = 0.25
const _HEAVY_SHARE: float = 0.5
const _BOSS_PACE: float = 0.33
## Seconds after a stun in which the same enemy cannot be stunned again.
const _GUARD: float = 0.25
const _HEAVY_GUARD: float = 1.5
const _MOST_SLOW: float = 0.8
## How bright a body is lit, as a share of a hit flash, and how much that breathes.
const _LIT: float = 0.4
const _BREATH: float = 0.1


class Current:
	var foe: Foe
	var stun_left: float = 0.0
	var slow_left: float = 0.0
	## The share of its speed that it loses.
	var slow: float = 0.0
	var burn_left: float = 0.0
	## Damage a second.
	var power: float = 0.0
	var source: StringName
	var wait: float = 0.0


var _sim: HordeSim
var _shock: ShockRules
## By the key of the enemy.
var _all: Dictionary = {}
var _look: ElectrocutionLook


func _init(sim: HordeSim, shock: ShockRules) -> void:
	_sim = sim
	_shock = shock


func is_stunned(key: int) -> bool:
	return _all.has(key) and (_all[key] as Current).stun_left > 0.0


func is_slowed(key: int) -> bool:
	return _all.has(key) and (_all[key] as Current).slow_left > 0.0


## What a steady current leaves of its speed. 1 is all of it.
func get_pace(key: int) -> float:
	return 1.0 - (_all[key] as Current).slow if _all.has(key) else 1.0


## Called as a hit with `slow` lands.
func slow(foe: Foe, hit: HitInfo) -> void:
	var current: Current = _get_current(foe)
	var index: int = foe.get_index()
	var share: float = hit.slow * (_HEAVY_SHARE if index == -1 or _sim.is_agent_heavy(index) else 1.0)
	current.slow = clampf(maxf(current.slow, share), 0.0, _MOST_SLOW)
	current.slow_left = maxf(current.slow_left, hit.status_time)
	_set_pace(current)


## Called as a hit with a `stun_time` lands.
func take(foe: Foe, hit: HitInfo) -> void:
	var current: Current = _get_current(foe)
	current.burn_left = maxf(current.burn_left, hit.status_time)
	current.power = maxf(current.power, hit.status_power)
	current.source = hit.source
	_stun(current, hit.stun_time)
	if _look == null:
		_look = ElectrocutionLook.new()
		Level.of(_sim).add_child(_look)
	_look.show_on(foe, hit.stun_time)


func step() -> void:
	var delta: float = 1.0 / Engine.physics_ticks_per_second
	for key: int in _all.keys():
		var current: Current = _all[key]
		if not current.foe.is_alive():
			_all.erase(key)
			continue
		if current.stun_left > 0.0:
			current.stun_left -= delta
			if current.stun_left <= 0.0:
				_let_go(current)
		if current.slow_left > 0.0:
			current.slow_left -= delta
			if current.slow_left <= 0.0:
				current.slow = 0.0
				_set_pace(current)
			else:
				_light(current)
		current.burn_left -= delta
		current.wait -= delta
		if current.wait <= 0.0:
			current.wait += _BEAT
			_burn(current)
		if current.burn_left <= 0.0 and current.stun_left <= 0.0 and current.slow_left <= 0.0:
			_all.erase(key)


func _get_current(foe: Foe) -> Current:
	var current: Current = _all.get(foe.get_key())
	if current == null:
		current = Current.new()
		current.foe = foe
		current.wait = _BEAT
		_all[foe.get_key()] = current
	return current


func _set_pace(current: Current) -> void:
	var index: int = current.foe.get_index()
	if index != -1:
		_sim.status.refresh_slow(index)
		return
	var pace: float = _BOSS_PACE if current.stun_left > 0.0 else 1.0
	current.foe.get_boss().status.shock_pace = minf(pace, 1.0 - current.slow)


## The edges of its body shine as long as the current runs.
func _light(current: Current) -> void:
	var index: int = current.foe.get_index()
	if index == -1:
		return
	var agents: HordeAgents = _sim.agents
	var breath: float = sin(Engine.get_physics_frames() * 0.21 + agents.serials[index] * 1.7) * _BREATH
	agents.flash_times[index] = maxf(agents.flash_times[index], MannequinSpec.FLASH_TIME * (_LIT + breath))
	agents.flash_schools[index] = Schools.School.LIGHTNING + 1


func _stun(current: Current, seconds: float) -> void:
	var index: int = current.foe.get_index()
	if index == -1:
		current.stun_left = maxf(current.stun_left, seconds)
		_set_pace(current)
		return
	var guard: float = _GUARD
	if _sim.is_agent_heavy(index):
		seconds *= _HEAVY_SHARE
		guard = _HEAVY_GUARD
	if not _sim.bodies.hold(index, seconds, guard):
		return
	current.stun_left = seconds
	var ticks: int = ceili(seconds * Engine.physics_ticks_per_second)
	_shock.let_through(index, ticks)
	_shock.jolt(index, ticks)


func _let_go(current: Current) -> void:
	if current.foe.get_boss() != null:
		_set_pace(current)
	CharredBodies.of(_sim).smoke(current.foe.get_position() + Vector3.UP * 0.9, current.foe.get_body_scale())


func _burn(current: Current) -> void:
	if current.power <= 0.0:
		return
	var hit: HitInfo = HitInfo.new()
	hit.damage = current.power * _BEAT
	hit.keeps_whole = true
	hit.school = Schools.School.LIGHTNING
	hit.is_secondary = true
	hit.source = current.source
	current.foe.strike(hit, Vector3.ZERO)
