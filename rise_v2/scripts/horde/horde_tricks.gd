class_name HordeTricks
extends RefCounted
## What some types of the swarm do besides walking and striking. Owned by
## HordeSim (`horde.tricks`). Which type does what is in its EnemyType.
##
## This script runs the clock of every trick, and does the two that move the
## enemy itself:
##   LUNGE  stops, crouches, and leaps in a line. Step aside.
##   BLINK  vanishes and stands beside the player, then needs a moment.
## The ones that throw, shoot or call are in HordeShots.
##
## Each enemy is in one Step. `agents.trick_waits` counts down to the next.

enum Step { READY, WINDUP, ACT }

## A lunge: how much faster, for how long, and what follows.
const _LUNGE_PACE: float = 2.7
const _LUNGE_TIME: float = 0.36
const _LUNGE_NEAREST: float = 2.2
## Where a blink ends, in meters from the player.
const _BLINK_TO: float = 3.4
const _BLINK_NEAREST: float = 5.0
const _BLINK_REST: float = 0.45

var shots: HordeShots

var _sim: HordeSim
## The trick of each type, by type id, so that the loop looks nothing up.
var _kinds: PackedInt32Array = PackedInt32Array()
var _has_any: bool = false


func _init(sim: HordeSim) -> void:
	_sim = sim
	shots = HordeShots.new(sim)
	for type in sim.enemy_types:
		_kinds.append(type.trick)


## Before the swarm walks.
func step(player: Vector3, delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	shots.step(delta)
	for i in agents.count:
		var kind: int = _kinds[agents.type_ids[i]]
		if kind != EnemyType.Trick.NONE:
			_step_one(i, kind, player, delta)


func _step_one(i: int, kind: int, player: Vector3, delta: float) -> void:
	var agents: HordeAgents = _sim.agents
	if agents.body_flags[i] & HordeBodies.Flag.HELPLESS or agents.slows[i] <= 0.0 or agents.lost_times[i] > 0.0:
		_rest(i)
		return
	agents.trick_waits[i] -= delta
	var type: EnemyType = _sim.enemy_types[agents.type_ids[i]]
	var gap: float = RiftSpots.flat_distance(agents.positions[i], player)
	match agents.trick_steps[i]:
		Step.READY:
			_wait_for_it(i, kind, type, gap, player)
		Step.WINDUP:
			agents.casts[i] = 0.5 * clampf(1.0 - agents.trick_waits[i] / type.trick_windup, 0.05, 1.0)
			if agents.trick_waits[i] <= 0.0:
				_act(i, kind, type, player)
		Step.ACT:
			agents.casts[i] = minf(agents.casts[i] + delta * 1.8, 0.98)
			if agents.trick_waits[i] <= 0.0:
				_rest(i)


func _wait_for_it(i: int, kind: int, type: EnemyType, gap: float, player: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	var is_near: bool = gap <= type.trick_range and absf(agents.positions[i].y - player.y) < 6.0
	var stands_off: bool = kind >= EnemyType.Trick.LOB
	if stands_off and is_near:
		agents.paces[i] = 0.0
	elif stands_off:
		agents.paces[i] = 1.0
	if not is_near or agents.trick_waits[i] > 0.0:
		return
	if kind == EnemyType.Trick.LUNGE and gap < _LUNGE_NEAREST or kind == EnemyType.Trick.BLINK and gap < _BLINK_NEAREST:
		return
	if stands_off and not shots.may_start(kind):
		return
	agents.trick_steps[i] = Step.WINDUP
	agents.trick_waits[i] = type.trick_windup
	agents.paces[i] = 0.0
	if stands_off:
		shots.prepare(i, kind, type, player)


func _act(i: int, kind: int, type: EnemyType, player: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	agents.trick_steps[i] = Step.ACT
	agents.casts[i] = 0.52
	match kind:
		EnemyType.Trick.LUNGE:
			var way: Vector3 = (player - agents.positions[i]).slide(Vector3.UP).normalized()
			agents.flow_x[i] = way.x
			agents.flow_z[i] = way.z
			agents.locks[i] = 1
			agents.paces[i] = _LUNGE_PACE
			agents.trick_waits[i] = _LUNGE_TIME
		EnemyType.Trick.BLINK:
			_blink(i, type, player)
			agents.trick_waits[i] = _BLINK_REST
		_:
			shots.fire(i, kind, type, player)
			agents.trick_waits[i] = 0.3


func _blink(i: int, type: EnemyType, player: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	var from: Vector3 = agents.positions[i]
	var away: Vector3 = (from - player).slide(Vector3.UP).normalized()
	var place: Vector3 = player + away.rotated(Vector3.UP, randf_range(-1.9, 1.9)) * _BLINK_TO
	if not _sim.is_reachable(place):
		return
	place.y = _sim.nav.height_at(place)
	_puff(from, type)
	agents.positions[i] = place
	# Or it would be drawn flying across.
	agents.previous_positions[i] = place
	_puff(place, type)


func _puff(place: Vector3, type: EnemyType) -> void:
	var gore: DeathDirector = DeathDirector.find(_sim)
	if gore != null:
		gore.bursts.fire(place + Vector3.UP * type.body_scale, Vector3.UP, type.body_scale * 0.9, BodyKind.of(type).blood)


## Back to walking. The next trick comes after the type's gap.
func _rest(i: int) -> void:
	var agents: HordeAgents = _sim.agents
	if agents.trick_steps[i] == Step.READY:
		return
	agents.trick_steps[i] = Step.READY
	agents.trick_waits[i] = _sim.enemy_types[agents.type_ids[i]].trick_gap * randf_range(0.8, 1.3)
	agents.casts[i] = 0.0
	agents.locks[i] = 0
	agents.paces[i] = 1.0
