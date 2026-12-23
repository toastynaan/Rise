class_name SummonDash
extends Node
## Rushes one summon along a path, faster than it can walk, and lets it go
## at the end. ArmyBrain does not move it meanwhile (Summon.is_led).
##
##   var dash: SummonDash = SummonDash.send(army, summon, path, 24.0)
##   dash.moved = func(from: Vector3, to: Vector3) -> void: ...   # each tick
##   dash.arrived = func() -> void: ...
##
## It frees itself. A summon that falls on the way ends it.

## Meters between two of the shadows it leaves behind.
const _SHADOW_GAP: float = 2.2
const _SHADOW_COLOR: Color = Color(0.1, 0.04, 0.2)
## The point of the strike's movement in which the arm is held out.
const _LUNGE_POSE: float = 0.66

var moved: Callable
var arrived: Callable
## How its shadows look.
var shadow_look: SummonLooks.Look = SummonLooks.Look.SKELETON
var shadow_color: Color = _SHADOW_COLOR

var _army: ArmySim
var _summon: Summon
var _path: PackedVector3Array = PackedVector3Array()
var _speed: float = 20.0
var _next: int = 0
var _since_shadow: float = 0.0


static func send(army: ArmySim, summon: Summon, path: PackedVector3Array, speed: float) -> SummonDash:
	var dash: SummonDash = SummonDash.new()
	dash._army = army
	dash._summon = summon
	dash._path = path
	dash._speed = speed
	summon.is_led = true
	army.add_child(dash)
	return dash


func _physics_process(delta: float) -> void:
	if not _summon.is_up() or not _army.summons.has(_summon):
		queue_free()
		return
	var from: Vector3 = _summon.position
	var left: float = _speed * delta
	while left > 0.0 and _next < _path.size():
		var way: Vector3 = _path[_next] - _summon.position
		way.y = 0.0
		var step: float = minf(left, way.length())
		if step > 0.001:
			_summon.position += way.normalized() * step
			_summon.face(way)
		left -= step
		if step >= way.length() - 0.001:
			_next += 1
	_summon.position.y = _army.horde.nav.height_at(_summon.position)
	_show(from)
	if moved.is_valid():
		moved.call(from, _summon.position)
	if _next >= _path.size():
		if arrived.is_valid():
			arrived.call()
		queue_free()


func _exit_tree() -> void:
	_summon.is_led = false


func _show(from: Vector3) -> void:
	_summon.strike_age = maxf((_summon.type.wind_up + Summon.FOLLOW_THROUGH) * _LUNGE_POSE, _summon.type.wind_up + 0.001)
	var length: float = from.distance_to(_summon.position)
	_summon.walk_phase += length * 1.2
	_since_shadow += length
	if _since_shadow >= _SHADOW_GAP:
		_since_shadow = 0.0
		_army.renderer.show_phantom(shadow_look, from, _summon.get_forward(), _summon.size, shadow_color)
