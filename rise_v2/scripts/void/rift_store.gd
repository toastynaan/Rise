class_name RiftStore
extends RefCounted
## Swarm enemies that are out of the world for a while: inside a Black Moon,
## a Pocket Dimension, an Eclipse.
##
##   store.take(index)          it is gone from the swarm, alive
##   store.spill(place, 20)     up to 20 stand on one heap around the place
##
## They come back with the health, the wounds, the missing limbs and the
## states they had. They count as relocated when they do. Call spill() until
## get_count() is 0, or let_out() when the thing that holds them ends.

class Held:
	var type_id: int
	var health: float
	var max_health: float
	var missing: int
	var flags: int
	var wounds: int
	var status_flags: int
	var times: PackedFloat32Array
	var powers: PackedFloat32Array
	var from: Vector3

const _KEPT_FLAGS: int = HordeBodies.Flag.MAIMED | HordeBodies.Flag.FELLED
## States that need a school's own rules to begin. They end inside.
const _DROPPED: int = 1 << Status.Kind.FROZEN | 1 << Status.Kind.BLEEDING
const _FELLED_TIME: float = 10.0

var _horde: HordeSim
var _held: Array[Held] = []


func _init(horde: HordeSim) -> void:
	_horde = horde


func get_count() -> int:
	return _held.size()


## Returns false for one that cannot be moved. A heavy enemy goes only with
## `takes_heavy`.
func take(index: int, takes_heavy: bool = false) -> bool:
	var may_go: bool = _horde.status.rift.can_fold(index)
	if takes_heavy and _horde.is_agent_heavy(index):
		may_go = _horde.agents.healths[index] > 0.0
	if not may_go:
		return false
	var agents: HordeAgents = _horde.agents
	var held: Held = Held.new()
	held.type_id = agents.type_ids[index]
	held.health = agents.healths[index]
	held.max_health = agents.max_healths[index]
	held.missing = agents.missing[index]
	held.flags = agents.body_flags[index] & _KEPT_FLAGS
	held.wounds = agents.wounds[index]
	held.status_flags = agents.status_flags[index] & ~_DROPPED
	var base: int = index * Status.COUNT
	held.times = agents.status_times.slice(base, base + Status.COUNT)
	held.powers = agents.status_powers.slice(base, base + Status.COUNT)
	held.from = agents.positions[index]
	_held.append(held)
	_horde.status.rift.held_count += 1
	_horde.take_out(index)
	return true


## Puts up to `most` back, packed around `center`. Returns their serials.
## Fewer come back while the swarm is full.
func spill(center: Vector3, most: int = 1000, spacing: float = RiftRules.PILE_SPACING) -> Array[int]:
	var serials: Array[int] = []
	var middle: Vector3 = RiftSpots.find_open(_horde, center)
	if not middle.is_finite():
		middle = _find_any_floor()
	if not middle.is_finite():
		return serials
	while not _held.is_empty() and serials.size() < most:
		var spot: Vector3 = RiftSpots.find_open(_horde, middle + RiftSpots.slot(serials.size(), spacing), 2.0)
		if not spot.is_finite():
			spot = middle
		var held: Held = _held.back()
		if not _horde.spawn(held.type_id, spot):
			break
		_held.pop_back()
		serials.append(_give_back(held))
	return serials


## Puts everybody back at once.
func let_out(center: Vector3) -> void:
	if is_instance_valid(_horde) and _horde.is_inside_tree() and not _horde.is_queued_for_deletion():
		spill(center)
		_horde.status.rift.held_count -= _held.size()
	_held.clear()


func _give_back(held: Held) -> int:
	var agents: HordeAgents = _horde.agents
	var index: int = agents.count - 1
	_horde.status.rift.held_count -= 1
	agents.healths[index] = held.health
	agents.max_healths[index] = held.max_health
	agents.missing[index] = held.missing
	agents.body_flags[index] = held.flags
	if held.flags & HordeBodies.Flag.FELLED:
		agents.felled_times[index] = _FELLED_TIME
	agents.wounds[index] = held.wounds
	for kind in Status.COUNT:
		if held.status_flags & (1 << kind):
			_horde.status.put(index, kind, held.times[kind], held.powers[kind])
	agents.cells[index] = maxi(_horde.nav.cell_at(agents.positions[index]), 0)
	_horde.status.rift.note_move(index, held.from)
	return agents.serials[index]


## Beside the player, where there is always floor.
func _find_any_floor() -> Vector3:
	var player: PlayerController = PlayerController.find(_horde)
	return RiftSpots.find_open(_horde, player.global_position, 8.0) if player != null else Vector3.INF
