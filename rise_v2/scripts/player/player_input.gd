class_name PlayerInput
extends Node
## Reads the player's gameplay input. No other gameplay script reads input
## actions. (The camera reads mouse look by itself.)
##
## Add as a child of Player, named "Input".
##
## A button press becomes a signal. PlayerController connects each signal
## to the node that handles it. Held input, such as the movement keys, is
## read with the getters.
##
## Set `enabled` to false to take control away from the player, for example
## on death. Movement then reads as zero and no press signal is sent.
##
## Input actions used: move_forward, move_back, move_left, move_right, jump,
## skill_primary, movement_skill, slide.

signal jump_pressed
signal skill_primary_pressed
signal skill_primary_released
signal movement_skill_pressed
signal slide_pressed
signal slide_released

var enabled: bool = true


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return

	if event.is_action_pressed("jump"):
		jump_pressed.emit()
	elif event.is_action_pressed("skill_primary"):
		skill_primary_pressed.emit()
	elif event.is_action_pressed("movement_skill"):
		movement_skill_pressed.emit()
	elif event.is_action_pressed("slide"):
		slide_pressed.emit()
	elif event.is_action_released("skill_primary"):
		skill_primary_released.emit()
	elif event.is_action_released("slide"):
		slide_released.emit()


func _notification(what: int) -> void:
	# A button let go while the game was paused never sent its release, so
	# a held skill would stay held. Send it now.
	if what != NOTIFICATION_UNPAUSED or not enabled:
		return
	if not Input.is_action_pressed("skill_primary"):
		skill_primary_released.emit()
	if not Input.is_action_pressed("slide"):
		slide_released.emit()


## The movement keys as a 2D vector. X is right and Y is back. The length is
## between 0 and 1.
func get_move_vector() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back")


## True while the jump key is down.
func is_jump_held() -> bool:
	return enabled and Input.is_action_pressed("jump")
