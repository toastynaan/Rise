class_name FaultLine
extends Node3D
## A row of pillars that runs across the floor after one enemy. The last one
## erupts right under it.
##
## Made in code by flame_strike.gd: set the values and call run().

const _GAP: float = 0.09
const _STEP: float = 1.9
const _TURN: float = 0.7
const _MAX_PILLARS: int = 11

var target: Foe
## Called with a place and true for the last pillar. It makes the pillar.
var erupt: Callable

var _wait: float = 0.0
var _place: Vector3 = Vector3.ZERO
var _way: Vector3 = Vector3.FORWARD
var _made: int = 0
var _horde: HordeSim


func run(source: Node, from: Vector3) -> void:
	_horde = HordeSim.find(source)
	_place = from
	_way = _flat(target.get_position() - from).normalized()
	Level.of(source).add_child(self)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _GAP
	if not erupt.is_valid():
		queue_free()
		return
	var gap: Vector3 = _flat(target.get_position() - _place)
	_made += 1
	if gap.length() <= _STEP * 1.1 or _made >= _MAX_PILLARS:
		erupt.call(target.get_position(), true)
		queue_free()
		return
	var turn: float = clampf(_way.signed_angle_to(gap.normalized(), Vector3.UP), -_TURN, _TURN)
	_way = _way.rotated(Vector3.UP, turn)
	_place += _way * _STEP
	if not _horde.nav.is_walkable_at(_place):
		# The crack runs under a wall and comes out behind it.
		return
	_place.y = _horde.nav.height_at(_place)
	erupt.call(_place, false)


func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0.0, offset.z)
