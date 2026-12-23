class_name LostEnemies
extends RefCounted
## Enemies that cannot find the player for a moment. They wander about and do
## not strike. Owned by HordeSim (`horde.lost`).
##
##   horde.lost.lose(index, 2.5)    true if it has lost the player now
##   horde.lost.is_lost(index)
##   horde.lost.count()
##
## The limits live here, so nobody can get around them:
##   MOST enemies are lost at once.
##   One that has found the player again keeps them in sight for GUARD
##   seconds.
## Bosses are never lost. HordeSteering moves the lost ones.

const MOST: int = 40
const GUARD: float = 3.0
## What walking speed is multiplied by.
const PACE: float = 0.55
const _MOST_SECONDS: float = 3.0
## How fast they turn, in radians a second.
const _SWAY: float = 2.4

var _sim: HordeSim
var _count: int = 0
## False while nobody is lost or guarded, so that an idle tick is free.
var _is_busy: bool = false


func _init(sim: HordeSim) -> void:
	_sim = sim


func count() -> int:
	return _count


func is_lost(index: int) -> bool:
	return _sim.agents.lost_times[index] > 0.0


func lose(index: int, seconds: float) -> bool:
	var agents: HordeAgents = _sim.agents
	if agents.lost_times[index] != 0.0:
		return agents.lost_times[index] > 0.0
	if _count >= MOST or agents.healths[index] <= 0.0:
		return false
	agents.lost_times[index] = minf(seconds, _MOST_SECONDS)
	agents.wander_yaws[index] = agents.yaws[index] + randf_range(-2.2, 2.2)
	_count += 1
	_is_busy = true
	return true


func step(delta: float) -> void:
	if not _is_busy:
		return
	var agents: HordeAgents = _sim.agents
	var times: PackedFloat32Array = agents.lost_times
	_count = 0
	_is_busy = false
	for i in agents.count:
		if times[i] == 0.0:
			continue
		_is_busy = true
		if times[i] < 0.0:
			times[i] = minf(times[i] + delta, 0.0)
			continue
		times[i] -= delta
		if times[i] <= 0.0:
			times[i] = -GUARD
			continue
		_count += 1
		# Each one sways on its own beat.
		agents.wander_yaws[i] += sin(times[i] * 3.0 + agents.serials[i]) * _SWAY * delta
