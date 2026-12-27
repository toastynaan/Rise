class_name GateBreach
extends Node
## Nobody can hide from the swarm. When the player stands in a place that is
## shut on all sides, the gate that shuts it gives way. If no gate is shut,
## the path map may be wrong, so the ground around the player is read again.
##
## Made by WorldMap.

## Seconds the player has to be shut in first.
const _PATIENCE: float = 2.0
## How far away the gate may be.
const _REACH: float = 24.0

var _shut_in: float = 0.0


func _physics_process(delta: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.is_player_shut_in():
		_shut_in = 0.0
		return
	_shut_in += delta
	if _shut_in < _PATIENCE:
		return
	_shut_in = 0.0
	var gate: WorldGate = _find_shut_gate()
	if gate != null:
		gate.open()
		return
	var around: Vector3 = Vector3(_REACH, 2.0, _REACH)
	horde.nav.queue_resample(AABB(PlayerController.find(self).global_position - around, around * 2.0))


func _find_shut_gate() -> WorldGate:
	var player: PlayerController = PlayerController.find(self)
	var nearest: WorldGate = null
	var best: float = _REACH
	for gate in (get_parent() as WorldMap).gates:
		var gap: float = gate.global_position.distance_to(player.global_position)
		if not gate.is_open and gap < best:
			best = gap
			nearest = gate
	return nearest
