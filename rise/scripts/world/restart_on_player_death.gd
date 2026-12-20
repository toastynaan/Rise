class_name RestartOnPlayerDeath
extends Node
## Reloads the current scene shortly after the player dies.
##
## Add anywhere in a test scene. This is a stand-in until a run manager
## handles death and run flow.

@export var restart_delay: float = 1.5


func _ready() -> void:
	var health: HealthComponent = PlayerParts.find_health(get_tree())
	if health != null:
		health.died.connect(_on_player_died)


func _on_player_died() -> void:
	# `false` makes the timer wait while the game is paused. Reloading during
	# the level-up screen would leave the new scene frozen.
	await get_tree().create_timer(restart_delay, false).timeout
	get_tree().reload_current_scene()
