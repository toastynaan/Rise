class_name BreakerRule
extends TraitRule
## Breaker, the Icebreaker's Core. Running into a Frozen enemy strikes it,
## once for each freeze. A normal one below half health shatters. Made by
## FrostRules.
##
## With the "scattered" trait (Synergy) a broken enemy throws the states of
## other schools that it carried onto the three nearest enemies. At full
## speed (see Downhill) Breaker kills at any health.

## An enemy was broken, at this place.
signal broke(place: Vector3)

const DAMAGE: float = 22.0
const _REACH: float = 1.25
const _RUN_SPEED: float = 2.5
const _KILL_BELOW: float = 0.5
const _BETTER_DAMAGE: float = 44.0
const _BETTER_KILL_BELOW: float = 0.75
const _FORCE: float = 9.0
const _THROWN_TO: int = 3
const _BETTER_THROWN_TO: int = 6
const _THROW_REACH: float = 7.0
const _MAX_STRIKES_PER_TICK: int = 14

## Set by Downhill while the player runs at full speed.
var is_at_full_speed: bool = false

## Serials struck in the freeze they are still in.
var _struck: Dictionary = {}
## Enemies that caught a thrown state, and its bits. They do not throw it on.
var _caught: Dictionary = {}


func _step(_delta: float) -> void:
	if Engine.get_physics_frames() % 6 == 0:
		_forget_thawed()
	if player.get_horizontal_speed() >= _RUN_SPEED:
		strike_near(player.global_position, _REACH)


## Strikes every Frozen enemy in reach that was not struck in this freeze.
## Enemies whose serial is in `spared` are left alone.
func strike_near(place: Vector3, reach: float, spared: Dictionary = {}) -> void:
	var ice: IceRules = horde.status.ice
	if ice.count_frozen() == 0:
		return
	var left: int = _MAX_STRIKES_PER_TICK
	for index in ice.find_frozen_near(place, reach):
		if left <= 0:
			return
		var serial: int = horde.agents.serials[index]
		if _struck.has(serial) or spared.has(serial) or horde.agents.healths[index] <= 0.0:
			continue
		_struck[serial] = true
		left -= 1
		_strike(index)


func _strike(index: int) -> void:
	var agents: HordeAgents = horde.agents
	var place: Vector3 = agents.positions[index]
	var hit: HitInfo = player.offense.make_hit(HitInfo.Kind.BLUNT, grade(DAMAGE, _BETTER_DAMAGE), _FORCE, Schools.School.FROST)
	hit.source = &"breaker"
	var way: Vector3 = place - player.global_position
	way.y = 0.0
	way = (way.normalized() + player.velocity.normalized()).normalized()
	var states: Array[Array] = _read_states(index)
	hit.execute_below = 1.0 if is_at_full_speed or agents.healths[index] < agents.max_healths[index] * grade(_KILL_BELOW, _BETTER_KILL_BELOW) else 0.0
	horde.damage_agent(index, hit, way)
	FrostFx.chips(self, place + Vector3.UP)
	if agents.healths[index] > 0.0:
		return
	if player.traits.has(&"scattered"):
		_scatter(place, index, states)
	GameEvents.camera_shake_requested.emit(0.06)
	broke.emit(place)


## The states of other schools on an enemy: [kind, seconds, power].
func _read_states(index: int) -> Array[Array]:
	var states: Array[Array] = []
	var agents: HordeAgents = horde.agents
	var kept: int = _caught.get(agents.serials[index], 0)
	for kind in Status.COUNT:
		var slot: int = index * Status.COUNT + kind
		if Status.is_frost(kind) or not horde.status.has(index, kind) or kept & (1 << kind):
			continue
		states.append([kind, maxf(agents.status_times[slot], 1.0), agents.status_powers[slot]])
	return states


func _scatter(place: Vector3, broken: int, states: Array[Array]) -> void:
	if states.is_empty():
		return
	var near: Array[int] = []
	var positions: PackedVector3Array = horde.agents.positions
	for index in horde.query_circle(place, _THROW_REACH):
		if index != broken and horde.agents.healths[index] > 0.0:
			near.append(index)
	near.sort_custom(func(a: int, b: int) -> bool:
		return positions[a].distance_squared_to(place) < positions[b].distance_squared_to(place))
	for index in near.slice(0, int(PlayerPassives.UPGRADES.grade(player.traits, &"scattered", _THROWN_TO, _BETTER_THROWN_TO))):
		var serial: int = horde.agents.serials[index]
		for state in states:
			var kind: int = state[0]
			if not horde.status.has(index, kind):
				_caught[serial] = int(_caught.get(serial, 0)) | 1 << kind
			horde.status.apply(index, kind, state[1], state[2])
		IceShatter.throw(self, place + Vector3.UP, 1, (positions[index] - place) * 1.6 + Vector3.UP * 3.0, 0.1)
		FrostFx.chips(self, positions[index] + Vector3.UP)


func _forget_thawed() -> void:
	for serial: int in _struck.keys():
		var index: int = horde.agents.find(serial)
		if index == -1 or not horde.status.ice.is_frozen(index):
			_struck.erase(serial)
	for serial: int in _caught.keys():
		var index: int = horde.agents.find(serial)
		if index == -1 or horde.agents.status_flags[index] & int(_caught[serial]) == 0:
			_caught.erase(serial)
