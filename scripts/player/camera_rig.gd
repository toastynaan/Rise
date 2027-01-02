class_name CameraRig
extends Node3D
## Free third-person camera rig.
##
## Attach this script to CameraPivot. Expected node layout:
##
##   CameraPivot (Node3D)   <- yaw (left/right). Follows the player.
##   └── Arm (Node3D)       <- camera_arm.gd, pitch (up/down). Comes closer when the view is blocked.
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
## Radians of camera rotation per pixel of mouse movement. The player can change
## the speed and turn up and down around in the main menu. See Settings.
@export var mouse_sensitivity: float = 0.003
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
## The same while the player slides down a hill, so that the way ahead stays in
## view.
@export var slope_follow_speed: float = 14.0
## The player never gets further above or below than this, in meters. A long
## fall would leave the picture.
@export var most_height_lag: float = 1.3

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
## Where the target was in the last frame.
var _last_goal: Vector3 = Vector3.ZERO
var _rise_speed: float = 0.0

@onready var _arm: CameraArm = $Arm
@onready var _camera: Camera3D = $Arm/Camera3D


func _ready() -> void:
	_target = get_parent() as Node3D
	_calm_view = _camera.fov
	top_level = true
	# The camera moves every rendered frame, so it must not be physics-interpolated.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	global_position = _target.global_position + target_offset
	_last_goal = global_position
	_rise_speed = vertical_follow_speed
	_pitch = deg_to_rad(start_pitch_degrees)
	_arm.rotation.x = _pitch

	var target_body: CollisionObject3D = _target as CollisionObject3D
	if target_body != null:
		_arm.exclude(target_body.get_rid())

	if capture_mouse_on_ready:
		capture_mouse()


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	# The player moves in physics ticks. Reading the interpolated transform
	# gives a smooth position on every rendered frame.
	var goal: Vector3 = _target.get_global_transform_interpolated().origin + target_offset
	_choose_rise_speed(delta)
	var place: Vector3 = Vector3(
		_chase(global_position.x, _last_goal.x, goal.x, follow_speed, delta),
		_chase(global_position.y, _last_goal.y, goal.y, _rise_speed, delta),
		_chase(global_position.z, _last_goal.z, goal.z, follow_speed, delta))
	place.y = clampf(place.y, goal.y - most_height_lag, goal.y + most_height_lag)
	global_position = place
	_last_goal = goal
	_arm.follow(delta)
	_widen_view(delta)


## Follows a goal that has moved evenly from `before` to `goal` in this frame.
## A plain lerp trails further behind when frames take longer, so an uneven
## frame rate would shake the picture at high speed. This does not.
func _chase(now: float, before: float, goal: float, pace: float, delta: float) -> float:
	var lag: float = (goal - before) / delta / pace
	return goal - lag + (now - before + lag) * exp(-pace * delta)


## Down a hill the camera keeps up. In a jump it stays calm.
func _choose_rise_speed(delta: float) -> void:
	var player: PlayerController = _target as PlayerController
	if player == null:
		return
	var wanted: float = vertical_follow_speed
	if player.is_on_floor() and player.slide.is_coasting():
		wanted = slope_follow_speed
	_rise_speed = move_toward(_rise_speed, wanted, 20.0 * delta)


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
	_arm.rotation.x = _pitch


func capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func release_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _rotate_camera(mouse_delta: Vector2) -> void:
	var turn: Vector2 = mouse_delta * mouse_sensitivity * (Settings.get_value(&"mouse_speed") as float)
	if Settings.get_value(&"invert_camera"):
		turn.y = -turn.y
	set_look_angles(rotation.y - turn.x, _pitch - turn.y)
