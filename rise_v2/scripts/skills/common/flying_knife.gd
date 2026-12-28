class_name FlyingKnife
extends Node3D
## One thrown knife. It flies straight and cuts each enemy it passes once,
## until it has cut `pierce` of them or meets a wall. Made by Fan of Knives.

const _SPEED: float = 34.0
const _WIDTH: float = 0.45

var hit: HitInfo
var pierce: int = 4
var max_distance: float = 14.0

var _direction: Vector3 = Vector3.FORWARD
var _travelled: float = 0.0
var _count: int = 0
var _cuts: CutOnce = CutOnce.new()


func launch(from: Vector3, direction: Vector3) -> void:
	_direction = direction
	var blade: MeshInstance3D = SwordMesh.make_steel()
	blade.scale = Vector3(1.2, 1.2, 0.62)
	add_child(blade)
	add_child(ShotTrail.make(Schools.School.BLADE, 0.16, 2.2))
	look_at_from_position(from, from + direction)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	var from: Vector3 = global_position
	var to: Vector3 = from + _direction * _SPEED * delta
	global_position = to
	_travelled += _SPEED * delta
	_count += _cuts.strip(self, from, to, _WIDTH, hit, _direction, pierce - _count)
	var horde: HordeSim = HordeSim.find(self)
	var is_at_wall: bool = horde != null and not horde.nav.is_walkable_at(to)
	if is_at_wall:
		SteelSparks.fire(self, to, -_direction)
	if is_at_wall or _count >= pierce or _travelled >= max_distance:
		queue_free()
