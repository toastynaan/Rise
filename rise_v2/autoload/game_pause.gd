extends Node
## Pauses the game for menus. Registered as the autoload "GamePause".
##
## Several screens can ask for a pause at once, for example a level-up
## while the status window is open. Each calls push() when it opens and
## pop() when it closes. The game runs again when the last one has closed.
##
## While paused the mouse is free. When the game resumes it is captured
## for the camera again.

var _depth: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func push() -> void:
	_depth += 1
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func pop() -> void:
	_depth = maxi(_depth - 1, 0)
	if _depth == 0:
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Starts a new run from floor 1.
func restart_level() -> void:
	Ascent.restart()


## Forgets every open pause. Call before reloading the level.
func reset() -> void:
	_depth = 0
	get_tree().paused = false
