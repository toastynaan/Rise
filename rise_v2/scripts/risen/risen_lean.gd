class_name RisenLean
extends SkeletonModifier3D
## Gives the body weight. He leans into a start, back on a stop and into a
## turn, folds when he lands, stretches when he jumps, and slumps when he is
## nearly dead.
##
## A child of the Risen's Skeleton3D, named "Lean". It runs after the clips
## and before RisenFeet, which keeps the soles down while the hips drop.

## Radians of lean for each m/s² of acceleration.
const _LEAN_PER_ACCELERATION: float = 0.0062
const _MOST_LEAN: float = 0.30
## Radians of bank for each m/s² of turning.
const _BANK_PER_ACCELERATION: float = 0.0050
const _MOST_BANK: float = 0.32
## The spring under the hips.
const _STIFFNESS: float = 210.0
const _DAMPING: float = 17.0
## How much of a fall's speed goes into the spring.
const _LANDING_SHARE: float = 0.34
const _MOST_DROP: float = 0.42
const _JUMP_STRETCH: float = 1.5
const _LOW_HEALTH: float = 0.35

## How far the hips hang below the clip right now, in meters.
var drop: float = 0.0

var _drop_speed: float = 0.0
var _lean: Vector2 = Vector2.ZERO
var _slope: Quaternion = Quaternion.IDENTITY
var _slump: float = 0.0
var _last_velocity: Vector3 = Vector3.ZERO
var _push: Vector3 = Vector3.ZERO

@onready var _body: RisenBody = RisenBody.of(self)
@onready var _skeleton: Skeleton3D = get_skeleton()
@onready var _root: int = _skeleton.find_bone("root")
@onready var _hips: int = _skeleton.find_bone("hips")
@onready var _spine: int = _skeleton.find_bone("spine")
@onready var _chest: int = _skeleton.find_bone("chest")
@onready var _head: int = _skeleton.find_bone("head")


func _ready() -> void:
	set_physics_process(_body.player != null)
	_body.motion.landed.connect(_on_landed)
	_body.motion.jumped.connect(_on_jumped)


func _physics_process(delta: float) -> void:
	var velocity: Vector3 = _body.player.velocity.slide(Vector3.UP)
	_push = _push.lerp((velocity - _last_velocity) / delta, 0.3)
	_last_velocity = velocity


func _process_modification_with_delta(delta: float) -> void:
	delta = minf(delta, 0.04)
	_step_spring(delta)
	_step_lean(delta)
	var tilt: Basis = Basis(_slope) * Basis(Vector3.RIGHT, _lean.x) * Basis(Vector3.BACK, -_lean.y)
	_turn(_root, tilt)
	var pose: Transform3D = _skeleton.get_bone_global_pose(_hips)
	pose.origin.y -= drop
	_skeleton.set_bone_global_pose(_hips, pose)
	# The back folds over the bent knees, and the head stays up.
	var fold: float = clampf(drop, -0.1, 0.4) * 0.9
	_turn(_spine, Basis(Vector3.RIGHT, fold + _slump * 0.10))
	_turn(_chest, Basis(Vector3.RIGHT, fold * 0.6 + _slump * 0.14))
	_turn(_head, Basis(Vector3.RIGHT, -fold * 1.1 + _slump * 0.05))


func _step_spring(delta: float) -> void:
	_drop_speed += (-_STIFFNESS * drop - _DAMPING * _drop_speed) * delta
	drop = clampf(drop + _drop_speed * delta, -0.06, _MOST_DROP)
	var is_weak: bool = _body.player.health.get_ratio() < _LOW_HEALTH and not _body.player.health.is_dead()
	_slump = move_toward(_slump, 1.0 if is_weak else 0.0, delta * 1.5)


func _step_lean(delta: float) -> void:
	var here: Basis = _skeleton.global_basis.orthonormalized()
	var push: Vector3 = _push * here
	var wish: Vector2 = Vector2(
		clampf(push.z * _LEAN_PER_ACCELERATION, -_MOST_LEAN, _MOST_LEAN),
		clampf(push.x * _BANK_PER_ACCELERATION, -_MOST_BANK, _MOST_BANK))
	var level: Quaternion = Quaternion.IDENTITY
	if _body.motion.stance == RisenMotion.Stance.SLIDE and _body.player.is_on_floor():
		level = Quaternion(Vector3.UP, (_body.player.get_floor_normal() * here).normalized())
	elif _body.motion.stance != RisenMotion.Stance.GROUND:
		wish *= 0.4
	_lean = _lean.lerp(wish, 1.0 - exp(-9.0 * delta))
	_slope = _slope.slerp(level, 1.0 - exp(-10.0 * delta))


## Turns a bone and everything on it, in the skeleton's own directions.
func _turn(bone: int, by: Basis) -> void:
	var pose: Transform3D = _skeleton.get_bone_global_pose(bone)
	pose.basis = by * pose.basis
	_skeleton.set_bone_global_pose(bone, pose)


func _on_landed(speed: float) -> void:
	_drop_speed += minf(speed * _LANDING_SHARE, 7.0)


func _on_jumped() -> void:
	_drop_speed = -_JUMP_STRETCH
