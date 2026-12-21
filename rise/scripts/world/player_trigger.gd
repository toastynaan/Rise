class_name PlayerTrigger
extends Area3D
## An area that reports when the player walks into it.
##
## Add as an Area3D with a CollisionShape3D. Set its collision mask to the
## "player" physics layer and its collision layer to nothing. Connect
## player_entered to whatever should happen.

signal player_entered

## If true, the trigger fires only the first time.
@export var one_shot: bool = true

var _has_fired: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if not body is PlayerController:
		return
	if one_shot and _has_fired:
		return
	_has_fired = true
	player_entered.emit()
