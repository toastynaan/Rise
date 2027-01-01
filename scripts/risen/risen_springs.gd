class_name RisenSprings
extends SkeletonModifier3D
## Lets the loose things swing: the chain, its pendant, the hem of the
## sweater and the cargo pockets. Each is one bone whose tip trails behind.
##
## A child of the Risen's Skeleton3D, named "Springs", after everything else.

## How a bone swings. `pull` brings it back, `calm` stops the swinging and
## `most` is the furthest it turns, in radians. `front` is true for a bone that
## lies on the chest and must not sink into it.
class Loose:
	var bone: int
	var pull: float
	var calm: float
	var most: float
	var front: bool
	var length: float = 0.1
	var tip: Vector3
	var speed: Vector3
	var last_root: Vector3


## Bone, pull, calm, most, lies on the chest.
const _BONES: Array[Array] = [
	["chain", 85.0, 6.0, 0.60, true],
	["pendant", 120.0, 6.0, 1.10, true],
	["hem_front", 170.0, 13.0, 0.30, false],
	["hem_back", 150.0, 12.0, 0.45, false],
	["pocket.L", 260.0, 13.0, 0.22, false],
	["pocket.R", 260.0, 13.0, 0.22, false],
]
const _LENGTHS: Array[float] = [0.24, 0.06, 0.10, 0.10, 0.12, 0.12]
const _GRAVITY: float = 9.0
## The share of his own speed that the air holds back.
const _AIR: float = 0.16
## Further than this in one frame is a teleport, not a move.
const _JUMP_CUT: float = 2.5

var _loose: Array[Loose] = []

@onready var _body: RisenBody = RisenBody.of(self)
@onready var _skeleton: Skeleton3D = get_skeleton()
@onready var _chest: int = _skeleton.find_bone("chest")


func _ready() -> void:
	for n in _BONES.size():
		var one: Loose = Loose.new()
		one.bone = _skeleton.find_bone(_BONES[n][0])
		one.pull = _BONES[n][1]
		one.calm = _BONES[n][2]
		one.most = _BONES[n][3]
		one.front = _BONES[n][4]
		one.length = _LENGTHS[n]
		one.last_root = Vector3.INF
		_loose.append(one)


func _process_modification_with_delta(delta: float) -> void:
	if delta <= 0.0:
		return
	var world: Transform3D = _skeleton.get_global_transform_interpolated()
	for one in _loose:
		_swing(one, world, minf(delta, 0.033))


func _swing(one: Loose, world: Transform3D, delta: float) -> void:
	var pose: Transform3D = _skeleton.get_bone_global_pose(one.bone)
	var root: Vector3 = world * pose.origin
	var rest: Vector3 = (world.basis * pose.basis.y).normalized()
	if not one.last_root.is_finite() or root.distance_to(one.last_root) > _JUMP_CUT:
		one.tip = root + rest * one.length
		one.speed = Vector3.ZERO
		one.last_root = root
	var carried: Vector3 = (root - one.last_root) / delta * (1.0 - _AIR)
	one.last_root = root
	var goal: Vector3 = root + rest * one.length
	var push: Vector3 = (goal - one.tip) * one.pull - (one.speed - carried) * one.calm + Vector3.DOWN * _GRAVITY
	one.speed += push * delta
	one.tip += one.speed * delta

	var way: Vector3 = (one.tip - root).normalized()
	var turn: float = rest.angle_to(way)
	if turn > one.most:
		way = rest.slerp(way, one.most / turn)
	if one.front:
		way = _off_the_chest(way, rest, world)
	one.tip = root + way * one.length
	var back: Basis = world.basis.orthonormalized().transposed()
	pose.basis = Basis(Quaternion(back * rest, (back * way).normalized())) * pose.basis
	_skeleton.set_bone_global_pose(one.bone, pose)


## A chain can swing away from the chest, but not into it.
func _off_the_chest(way: Vector3, rest: Vector3, world: Transform3D) -> Vector3:
	var ahead: Vector3 = (world.basis * _skeleton.get_bone_global_pose(_chest).basis.z).normalized()
	var missing: float = rest.dot(ahead) - way.dot(ahead)
	if missing <= 0.0:
		return way
	return (way + ahead * missing).normalized()
