class_name PracticeYard
extends Node3D
## The practice yard: a lawn, a hill and things to hit, for trying out one move
## at a time. Nothing that happens here reaches a real run: no experience, no
## cards, no death, and nothing is written to the save file.
##
## Attach to the root of scenes/arenas/practice_yard.tscn. The scene is made by
## tools/build_practice_yard.gd. It is opened from the pause menu, or with
## Ascent.open_practice().
##
## This script has the keys. What they do is in the children:
##
##   Moves     practice_moves.gd     which move the player holds
##   Targets   practice_targets.gd   what there is to hit
##   Panel     practice_panel.gd     what is on the screen
##
## The keys are listed in KEYS, and the panel shows them from there.

signal changed

const KEYS: Array[String] = [
	"↑ ↓  move     ← →  tier",
	"Q E  school     F  form     U  upgrades",
	"1 – 5  targets     H  targets never die",
	"N  night     M  slow motion     R  start",
	"T  combine moves, classes, items",
]
const _SLOW: float = 0.2
## The player is held at the start this long, until their old speed is gone.
const _SETTLE_SECONDS: float = 0.25

## Where the player starts.
@export var start: Vector3 = Vector3.ZERO
## Lower than this the player has fallen out of the yard.
@export var lowest: float = -6.0
@export var day: ForestMood
@export var night: ForestMood

var is_night: bool = false
var is_slow: bool = false

var _player: PlayerController
var _settle_left: float = 0.0

@onready var moves: PracticeMoves = $Moves
@onready var targets: PracticeTargets = $Targets
@onready var _weather: ForestWeather = $Weather


func _enter_tree() -> void:
	Codex.is_practice = true


func _exit_tree() -> void:
	Codex.is_practice = false
	HitStop.set_normal_speed(1.0)


func _ready() -> void:
	_player = PlayerController.find(self)
	_player.health.invulnerable = true


func _physics_process(delta: float) -> void:
	if _player.global_position.y < lowest:
		start_over()
	if _settle_left > 0.0:
		_settle_left -= delta
		_player.global_position = start


## Not _unhandled_input(): the interface would take the arrow keys first. While a
## menu is open the game is paused, and this is not called.
func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	if _press(key.physical_keycode, key.echo):
		get_viewport().set_input_as_handled()


## True if the key does something here. Only the move keys repeat while held.
func _press(key: Key, is_echo: bool) -> bool:
	match key:
		KEY_UP:
			moves.step_move(-1)
			return true
		KEY_DOWN:
			moves.step_move(1)
			return true
	if is_echo:
		return false
	match key:
		KEY_LEFT:
			moves.step_tier(-1)
		KEY_RIGHT:
			moves.step_tier(1)
		KEY_Q:
			moves.step_school(-1)
		KEY_E:
			moves.step_school(1)
		KEY_F:
			moves.step_form()
		KEY_U:
			moves.toggle_upgrades()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			targets.put((key - KEY_1) as PracticeTargets.Kind)
		KEY_H:
			targets.toggle_never_die()
		KEY_N:
			set_night(not is_night)
		KEY_M:
			set_slow(not is_slow)
		KEY_R:
			start_over()
		_:
			return false
	return true


## Every attack has to read on sunny grass and in the dark.
func set_night(value: bool) -> void:
	is_night = value
	_weather.put_on(night if is_night else day)
	# How enemies are painted for the dark floors. See ForestWeather.
	RenderingServer.global_shader_parameter_set(&"body_day", 0.0 if is_night else 1.0)
	changed.emit()


func set_slow(value: bool) -> void:
	is_slow = value
	HitStop.set_normal_speed(_SLOW if is_slow else 1.0)
	changed.emit()


## Back to the start, looking at the targets, and all of them fresh.
func start_over() -> void:
	_player.slide.cancel()
	_player.velocity = Vector3.ZERO
	_player.global_position = start
	_player.reset_physics_interpolation()
	var rig: CameraRig = _player.get_node("CameraPivot") as CameraRig
	rig.global_position = start + rig.target_offset
	rig.set_look_angles(0.0, deg_to_rad(rig.start_pitch_degrees))
	_settle_left = _SETTLE_SECONDS
	targets.put(targets.kind)
