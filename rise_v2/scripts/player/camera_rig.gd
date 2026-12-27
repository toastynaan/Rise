class_name CameraRig
extends Node3D
## Free third-person camera rig.
##
## Attach this script to CameraPivot. Expected node layout:
##
##   CameraPivot (Node3D)   <- yaw (left/right). Follows the player.
##   └── SpringArm3D        <- pitch (up/down). Pulls the camera in when the view is blocked.
##       └── Camera3D
##
## CameraPivot is a child of the player in the scene tree, but it is set to
## "top level" so it ignores the player's transform. It follows the player's
## position by itself, which lets us smooth the motion.
##
## The camera sits further back than a duel camera would, so the crowd
## around the player stays in view.
##
## GamePause frees the mouse for menus and captures it again afterwards.
## This script only captures it on a click, for when the window regains
## focus.

@export_group("Look")
## Radians of camera rotation per pixel of mouse movement.
@export var mouse_sensitivity: float = 0.003
@export var invert_y: bool = false
## Lowest pitch. Negative values put the camera above the player, looking down.
@export_range(-89.0, 0.0, 1.0, "degrees") var min_pitch_degrees: float = -70.0
## Highest pitch. Positive values put the camera low, looking up.
@export_range(0.0, 89.0, 1.0, "degrees") var max_pitch_degrees: float = 30.0
@export_range(-89.0, 89.0, 1.0, "degrees") var start_pitch_degrees: float = -22.0

@export_group("Follow")
## The point the camera orbits, measured from the player's feet.
@export var target_offset: Vector3 = Vector3(0.0, 1.7, 0.0)
## Higher values follow the player more tightly. Lower values feel looser.
@export var follow_speed: float = 20.0
## Kept lower than follow_speed so small bumps do not shake the camera.
@export var vertical_follow_speed: float = 8.0

@export_group("Speed")
## The view widens by up to this many degrees at `full_speed`, in m/s.
@export var speed_widening: float = 16.0
@export var calm_speed: float = 9.0
@export var full_speed: float = 24.0

@export_group("Mouse")
@export var capture_mouse_on_ready: bool = true

var _target: Node3D
var _pitch: float = 0.0
var _calm_view: float = 70.0

@onready var _spring_arm: SpringArm3D = $SpringArm3D
@onready var _camera: Camera3D = $SpringArm3D/Camera3D


func _ready() -> void:
	_target = get_parent() as Node3D
	_calm_view = _camera.fov
	top_level = true
	# The camera moves every rendered frame, so it must not be physics-interpolated.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	global_position = _target.global_position + target_offset
	_pitch = deg_to_rad(start_pitch_degrees)
	_spring_arm.rotation.x = _pitch

	var target_body: CollisionObject3D = _target as CollisionObject3D
	if target_body != null:
		_spring_arm.add_excluded_object(target_body.get_rid())

	if capture_mouse_on_ready:
		capture_mouse()


func _process(delta: float) -> void:
	# The player moves in physics ticks. Reading the interpolated transform
	# gives a smooth position on every rendered frame.
	var target_position: Vector3 = _target.get_global_transform_interpolated().origin + target_offset
	var horizontal_weight: float = 1.0 - exp(-follow_speed * delta)
	var vertical_weight: float = 1.0 - exp(-vertical_follow_speed * delta)

	var new_position: Vector3 = global_position
	new_position.x = lerpf(new_position.x, target_position.x, horizontal_weight)
	new_position.z = lerpf(new_position.z, target_position.z, horizontal_weight)
	new_position.y = lerpf(new_position.y, target_position.y, vertical_weight)
	global_position = new_position
	_widen_view(delta)


func _widen_view(delta: float) -> void:
	var player: PlayerController = _target as PlayerController
	if player == null:
		return
	var share: float = clampf(inverse_lerp(calm_speed, full_speed, player.get_horizontal_speed()), 0.0, 1.0)
	_camera.fov = lerpf(_camera.fov, _calm_view + speed_widening * share, 1.0 - exp(-6.0 * delta))


func _input(event: InputEvent) -> void:
	# Click the game window to take the mouse back. This runs in _input and
	# marks the click as handled, so the same click does not also fire a skill.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed:
		capture_mouse()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_rotate_camera(motion.screen_relative)


## Yaw-only basis of the camera. Multiply an input direction by this to make
## movement camera-relative. It never tilts, so the result stays horizontal.
func get_flat_basis() -> Basis:
	return Basis(Vector3.UP, rotation.y)


func get_yaw() -> float:
	return rotation.y


func get_pitch() -> float:
	return _pitch


## Sets the camera angles directly, in radians. Pitch is clamped to the limits.
func set_look_angles(yaw: float, pitch: float) -> void:
	rotation.y = wrapf(yaw, -PI, PI)
	_pitch = clampf(pitch, deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))
	_spring_arm.rotation.x = _pitch


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _rotate_camera(mouse_delta: Vector2) -> void:
	var pitch_change: float = -mouse_delta.y * mouse_sensitivity
	if invert_y:
		pitch_change = -pitch_change
	set_look_angles(rotation.y - mouse_delta.x * mouse_sensitivity, _pitch + pitch_change)
