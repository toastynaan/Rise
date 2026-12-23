class_name StatusReactions
extends RefCounted
## What happens when statuses react: a Frozen body that shatters, or fire
## jumping from a burning body. Shock arcs are in ShockArcs. The bursts of
## Ruptured bodies are in RuptureRules.
##
## Owned by HordeStatus, which books a reaction while a hit lands. run()
## carries them out in the next tick, by position. That keeps one hit
## from starting another in the middle of a damage loop. A reaction's
## damage is secondary, so it never sets off another reaction or an arc. A
## body it kills can still burst or pass on its fire: that is what makes
## a chain, and each link is weaker than the last.

## The kinds of burst. The tables below are in this order.
enum Burst { SHATTER }

const _BURST_RADIUS: Array[float] = [2.2]
const _BURST_FORCE: Array[float] = [4.0]
const _BURST_SOURCES: Array[StringName] = [&"shatter"]
const _BURST_COLORS: Array[Color] = [Color("d8f4ff")]
## Two bursts of one kind this close together, as a share of the radius,
## count as one.
const _MERGE_SHARE: float = 0.75
const _SPREAD_RANGE: float = 2.4
const _SPREAD_TIME: float = 2.5

var _sim: HordeSim
var _rules: StatusRules
## Booked reactions. A burst is [kind, position, damage]. The others are
## [position, amount].
var _bursts: Array = []
var _spreads: Array = []


func _init(sim: HordeSim, rules: StatusRules) -> void:
	_sim = sim
	_rules = rules


## Fire of `power` damage a second jumping from a body at `position`.
func book_spread(position: Vector3, power: float) -> void:
	_spreads.append([position, power])


## A burst of `damage` at `position`. Bursts of one kind set off close
## together in one tick count as one, so a nova that freezes thirty
## burning enemies does not hit each of them thirty times.
func book_burst(kind: Burst, position: Vector3, damage: float) -> void:
	for burst: Array in _bursts:
		var booked: Vector3 = burst[1]
		if burst[0] == kind and booked.distance_to(position) < _BURST_RADIUS[kind] * _MERGE_SHARE:
			burst[2] = maxf(burst[2], damage)
			return
	_bursts.append([kind, position, damage])


func run() -> void:
	_run_bursts()
	_run_spreads()


func _run_bursts() -> void:
	# A burst can kill a body that books another burst. Those wait for
	# the next tick, so the list being walked never grows.
	var due: Array = _bursts
	_bursts = []
	for burst: Array in due:
		var kind: int = burst[0]
		var hit: HitInfo = HitInfo.new()
		hit.damage = burst[2]
		hit.force = _BURST_FORCE[kind]
		hit.lift = 0.5
		hit.is_secondary = true
		hit.source = _BURST_SOURCES[kind]
		_sim.damage_circle(burst[1], _BURST_RADIUS[kind], hit)
		BlastRing.spawn(Level.of(_sim), burst[1], _BURST_RADIUS[kind], _BURST_COLORS[kind])


func _run_spreads() -> void:
	for spread: Array in _spreads:
		for n in _rules.spread_count:
			var target: int = _find_other(spread[0], _SPREAD_RANGE, Status.flag(Status.Kind.BURNING))
			if target != -1:
				_sim.status.apply(target, Status.Kind.BURNING, _SPREAD_TIME, spread[1])
	_spreads.clear()


## The living enemy nearest to `position` that does not stand on it and has none of the flags in `without`. -1 if there is none
## in range.
func _find_other(position: Vector3, max_range: float, without: int) -> int:
	var agents: HordeAgents = _sim.agents
	var best: int = -1
	var best_distance: float = INF
	for index in _sim.query_circle(position, max_range):
		if agents.healths[index] <= 0.0 or agents.status_flags[index] & without != 0:
			continue
		var distance: float = position.distance_squared_to(agents.positions[index])
		if distance > 0.01 and distance < best_distance:
			best_distance = distance
			best = index
	return best
