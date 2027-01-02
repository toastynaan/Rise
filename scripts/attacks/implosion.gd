class_name Implosion
extends Node3D
## Drags the enemies around one into it, then crushes them all together
## (Implode). The one in the middle stays its owner's to burst: it does so
## when `crushed` is emitted.
##
## Made in code by Blood Burst: set the values below, then add it to the
## level.

## The bodies have met. Emitted just before the crush lands.
signal crushed

const _REACH: float = 4.5
const _TIME: float = 0.3
const _CARRY_SPEED: float = 40.0
const _LIFT: float = 0.8
const _CRUSH_REACH: float = 1.9
const _STRING_WIDTH: float = 0.055

var prey: Prey
## The most neighbors it drags in. They are never heavy ones.
var limit: int = 12
## Dealt to everything in the crush.
var hit: HitInfo

var _time: float = 0.0
var _horde: HordeSim
var _dragged: Array[int] = []
var _starts: PackedVector3Array = PackedVector3Array()


func _ready() -> void:
	_horde = HordeSim.find(self)
	for serial in _horde.bodies.force.pick_light(prey.get_place(), _REACH, limit + 1):
		if serial != prey.key and _dragged.size() < limit:
			_dragged.append(serial)
			_starts.append(_horde.get_agent_position(_horde.agents.find(serial)))
	BloodFx.mist(self, prey.get_place() + Vector3.UP, 1.4)
	Sfx.play(&"well", -6.0)


func get_dragged_count() -> int:
	return _dragged.size()


func _physics_process(delta: float) -> void:
	_time += delta
	var place: Vector3 = prey.get_place()
	if _time >= _TIME:
		_crush(place)
		return
	var share: float = pow(_time / _TIME, 2.0)
	if not prey.is_tough() and prey.is_alive():
		_horde.bodies.carry(prey.get_index(), Vector3(place.x, _horde.nav.height_at(place) + _LIFT, place.z), 0.0)
	var strings: RedStrings = RedStrings.of(self)
	for n in _dragged.size():
		var index: int = _horde.agents.find(_dragged[n])
		if index == -1:
			continue
		var spot: Vector3 = _starts[n].lerp(place, share)
		spot.y = _horde.nav.height_at(spot) + _LIFT * share
		_horde.bodies.carry(index, spot, _CARRY_SPEED)
		strings.draw(_horde.get_agent_position(index) + Vector3.UP, place + Vector3.UP * prey.get_size(), _STRING_WIDTH)


func _crush(place: Vector3) -> void:
	# They are held until now, and drop in a heap.
	for serial in _dragged:
		var index: int = _horde.agents.find(serial)
		if index != -1:
			_horde.bodies.let_go(index)
	crushed.emit()
	var struck: PackedInt32Array = _horde.query_circle(place, _CRUSH_REACH).slice(0, limit * 2)
	# A wall may have kept some of them from the middle.
	for serial in _dragged:
		var index: int = _horde.agents.find(serial)
		if index != -1 and index not in struck:
			struck.append(index)
	for index in struck:
		var inward: Vector3 = (place - _horde.get_agent_position(index)).slide(Vector3.UP).normalized()
		_horde.damage_agent(index, hit, inward)
	for enemy in Hits.get_big_enemies(self):
		if enemy.get_flat_distance_to(place) <= _CRUSH_REACH + enemy.radius:
			enemy.take_hit(hit, Vector3.ZERO)
	GameEvents.camera_shake_requested.emit(0.15)
	queue_free()
