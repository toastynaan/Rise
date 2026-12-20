class_name PlayerCombat
extends Node
## The player's manual sword combo.
##
## Add as a child of Player, named "Combat", with a MeleeAttacker child:
##
##   Combat (Node)             <- this script
##   └── MeleeAttacker (Node)  <- melee_attacker.gd, runs each attack's timing
##
## This script decides WHICH combo step comes next and WHEN it may start.
## MeleeAttacker runs the step. PlayerController handles the movement side
## (facing and the forward lunge) by listening to attack_started.
##
## This script reads no input. PlayerController connects the attack button
## (PlayerInput.attack_pressed) to request_attack().

signal attack_started(step: MeleeAttackStep, step_index: int)

@export var weapon: WeaponDefinition
## An attack pressed this long before it can start still triggers. This is
## what lets the player queue the next combo step during the current one.
@export var input_buffer_time: float = 0.25

var _next_step_index: int = 0
var _buffer_left: float = 0.0
var _chain_time_left: float = 0.0

@onready var _attacker: MeleeAttacker = $MeleeAttacker
@onready var _player: PlayerController = get_parent() as PlayerController


func _ready() -> void:
	_attacker.attack_finished.connect(_on_attack_finished)


func _physics_process(delta: float) -> void:
	_buffer_left = maxf(_buffer_left - delta, 0.0)
	_update_chain_window(delta)

	if _buffer_left > 0.0 and _can_start_attack():
		_start_next_step()


func is_attacking() -> bool:
	return _attacker.is_attacking()


## Index of the combo step the next attack will use. 0 is the first step.
func get_next_step_index() -> int:
	return _next_step_index


## Asks for an attack. It starts as soon as it is allowed to.
func request_attack() -> void:
	_buffer_left = input_buffer_time


## Stops the current attack and restarts the combo from the first step.
func cancel_attack() -> void:
	_attacker.cancel()
	_next_step_index = 0
	_chain_time_left = 0.0


func _can_start_attack() -> bool:
	return _player.can_start_action()


func _start_next_step() -> void:
	_buffer_left = 0.0
	var step_index: int = _next_step_index
	var step: MeleeAttackStep = weapon.combo_steps[step_index]
	_next_step_index = (step_index + 1) % weapon.combo_steps.size()

	attack_started.emit(step, step_index)
	_attacker.start(step)


## After an attack ends, the combo stays alive for a short time. If no new
## attack starts in that time, the combo goes back to the first step.
func _update_chain_window(delta: float) -> void:
	if _attacker.is_attacking() or _next_step_index == 0:
		return

	_chain_time_left -= delta
	if _chain_time_left <= 0.0:
		_next_step_index = 0


func _on_attack_finished() -> void:
	_chain_time_left = weapon.chain_window
