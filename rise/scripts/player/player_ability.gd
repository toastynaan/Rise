class_name PlayerAbility
extends Node3D
## The player's one active ability: the ground slam.
##
## Add as a child of Player, named "Ability":
##
##   Ability (Node3D)           <- this script
##   ├── MeleeAttacker (Node)   <- melee_attacker.gd, runs the slam's timing
##   ├── SlamHitbox (Area3D)    <- melee_hitbox.gd, a round area around the player
##   └── SlamVisual (Node3D)    <- feedback/ground_slam_visual.gd, looks only
##
## The slam is an area attack. It reuses the same attack pieces as the sword:
## `attack` holds its numbers, MeleeAttacker runs windup/active/recovery, and
## SlamHitbox decides who is in range. This script adds the cooldown.
##
## This script reads no input. PlayerController connects the ability button
## (PlayerInput.ability_pressed) to request().

signal activated

## The slam's damage, timing and knockback.
@export var attack: MeleeAttackStep
@export var cooldown: float = 6.0
## A press this long before the ability can start still triggers.
@export var input_buffer_time: float = 0.2

var _cooldown_left: float = 0.0
var _buffer_left: float = 0.0

@onready var _attacker: MeleeAttacker = $MeleeAttacker
@onready var _player: PlayerController = get_parent() as PlayerController


func _physics_process(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_buffer_left = maxf(_buffer_left - delta, 0.0)

	if _buffer_left > 0.0 and _cooldown_left <= 0.0 and _player.can_start_action():
		_activate()


## True while the slam is winding up, hitting or recovering.
func is_active() -> bool:
	return _attacker.is_attacking()


func get_cooldown_left() -> float:
	return _cooldown_left


## 1 right after use, falling to 0 when the ability is ready. For the HUD.
func get_cooldown_ratio() -> float:
	if cooldown <= 0.0:
		return 0.0
	return _cooldown_left / cooldown


## Asks for the ability. It starts as soon as it is allowed to.
func request() -> void:
	_buffer_left = input_buffer_time


## Stops the slam early. The cooldown is not refunded.
func cancel() -> void:
	_attacker.cancel()


func _activate() -> void:
	_buffer_left = 0.0
	_cooldown_left = cooldown
	_attacker.start(attack)
	activated.emit()
