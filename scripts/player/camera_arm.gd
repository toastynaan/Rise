class_name CameraArm
extends Node3D
## Holds the camera at its distance and brings it closer when something is in
## the way.
##
## Add under CameraPivot, named "Arm", with the camera as its child. CameraRig
## tilts it and calls follow() in every rendered frame.
##
## Godot's own SpringArm3D moves in physics ticks and jumps to the new length at
## once, so every trunk that passes makes the picture jump. This one waits a
## moment first: a tree that passes behind the player is no reason to come
## closer. It only hurries when the camera itself stays inside something. It
## goes back out slowly.

@export var length: float = 6.5
## The camera keeps this much room around itself, in meters.
@export var room: float = 0.25
@export_flags_3d_physics var collision_mask: int = 1

## Something must stay in the way for this long, in seconds.
const _PATIENCE: float = 0.22
## The same if the camera is inside of it. Nobody sees a trunk from within.
const _INSIDE_PATIENCE: float = 0.1
## The ground comes closer little by little. That is followed at once, in
## meters.
const _LITTLE: float = 0.8
## How fast the arm changes. Higher is faster.
const _HURRY: float = 45.0
const _IN: float = 9.0
const _OUT: float = 3.5
const _LEAST: float = 0.6

var _now: float = 0.0
var _blocked_for: float = 0.0
var _ball: SphereShape3D = SphereShape3D.new()
var _query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()

@onready var _camera: Node3D = get_child(0) as Node3D


func _ready() -> void:
	_now = length
	_ball.radius = room
	_query.shape = _ball
	_query.collision_mask = collision_mask
	_hold()


func exclude(body: RID) -> void:
	_query.exclude = [body]


## How far the camera is from the point it looks at, in meters.
func get_length() -> float:
	return _now


## Call after the rig has moved and turned.
func follow(delta: float) -> void:
	var free: float = _get_free_length()
	if free >= _now:
		_blocked_for = 0.0
		_now = lerpf(_now, free, 1.0 - exp(-_OUT * delta))
	else:
		_blocked_for += delta
		_now = lerpf(_now, free, 1.0 - exp(-_get_pace(_now - free) * delta))
	_hold()


## `missing` is how much shorter the arm has to be, in meters.
func _get_pace(missing: float) -> float:
	if (_blocked_for > _INSIDE_PATIENCE or missing < _LITTLE) and _is_inside():
		return _HURRY
	if _blocked_for > _PATIENCE:
		return _IN
	return 0.0


func _get_free_length() -> float:
	_query.transform = Transform3D(Basis.IDENTITY, global_position)
	_query.motion = global_basis.z * length
	var share: PackedFloat32Array = get_world_3d().direct_space_state.cast_motion(_query)
	if share.is_empty():
		return length
	return maxf(share[0] * length, _LEAST)


## True if the camera has no room where it is.
func _is_inside() -> bool:
	_query.transform = Transform3D(Basis.IDENTITY, global_position + global_basis.z * _now)
	_query.motion = Vector3.ZERO
	return not get_world_3d().direct_space_state.intersect_shape(_query, 1).is_empty()


func _hold() -> void:
	_camera.position = Vector3(0.0, 0.0, _now)
