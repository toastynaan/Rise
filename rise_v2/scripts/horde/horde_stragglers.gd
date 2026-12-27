class_name HordeStragglers
extends RefCounted
## Brings back enemies the player has left far behind, so that running
## across a large level never leaves the swarm behind for good.
##
## An enemy further away than HordeSim.straggler_range is put down again out
## of sight, on the side the player is heading for. It keeps its wounds and
## its states. Owned by HordeSim.

## Seconds between two looks.
const _INTERVAL: float = 0.5
## The most enemies moved in one look.
const _MOST: int = 16
## How wide around the player's heading they come back, in radians.
const _SPREAD: float = 1.4

var _sim: HordeSim
var _wait: float = _INTERVAL
var _last_player: Vector3 = Vector3.ZERO


func _init(sim: HordeSim) -> void:
	_sim = sim


func step(player: Vector3, delta: float) -> void:
	if _sim.straggler_range <= 0.0:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _INTERVAL
	var heading: Vector3 = (player - _last_player).slide(Vector3.UP)
	_last_player = player
	_bring_back(player, heading)


func _bring_back(player: Vector3, heading: Vector3) -> void:
	var agents: HordeAgents = _sim.agents
	var limit: float = _sim.straggler_range * _sim.straggler_range
	var moved: int = 0
	for i in agents.count:
		if moved >= _MOST:
			return
		if agents.positions[i].distance_squared_to(player) < limit or agents.body_flags[i] != 0 or agents.healths[i] <= 0.0:
			continue
		var spot: Vector3 = _sim.find_spot(heading, _SPREAD)
		if not spot.is_finite():
			return
		agents.positions[i] = spot
		agents.previous_positions[i] = spot
		moved += 1
