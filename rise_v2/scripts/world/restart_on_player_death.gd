class_name RestartOnPlayerDeath
extends Node
## Reloads the level a moment after the player dies.
##
## Add anywhere in a sandbox level. A real floor has a RunDirector and an
## end-of-run screen instead.

@export var delay: float = 2.5


func _ready() -> void:
	GameEvents.player_died.connect(_on_player_died)


func _on_player_died() -> void:
	await get_tree().create_timer(delay).timeout
	GamePause.reset()
	get_tree().reload_current_scene()
