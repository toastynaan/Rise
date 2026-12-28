class_name Destruction
extends RefCounted
## The one way attacks damage the level.
##
## An attack that should be able to break walls calls Destruction.blast().
## It does not need to know which walls exist.
##
## Anything can be broken that is in the group BreakableWall.WALL_GROUP and
## has the function try_break(origin, radius, force) -> bool. How hard things
## are: a touch for fences, 9 for trees, 13 to set a boulder rolling, 14 for
## ruins, 24 for great rocks and 40 for the rock around the rooms.


## Breaks everything breakable within `radius` of `origin` that `force` is
## strong enough for, and fells the trees there. Returns how many broke or
## fell.
static func blast(tree: SceneTree, origin: Vector3, radius: float, force: float) -> int:
	var broken: int = 0
	for node in tree.get_nodes_in_group(BreakableWall.WALL_GROUP):
		if node.has_method(&"try_break") and node.call(&"try_break", origin, radius, force):
			broken += 1
	var trees: ForestTrees = tree.get_first_node_in_group(ForestTrees.GROUP) as ForestTrees
	if trees != null:
		broken += trees.blast(origin, radius, force)
	return broken
