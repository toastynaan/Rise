class_name GraveShards
extends Node3D
## Fifty Graves, the Mythic step of Soul Shards. Shards hang around the
## player. Each waits until an enemy in reach fades, then flies out and
## executes it. A tough one it bites. Five grow back each second. One batch.

const _SOURCE: StringName = &"soul_shards"
const _REACH: float = 15.0
const _PER_SECOND: float = 5.0
const _SPEED: float = 30.0
const _PER_TICK: int = 3
const _ROWS: int = 5
const _TIME: float = 2.0


class Flight:
	var foe: Foe
	var place: Vector3
	var before: Vector3
	var age: float = 0.0


var player: PlayerController
var most: int = 50

var _waiting: float = 0.0
var _flying: Array[Flight] = []
var _claimed: Dictionary = {}
var _batch: MultiMesh
var _turn: float = 0.0


func get_waiting() -> int:
	return int(_waiting)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_waiting = most * 0.5
	_batch = PooledBatch.add_to(self, SoulLook.shard(), SoulLook.wisp_material(), 80, false)


func _physics_process(delta: float) -> void:
	_waiting = minf(_waiting + _PER_SECOND * delta, most)
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or horde.status == null:
		return
	_send_out(horde)
	for n in range(_flying.size() - 1, -1, -1):
		var flight: Flight = _flying[n]
		flight.age += delta
		flight.before = flight.place
		if not flight.foe.is_alive() or flight.age > _TIME:
			_land(n)
			continue
		var goal: Vector3 = flight.foe.get_position() + Vector3.UP
		flight.place = flight.place.move_toward(goal, _SPEED * delta)
		if flight.place.distance_to(goal) < 0.4:
			horde.status.marks.execute_foe(flight.foe, _SOURCE, RiftSpots.flat(goal - player.global_position).normalized(), 5.0)
			_land(n)


func _land(n: int) -> void:
	_claimed.erase(_flying[n].foe.get_key())
	_flying.remove_at(n)


func _send_out(horde: HordeSim) -> void:
	var marks: MarkRules = horde.status.marks
	var sent: int = 0
	for index in marks.fading:
		if _waiting < 1.0 or sent >= _PER_TICK:
			return
		if index >= horde.agents.count or not marks.is_fading(index) or _claimed.has(horde.agents.serials[index]):
			continue
		if RiftSpots.flat_distance(horde.agents.positions[index], player.global_position) > _REACH:
			continue
		if horde.is_agent_heavy(index) and not marks.can_bite(index):
			continue
		_send(Foe.from_swarm(horde, index))
		sent += 1


func _send(foe: Foe) -> void:
	var flight: Flight = Flight.new()
	flight.foe = foe
	flight.place = _get_seat(int(_waiting) - 1).origin
	flight.before = flight.place
	_waiting -= 1.0
	_claimed[foe.get_key()] = true
	_flying.append(flight)


## They hang in rings, points outward, low enough to leave the view free.
func _get_seat(n: int) -> Transform3D:
	var row: int = n % _ROWS
	var angle: float = _turn * (1.0 if row % 2 == 0 else -1.0) + TAU * (n / _ROWS) / 10.0 + row * 0.4
	var way: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
	var place: Vector3 = player.get_global_transform_interpolated().origin + way * (1.5 + row * 0.28) + Vector3.UP * (0.35 + row * 0.2 + 0.05 * sin(_turn * 6.0 + n))
	return SoulLook.aim(place, way + Vector3.UP * 0.5, Vector3.ONE * 0.75)


func _process(delta: float) -> void:
	_turn += delta * 0.7
	var shown: int = 0
	for n in int(_waiting):
		_show(shown, _get_seat(n), 0.75)
		shown += 1
	var fraction: float = Engine.get_physics_interpolation_fraction()
	for flight in _flying:
		if shown < 80:
			_show(shown, SoulLook.aim(flight.before.lerp(flight.place, fraction), flight.place - flight.before, Vector3(1.0, 1.0, 1.9)), 1.0)
			shown += 1
	_batch.visible_instance_count = shown


func _show(slot: int, at: Transform3D, strength: float) -> void:
	_batch.set_instance_transform(slot, at)
	_batch.set_instance_color(slot, SoulLook.TINT)
	_batch.set_instance_custom_data(slot, Color(fmod(slot * 0.37, 1.0), strength, 0.0, 0.0))
