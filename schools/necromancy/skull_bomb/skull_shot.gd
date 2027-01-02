class_name SkullShot
extends Node3D
## One Skull Bomb in flight: it flies in an arc onto an enemy, chatters with its jaw on
## the way, and calls `on_land` with itself when it is there. Walls do not stop it, it
## flies over everything.
##
## Made in code by skull_bomb.gd: set the values, add it to the level, then call launch().

const _FLAME_GAP: float = 0.035
## The top of the arc for each meter of the way, and at the least.
const _ARC: float = 0.17
const _LEAST_ARC: float = 0.9
const _LEAST_TIME: float = 0.28

## Whom it follows, as long as that one lives. Null flies to `goal`.
var foe: Foe
var goal: Vector3
var speed: float = 15.0
var size: float = 1.0
var on_land: Callable

var _from: Vector3
var _age: float = 0.0
var _time: float = 1.0
var _arc: float = 1.0
var _flame_wait: float = 0.0
var _way: Vector3 = Vector3.FORWARD
var _look: MeshInstance3D
var _tail: BloodTail


func launch(from: Vector3) -> void:
	_from = from
	var far: float = from.distance_to(goal)
	_time = maxf(far / speed, _LEAST_TIME)
	_arc = maxf(far * _ARC, _LEAST_ARC)
	_look = BoneProps.make(&"skull", size * 1.3)
	_look.set_instance_shader_parameter("heat", 0.12)
	add_child(_look)
	_tail = SoulRope.tail(0.13 * size, 1.9 * size)
	add_child(_tail)
	global_position = from
	_way = (goal - from).slide(Vector3.UP).normalized() if (goal - from).slide(Vector3.UP).length() > 0.05 else Vector3.FORWARD
	_point(_way)
	reset_physics_interpolation()


## The flat way it flies.
func get_way() -> Vector3:
	return _way


func _physics_process(delta: float) -> void:
	_age += delta
	if foe != null and foe.is_alive():
		goal = foe.get_position()
	var along: float = minf(_age / _time, 1.0)
	var before: Vector3 = global_position
	global_position = _from.lerp(goal, along) + Vector3.UP * _arc * 4.0 * along * (1.0 - along)
	var moved: Vector3 = global_position - before
	if moved.slide(Vector3.UP).length() > 0.001:
		_way = moved.slide(Vector3.UP).normalized()
	if moved.length() > 0.001:
		_point(moved.normalized())
	_burn(delta, moved / maxf(delta, 0.001))
	if along >= 1.0:
		_land()


func _land() -> void:
	_tail.let_go()
	if on_land.is_valid():
		on_land.call(self)
	queue_free()


## It looks where it flies and nods, as if it laughed.
func _point(way: Vector3) -> void:
	var nod: float = sin(_age * 30.0) * 0.16
	_look.global_basis = (Basis.looking_at(way) * Basis(Vector3.RIGHT, nod)).scaled(Vector3.ONE * size * 1.3)


func _burn(delta: float, velocity: Vector3) -> void:
	_flame_wait -= delta
	if _flame_wait > 0.0:
		return
	_flame_wait = _FLAME_GAP
	SoulFlames.of(self).add(global_position - Vector3.UP * 0.2 * size, 0.5 * size, 0.62 * size, -velocity.normalized() * 0.5, 0.2, 0.0, velocity * 0.35)
