class_name RisenGaze
extends SkeletonModifier3D
## Turns the head to what matters: the nearest enemy, or where the camera
## looks when nobody is near. During a cast the chest turns with it, so the
## open hand points at somebody.
##
## A child of the Risen's Skeleton3D, named "Gaze".

const _REACH: float = 11.0
const _LOOK_EVERY: float = 0.12
## How far he can look to the side and up or down, in radians.
const _MOST_YAW: float = 1.25
const _MOST_PITCH: float = 0.5
## Enemies further round than this are behind him, and he does not look.
const _BEHIND: float = 2.0
const _EYE_HEIGHT: float = 1.7
const _TARGET_HEIGHT: float = 1.2

## From 0 to 1: how much the chest follows. Set by RisenGestures.
var aim: float = 0.0
## Where the nearest enemy is, or Targeting.NONE.
var target: Vector3 = Targeting.NONE

var _wait: float = 0.0
var _turn: Vector2 = Vector2.ZERO
var _aim_now: float = 0.0

@onready var _body: RisenBody = RisenBody.of(self)
@onready var _skeleton: Skeleton3D = get_skeleton()
@onready var _chest: int = _skeleton.find_bone("chest")
@onready var _neck: int = _skeleton.find_bone("neck")
@onready var _head: int = _skeleton.find_bone("head")


func _ready() -> void:
	set_physics_process(_body.player != null)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = _LOOK_EVERY
		target = Targeting.nearest(self, _body.player.global_position, _REACH)


## The side an enemy is on: 1 left, -1 right, 0 when there is none.
func get_side() -> int:
	if not Targeting.found(target):
		return 0
	return int(signf(_get_angles(target).x))


func _process_modification_with_delta(delta: float) -> void:
	var wish: Vector2 = _get_wish()
	_turn = _turn.lerp(wish, 1.0 - exp(-8.0 * delta))
	_aim_now = lerpf(_aim_now, aim, 1.0 - exp(-18.0 * delta))
	var yaw: float = _turn.x
	_turn_bone(_chest, yaw * (0.12 + 0.45 * _aim_now), 0.0)
	_turn_bone(_neck, yaw * 0.30 * (1.0 - _aim_now * 0.5), _turn.y * 0.35)
	_turn_bone(_head, yaw * 0.50 * (1.0 - _aim_now * 0.5), _turn.y * 0.65)


func _get_wish() -> Vector2:
	match _body.motion.stance:
		RisenMotion.Stance.DEATH, RisenMotion.Stance.DASH:
			return Vector2.ZERO
	if Targeting.found(target):
		var angles: Vector2 = _get_angles(target)
		if absf(angles.x) < _BEHIND:
			return Vector2(clampf(angles.x, -_MOST_YAW, _MOST_YAW), clampf(angles.y, -_MOST_PITCH, _MOST_PITCH))
	if not _body.motion.is_standing():
		return Vector2.ZERO
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.ZERO
	var ahead: Vector2 = _get_angles(camera.global_position - camera.global_basis.z * 30.0)
	if absf(ahead.x) > _BEHIND:
		return Vector2.ZERO
	return Vector2(clampf(ahead.x, -0.9, 0.9), clampf(ahead.y, -0.3, 0.3))


## Yaw (left is positive) and pitch (down is positive) toward a place.
func _get_angles(place: Vector3) -> Vector2:
	var way: Vector3 = (place + Vector3.UP * (_TARGET_HEIGHT - _EYE_HEIGHT) - _body.global_position) * _body.global_basis.orthonormalized()
	return Vector2(atan2(-way.x, -way.z), -atan2(way.y, Vector2(way.x, way.z).length()))


func _turn_bone(bone: int, yaw: float, pitch: float) -> void:
	var pose: Transform3D = _skeleton.get_bone_global_pose(bone)
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, yaw)
	pose.basis = Basis(side, pitch) * Basis(Vector3.UP, yaw) * pose.basis
	_skeleton.set_bone_global_pose(bone, pose)
