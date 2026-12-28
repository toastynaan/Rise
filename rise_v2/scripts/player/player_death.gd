class_name PlayerDeath
extends Node
## Ends the player's control when their health reaches zero.
##
## Add as a child of Player, named "Death". It expects siblings named
## "Health", "Input" and "Abilities".
##
## It only announces the death (GameEvents.player_died). What happens next,
## such as restarting, is up to the level.

@onready var _health: HealthComponent = $"../Health"
@onready var _input: PlayerInput = $"../Input"
@onready var _abilities: AbilityLoadout = $"../Abilities"


func _ready() -> void:
	_health.died.connect(_on_died)


func _on_died() -> void:
	_input.enabled = false
	# The game runs on for a moment while he falls. His abilities do not.
	_abilities.process_mode = Node.PROCESS_MODE_DISABLED
	GameEvents.player_died.emit()
