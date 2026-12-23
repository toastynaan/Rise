class_name ArrowGuard
extends RefCounted
## Lets something on the player's side cut arrows out of the air.
##
## A node joins the group ArrowGuard.GROUP and has a function
##   try_cut_arrow(from: Vector3, direction: Vector3, length: float) -> float
## which returns how far the arrow flew before it was cut, or -1. The
## Archer asks clip() before its arrow lands.

const GROUP: StringName = &"arrow_guards"


## How far an arrow really flies. `length` when nothing cuts it.
static func clip(source: Node, from: Vector3, direction: Vector3, length: float) -> float:
	for guard in source.get_tree().get_nodes_in_group(GROUP):
		var cut_at: float = guard.call(&"try_cut_arrow", from, direction, length)
		if cut_at >= 0.0:
			return cut_at
	return length
