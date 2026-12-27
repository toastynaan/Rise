class_name Destruction
extends RefCounted
## The one way attacks damage the level.
##
## An attack that should be able to break walls calls Destruction.blast().
## It does not need to know which walls exist.


## Breaks every breakable wall within `radius` of `origin` that `force` is
## strong enough for, and fells the trees there. Returns how many broke or
## fell.
static func blast(tree: SceneTree, origin: Vector3, radius: float, force: float) -> int:
	var broken: int = 0
	for node in tree.get_nodes_in_group(BreakableWall.WALL_GROUP):
		var wall: BreakableWall = node as BreakableWall
		if wall != null and wall.try_break(origin, radius, force):
			broken += 1
	var trees: ForestTrees = tree.get_first_node_in_group(ForestTrees.GROUP) as ForestTrees
	if trees != null:
		broken += trees.blast(origin, radius, force)
	return broken
