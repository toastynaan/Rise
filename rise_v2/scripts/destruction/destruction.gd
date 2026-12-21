class_name Destruction
extends RefCounted
## The one way attacks damage the level.
##
## An attack that should be able to break walls calls Destruction.blast().
## It does not need to know which walls exist.


## Breaks every breakable wall within `radius` of `origin` that `force` is
## strong enough for. Returns how many walls broke.
static func blast(tree: SceneTree, origin: Vector3, radius: float, force: float) -> int:
	var broken: int = 0
	for node in tree.get_nodes_in_group(BreakableWall.WALL_GROUP):
		var wall: BreakableWall = node as BreakableWall
		if wall != null and wall.try_break(origin, radius, force):
			broken += 1
	return broken
