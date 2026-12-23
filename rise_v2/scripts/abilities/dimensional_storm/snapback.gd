class_name Snapback
extends Node3D
## Snapback, what Spatial Collapse becomes with Dimensional Storm. A second
## after the fold, normal survivors are Shocked and put back where they
## stood, six at once. The Fusion's rule sends lightning after each: a star.
##
## Owned by a Collapse, which calls note() for everyone it is about to fold
## and start() once they are packed.

const _WAIT: float = 1.0
## The rule draws six bolts a second.
const _AT_ONCE: int = 6
const _WAVE_GAP: float = 1.05
const _SHOCK_TIME: float = 4.0
const _SHORTEST: float = 2.0

var most: int = 12
var power: float = 5.0

## Where they stood, by serial.
var _homes: Dictionary = {}
var _wait: float = _WAIT
var _center: Vector3


func note(horde: HordeSim, indices: PackedInt32Array) -> void:
	for index in indices:
		_homes[horde.agents.serials[index]] = horde.agents.positions[index]


func start(source: Node, center: Vector3) -> void:
	_center = center
	Level.of(source).add_child(self)
	global_position = center


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _WAVE_GAP
	if not _send_back() or most <= 0:
		queue_free()


## One wave, spread over all sides. False if nobody was left.
func _send_back() -> bool:
	var horde: HordeSim = HordeSim.find(self)
	var ready: Array[int] = []
	for serial: int in _homes.keys():
		var index: int = horde.agents.find(serial)
		if index == -1 or RiftSpots.flat_distance(_homes[serial], _center) < _SHORTEST:
			_homes.erase(serial)
		elif horde.status.rift.can_relocate(index):
			ready.append(serial)
	if ready.is_empty():
		return false
	ready.sort_custom(func(a: int, b: int) -> bool: return _get_angle(a) < _get_angle(b))
	var count: int = mini(mini(_AT_ONCE, most), ready.size())
	for n in count:
		var serial: int = ready[n * ready.size() / count]
		var index: int = horde.agents.find(serial)
		horde.status.shock.shock(index, _SHOCK_TIME, power)
		if horde.status.rift.relocate(index, _homes[serial]):
			most -= 1
		_homes.erase(serial)
	LightningFx.burst(self, _center, 2.0)
	Sfx.play(&"bolt", -5.0)
	return true


func _get_angle(serial: int) -> float:
	var way: Vector3 = _homes[serial] - _center
	return atan2(way.z, way.x)
