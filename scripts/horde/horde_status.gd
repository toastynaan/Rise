class_name HordeStatus
extends RefCounted
## Status effects on swarm enemies: what a status does each tick, how it
## changes a hit, and the reactions between statuses. The rules are listed
## in Status.
##
## Owned by HordeSim. HordeDamage asks react() about every hit. HordeSim
## calls step() once per tick.
##
## What a reaction does (fire jumping from a dead body) is in
## StatusReactions. Ruptured bodies are in RuptureRules. This script only books them. Shock arcs
## are in ShockRules. What fire and ice do to each other is in
## ThermalShockRule.

const FROZEN_DAMAGE_SCALE: float = 1.5
const _MAX_SLOW: float = 0.8
const _BURN_TICK: float = 0.5
const _SPREAD_MIN_POWER: float = 0.5

const _BURNING: int = 1 << Status.Kind.BURNING
const _CHILLED: int = 1 << Status.Kind.CHILLED
const _FROZEN: int = 1 << Status.Kind.FROZEN
const _SHOCKED: int = 1 << Status.Kind.SHOCKED
const _CORRUPTED: int = 1 << Status.Kind.CORRUPTED
const _RUPTURED: int = 1 << Status.Kind.RUPTURED

## The numbers passives can change.
var rules: StatusRules = StatusRules.new()
## Everything about Burning beyond its damage. Ask it which enemies burn.
var burn: BurnRules
## Who is Chilled, Frozen and Brittle, and the rules of all three.
var ice: IceRules
## Who is Shocked and who is numb, and the arcs.
var shock: ShockRules
## Makes fire and ice end each other. Null without the Thermal Shock Fusion.
var thermal: ThermalShockRule
## How Void moves enemies, and what Corrupted is worth.
var rift: RiftRules
## Who is Marked and Fading, and what taking a soul means.
var marks: MarkRules
## Who is Ruptured, and how such a body bursts.
var ruptures: RuptureRules

var _sim: HordeSim
var _burn_wait: float = _BURN_TICK
var _reactions: StatusReactions


func _init(sim: HordeSim) -> void:
	_sim = sim
	_reactions = StatusReactions.new(sim, rules)
	burn = BurnRules.new(sim, self)
	ice = IceRules.new(sim, self)
	shock = ShockRules.new(sim, self)
	rift = RiftRules.new(sim, self)
	marks = MarkRules.new(sim, self)
	ruptures = RuptureRules.new(sim, self)


## Puts a status on one enemy, or renews it. `power` means what the
## status needs: damage per second for Burning, the share of speed lost
## for Chilled, arc damage for Shocked, the share of extra damage for
## Corrupted, health given for Marked, burst damage for Ruptured.
func apply(index: int, kind: int, time: float, power: float) -> void:
	if kind == Status.Kind.NONE or time <= 0.0:
		return
	var agents: HordeAgents = _sim.agents
	if kind == Status.Kind.FROZEN:
		ice.freeze(index, time)
		return
	if kind == Status.Kind.RUPTURED:
		ruptures.rupture(index, time, power)
		return
	if kind == Status.Kind.BURNING and agents.status_flags[index] & _BURNING == 0:
		agents.burn_ages[index] = 0.0
	if kind == Status.Kind.BLEEDING:
		_sim.wounds.open(index, 1, power)
		return
	put(index, kind, time, power)


## Writes a status down as it is, past the rules of its school. Everything
## but BurnRules, IceRules and Wounds calls apply().
func put(index: int, kind: int, time: float, power: float) -> void:
	var agents: HordeAgents = _sim.agents
	var slot: int = index * Status.COUNT + kind
	agents.status_times[slot] = maxf(agents.status_times[slot], time)
	agents.status_powers[slot] = maxf(agents.status_powers[slot], power)
	agents.status_flags[index] |= 1 << kind
	_refresh_slow(agents, index)


## Ends a status before its time.
func remove(index: int, kind: int) -> void:
	_clear(_sim.agents, index, kind)


## Call after something other than a status changed how fast it walks.
func refresh_slow(index: int) -> void:
	_refresh_slow(_sim.agents, index)


func has(index: int, kind: int) -> bool:
	return _sim.agents.status_flags[index] & (1 << kind) != 0


## Called for every hit before its damage is taken. Returns what the
## damage is multiplied by, books any reaction, and applies the hit's own
## status.
func react(index: int, hit: HitInfo) -> float:
	var agents: HordeAgents = _sim.agents
	var flags: int = agents.status_flags[index]
	var scale: float = burn.get_damage_scale(index)
	if not hit.is_secondary and not rift.hit_listeners.is_empty():
		rift.report_hit(index, hit)
	if hit.school == Schools.School.LIGHTNING and not hit.is_secondary:
		shock.struck.emit(agents.positions[index], hit)
	if flags == 0 and hit.status == Status.Kind.NONE:
		return scale
	var base: int = index * Status.COUNT
	if flags & _FROZEN:
		scale *= FROZEN_DAMAGE_SCALE
	if flags & _CORRUPTED:
		scale *= 1.0 + rift.get_share(index)
	if not hit.is_secondary:
		if flags & _SHOCKED and shock.arcs.is_open and hit.slow <= 0.0:
			shock.discharge(index, hit)
		if thermal != null and thermal.react(index, hit):
			return scale
	if hit.school == Schools.School.LIGHTNING:
		if hit.slow > 0.0:
			shock.currents.slow(Foe.from_swarm(_sim, index), hit)
		else:
			shock.jolt(index)
		if hit.stun_time > 0.0:
			shock.currents.take(Foe.from_swarm(_sim, index), hit)
		if shock.edge != null:
			shock.edge.note_lightning(agents.serials[index])
	if hit.school == Schools.School.FIRE:
		burn.on_fire_hit(index, hit, flags & _BURNING != 0)
	if hit.status == Status.Kind.FROZEN:
		ice.freeze(index, hit.status_time, hit.freezes_all)
	else:
		apply(index, hit.status, hit.status_time, hit.status_power)
	return scale


## What any hit on the enemy is multiplied by, without a reaction.
func get_damage_scale(index: int) -> float:
	var agents: HordeAgents = _sim.agents
	var scale: float = burn.get_damage_scale(index)
	if agents.status_flags[index] & _FROZEN:
		scale *= FROZEN_DAMAGE_SCALE
	if agents.status_flags[index] & _CORRUPTED:
		scale *= 1.0 + rift.get_share(index)
	return scale


## Bursts ice at `place`, if the player has Shatter.
func shatter(place: Vector3) -> void:
	if rules.shatter_damage > 0.0:
		_reactions.book_burst(StatusReactions.Burst.SHATTER, place, rules.shatter_damage)


## Called when an enemy dies. Notes its statuses on the death and books
## what its body does: fire jumps from a burning one, a Ruptured one
## bursts, and a Frozen one shatters if the player has that passive.
func on_death(index: int, death: DeathInfo) -> void:
	var agents: HordeAgents = _sim.agents
	var flags: int = agents.status_flags[index]
	ice.on_death(index, death)
	shock.on_death(index, death)
	if _sim.bodies.force.rally != null:
		_sim.bodies.force.rally.on_death(index, death)
	if flags == 0:
		return
	death.statuses = flags
	death.mark_power = agents.status_powers[index * Status.COUNT + Status.Kind.MARKED]
	var base: int = index * Status.COUNT
	var position: Vector3 = agents.positions[index]
	if flags & _BURNING:
		burn.on_death(position, death)
		var power: float = agents.status_powers[base + Status.Kind.BURNING] * rules.spread_keep
		if power >= _SPREAD_MIN_POWER:
			_reactions.book_spread(position, power)
	if flags & _RUPTURED:
		ruptures.on_death(index, death)
	if flags & _FROZEN:
		shatter(position)


## Runs the timers and the burn damage, then the booked reactions.
func step(delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	var flags: PackedInt32Array = agents.status_flags
	var times: PackedFloat32Array = agents.status_times
	_burn_wait -= delta
	var is_burn_tick: bool = _burn_wait <= 0.0
	if is_burn_tick:
		_burn_wait = _BURN_TICK
	burn.burning.clear()
	for i in agents.count:
		var held: int = flags[i]
		if held == 0 or agents.healths[i] <= 0.0:
			continue
		var base: int = i * Status.COUNT
		var is_kept: bool = ice.preserves and ice.is_iced(i)
		for kind in Status.COUNT:
			if held & (1 << kind) == 0 or (is_kept and not Status.is_frost(kind)):
				continue
			if kind == Status.Kind.BURNING and burn.is_undying:
				continue
			times[base + kind] -= delta
			if times[base + kind] <= 0.0:
				_clear(agents, i, kind)
		if flags[i] & _BURNING:
			burn.burning.append(i)
			if is_burn_tick:
				_burn(i, agents.status_powers[base + Status.Kind.BURNING] * _BURN_TICK * burn.get_burn_speed(flags[i]))
	burn.step(delta)
	ice.step(delta)
	_reactions.run()
	shock.step()
	rift.step()
	marks.step(delta)
	ruptures.step()


func _burn(index: int, damage: float) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.damage = damage
	hit.is_secondary = true
	hit.source = burn.get_credit(index)
	_sim.damage_agent(index, hit, Vector3.ZERO)


## Ends a status at once.
func clear(index: int, kind: int) -> void:
	_clear(_sim.agents, index, kind)


func _clear(agents: HordeAgents, index: int, kind: int) -> void:
	if kind == Status.Kind.BURNING:
		agents.burn_sources[index] = &""
	elif kind == Status.Kind.FROZEN and agents.status_flags[index] & _FROZEN:
		ice.on_thaw(index)
	var slot: int = index * Status.COUNT + kind
	agents.status_times[slot] = 0.0
	agents.status_powers[slot] = 0.0
	agents.status_flags[index] &= ~(1 << kind)
	_refresh_slow(agents, index)


## Works out how fast the enemy may walk: 1 is full speed, 0 is frozen.
func _refresh_slow(agents: HordeAgents, index: int) -> void:
	var flags: int = agents.status_flags[index]
	if flags & _FROZEN:
		agents.slows[index] = 0.0
	elif flags & _CHILLED:
		agents.slows[index] = 1.0 - minf(agents.status_powers[index * Status.COUNT + Status.Kind.CHILLED], _MAX_SLOW)
	else:
		agents.slows[index] = 1.0
	agents.slows[index] = minf(agents.slows[index], ice.get_pace(index))
	agents.slows[index] *= shock.currents.get_pace(agents.serials[index])
	if agents.wounds[index] >= _sim.wounds.rules.open_from:
		agents.slows[index] *= _sim.wounds.rules.open_pace
