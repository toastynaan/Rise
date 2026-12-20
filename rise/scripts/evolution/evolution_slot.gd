class_name EvolutionSlot
extends Node3D
## A place on the character where an evolution piece can be attached, such
## as the shoulders or the weapon.
##
## Put one of these under the player's VisualRoot at the right spot and set
## `slot_name`. EvolutionComponent finds every slot by itself.
##
## A slot shows one piece at a time. Looks only: it must have no collision.

## Example: "shoulders". EvolutionDefinition.slot refers to this name.
@export var slot_name: StringName
## Seconds a new piece takes to grow in.
@export var appear_time: float = 0.4

var _piece: Node3D


## Replaces whatever the slot shows with a new piece.
func show_piece(piece_scene: PackedScene) -> void:
	clear()
	_piece = piece_scene.instantiate() as Node3D
	add_child(_piece)

	_piece.scale = Vector3.ONE * 0.01
	var tween: Tween = _piece.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(_piece, "scale", Vector3.ONE, appear_time)


func clear() -> void:
	if _piece != null:
		_piece.queue_free()
		_piece = null


func has_piece() -> bool:
	return _piece != null
