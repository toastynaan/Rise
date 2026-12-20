class_name PlayerInput
extends Node
## Reads the player's gameplay input. No other gameplay script reads input
## actions. (The camera reads mouse look by itself.)
##
## Add as a child of Player, named "Input".
##
## A button press becomes a signal. PlayerController connects each signal to
## the node that handles it: Dodge, Jump, Combat or Ability. Held input, such
## as the movement keys, is read with the getters.
##
## Set `enabled` to false to take control away from the player, for example
## on death. Movement then reads as zero and no press signal is sent.
##
## Input actions used: move_forward, move_back, move_left, move_right,
## sprint, dodge, jump, attack_primary, ability_primary.

signal dodge_pressed
signal jump_pressed
signal attack_pressed
signal ability_pressed

var enabled: bool = true


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return

	if event.is_action_pressed("dodge"):
		dodge_pressed.emit()
	elif event.is_action_pressed("jump"):
		jump_pressed.emit()
	elif event.is_action_pressed("attack_primary"):
		attack_pressed.emit()
	elif event.is_action_pressed("ability_primary"):
		ability_pressed.emit()


## The movement keys as a 2D vector. X is right and Y is back. The length is
## between 0 and 1.
func get_move_vector() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


func is_sprint_held() -> bool:
	return enabled and Input.is_action_pressed("sprint")
