class_name MovementYard
extends Node3D
## The movement yard: a place to play with nothing but the player's body.
## Nobody hunts them and nothing has to be done.
##
## Attach to the root of scenes/arenas/movement_yard.tscn. The scene is made
## by tools/build_movement_yard.gd.
##
##   R    back to the top of the first slope
##   L    one level more, to see how the cards wait for a slide or a jump
##   T    the training menu, for upgrades and the dash
##
## Falling out of the yard leads back to the top as well. Dying loads the
## yard again.

## The player is held at the start this long, until their old speed is gone.
const _SETTLE_SECONDS: float = 0.35
const _DEATH_PAUSE: float = 2.5

## Where the player starts, at the top of the first slope.
@export var start: Vector3 = Vector3.ZERO
## Which way they look there, in degrees.
@export var start_yaw: float = 0.0
## Lower than this the player has fallen out of the yard.
@export var lowest: float = -6.0

var _player: PlayerController
var _settle_left: float = 0.0


func _ready() -> void:
	_player = PlayerController.find(self)
	GameEvents.player_died.connect(_on_player_died)


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_R:
		start_over()
	elif key.physical_keycode == KEY_L:
		_player.experience.add(_player.experience.get_needed_xp())


func _physics_process(delta: float) -> void:
	if _player.global_position.y < lowest:
		start_over()
	if _settle_left > 0.0:
		_settle_left -= delta
		_player.global_position = start


## Puts the player back at the top, looking down the slope.
func start_over() -> void:
	_player.slide.cancel()
	_player.velocity = Vector3.ZERO
	_player.global_position = start
	_player.reset_physics_interpolation()
	var rig: CameraRig = _player.get_node("CameraPivot") as CameraRig
	rig.global_position = start + rig.target_offset
	rig.set_look_angles(deg_to_rad(start_yaw), deg_to_rad(rig.start_pitch_degrees))
	_settle_left = _SETTLE_SECONDS


func _on_player_died() -> void:
	await get_tree().create_timer(_DEATH_PAUSE).timeout
	Ascent.reset()
	GamePause.reset()
	get_tree().reload_current_scene()
