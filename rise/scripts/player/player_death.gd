class_name PlayerDeath
extends Node
## What happens to the player when health reaches 0.
##
## Add as a child of Player, named "Death". It uses these siblings: Health,
## Input, Combat, Ability, Hurtbox and AutoWeapons.
##
## On death the player loses control: no movement, no new actions, no
## automatic weapons and no more hits taken. The body stays where it is.
##
## Restarting the run is a separate job. See world/restart_on_player_death.gd.
## There is no death animation yet.

@onready var _health: HealthComponent = $"../Health"
@onready var _input: PlayerInput = $"../Input"
@onready var _combat: PlayerCombat = $"../Combat"
@onready var _ability: PlayerAbility = $"../Ability"
@onready var _hurtbox: Hurtbox = $"../Hurtbox"
@onready var _auto_weapons: Node3D = $"../AutoWeapons"


func _ready() -> void:
	_health.died.connect(_on_died)


func _on_died() -> void:
	_input.enabled = false
	_combat.cancel_attack()
	_ability.cancel()
	_hurtbox.enabled = false
	# Stops and hides every automatic weapon.
	_auto_weapons.process_mode = Node.PROCESS_MODE_DISABLED
	_auto_weapons.hide()
