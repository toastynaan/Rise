class_name AbyssSouls
extends Node3D
## Souls on their way into the HungryHole, all in one batch. Made by
## AbyssRule, which hears of each one that goes under.

const _MOST: int = 40
const _TRAIL: int = 3
const _SPEED: float = 9.0
const _GAIN: float = 26.0
const _CHEST: float = 1.2


class Flight:
	var death: DeathInfo
	var place: Vector3
	var before: Vector3
	var age: float = 0.0


var hole: HungryHole
## func(death: DeathInfo)
var arrived: Callable

var _flights: Array[Flight] = []
var _batch: MultiMesh


## False if there is no room.
func send(death: DeathInfo) -> bool:
	if _flights.size() >= _MOST:
		return false
	var flight: Flight = Flight.new()
	flight.death = death
	flight.place = death.position + Vector3.UP * _CHEST
	flight.before = flight.place
	_flights.append(flight)
	return true


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_batch = PooledBatch.add_to(self, SoulLook.wisp(), SoulLook.wisp_material(), _MOST * _TRAIL, false)


func _physics_process(delta: float) -> void:
	if _flights.is_empty() or not is_instance_valid(hole):
		return
	var goal: Vector3 = hole.global_position + Vector3.DOWN * 0.4
	for n in range(_flights.size() - 1, -1, -1):
		var flight: Flight = _flights[n]
		flight.age += delta
		flight.before = flight.place
		# Over the rim first, then down.
		var over: Vector3 = goal + Vector3.UP * minf(RiftSpots.flat_distance(flight.place, goal) * 0.5, 1.6)
		flight.place = flight.place.move_toward(over, (_SPEED + _GAIN * flight.age) * delta)
		if flight.place.distance_squared_to(goal) < 0.2:
			_flights.remove_at(n)
			arrived.call(flight.death)


func _process(_delta: float) -> void:
	var fraction: float = Engine.get_physics_interpolation_fraction()
	var shown: int = 0
	for flight in _flights:
		var way: Vector3 = flight.place - flight.before
		if way.length_squared() < 0.0001:
			way = Vector3.DOWN
		for n in _TRAIL:
			var size: float = 0.7 * (1.0 - n * 0.28)
			var place: Vector3 = flight.before.lerp(flight.place, fraction) - way * n * 1.6
			_batch.set_instance_transform(shown, SoulLook.aim(place, way, Vector3.ONE * size))
			_batch.set_instance_custom_data(shown, Color(n * 0.3, 1.0 - n * 0.3, 0.0, 0.0))
			shown += 1
	_batch.visible_instance_count = shown
