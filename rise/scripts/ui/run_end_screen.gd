class_name RunEndScreen
extends CanvasLayer
## The screen at the end of a run: victory or defeat, a few numbers, and a
## way to start again.
##
## Scene: scenes/ui/run_end_screen.tscn. It follows the scene's RunManager.
##
## It appears show_delay seconds after the run ends and pauses the game.
## The ui_accept action (Enter or Space) starts a new run by reloading the
## scene. Like the level-up cards, it ignores input for a moment at first.
##
## This node keeps running while the game is paused (Process Mode: Always).

@export var show_delay: float = 2.0
## Seconds the screen ignores input after it appears.
@export var input_delay: float = 0.8
@export var victory_color: Color = Color("#ffd98a")
@export var defeat_color: Color = Color("#ff6b5c")

var _run_manager: RunManager
var _accepts_input: bool = false

@onready var _panel: Control = %Panel
@onready var _title: Label = %Title
@onready var _stats: Label = %Stats


func _ready() -> void:
	_panel.hide()
	_run_manager = RunManager.find_in(get_tree())
	if _run_manager != null:
		_run_manager.run_ended.connect(_on_run_ended)


func _unhandled_input(event: InputEvent) -> void:
	if _accepts_input and event.is_action_pressed("ui_accept"):
		_start_new_run()


func is_open() -> bool:
	return _panel.visible


func _on_run_ended(victory: bool) -> void:
	# `false` makes the timer wait while the game is paused, so a level-up
	# that is on screen gets finished first.
	await get_tree().create_timer(show_delay, false).timeout

	if victory:
		_title.text = "Victory"
		_title.add_theme_color_override("font_color", victory_color)
	else:
		_title.text = "You have fallen"
		_title.add_theme_color_override("font_color", defeat_color)
	_stats.text = _get_stats_text()
	_panel.show()
	get_tree().paused = true

	await get_tree().create_timer(input_delay).timeout
	_accepts_input = true


func _get_stats_text() -> String:
	var seconds: int = int(_run_manager.get_elapsed_time())
	var level: int = 1
	var experience: Experience = PlayerParts.find_experience(get_tree())
	if experience != null:
		level = experience.get_level()
	return "Time  %d:%02d\nLevel  %d\nEnemies defeated  %d" % [seconds / 60, seconds % 60, level, _run_manager.get_kills()]


func _start_new_run() -> void:
	_accepts_input = false
	get_tree().paused = false
	get_tree().reload_current_scene()
