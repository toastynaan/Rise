class_name EnemyNavigator
extends NavigationAgent3D
## Finds an enemy's way around walls.
##
## Add as a child of the enemy root, named "Navigator".
##
## The AI asks get_direction_to(goal) every physics tick and walks that way.
## In a level with a navigation mesh, the direction follows a path around
## obstacles. In a level without one, such as the graybox test arena, it
## points straight at the goal.

## A new path is worked out only when the goal has moved this far, in
## meters. This saves work when many enemies chase a moving player.
@export var repath_distance: float = 0.75

@onready var _body: Node3D = get_parent() as Node3D


## The flat direction to walk in to reach `goal`.
func get_direction_to(goal: Vector3) -> Vector3:
	if target_position.distance_to(goal) > repath_distance:
		target_position = goal

	var direction: Vector3 = _get_flat_offset(get_next_path_position())
	if direction.length() < 0.05:
		# No path here. Head straight for the goal.
		direction = _get_flat_offset(goal)
	return direction.normalized()


func _get_flat_offset(point: Vector3) -> Vector3:
	var offset: Vector3 = point - _body.global_position
	offset.y = 0.0
	return offset
