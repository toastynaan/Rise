class_name Level
extends RefCounted
## Finds the level a node is in.
##
## Things made at run time (cutting waves, blast rings, wall chunks) are
## added to the level, not to whoever made them, so they do not move with
## the player. Use Level.of(self) to get the node to add them to.


## The top node of the scene that `node` belongs to.
static func of(node: Node) -> Node:
	var root: Node = node.get_tree().root
	var current: Node = node
	while current.get_parent() != null and current.get_parent() != root:
		current = current.get_parent()
	return current
