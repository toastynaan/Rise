class_name ClearView
extends RefCounted
## Tells how much room a place leaves to the camera's view of the player.
## Big effects use it to shrink or fade when they get in the way.
##
##   var room: float = ClearView.get_room(self, place, 0.8, 2.2)


## 0 within `near` meters of the line from the camera to the player, 1
## from `far` meters on.
static func get_room(node: Node, place: Vector3, near: float, far: float) -> float:
	var camera: Camera3D = node.get_viewport().get_camera_3d()
	var player: PlayerController = PlayerController.find(node)
	if camera == null or player == null:
		return 1.0
	var head: Vector3 = player.global_position + Vector3.UP
	var nearest: Vector3 = Geometry3D.get_closest_point_to_segment(place, camera.global_position, head)
	return smoothstep(near, far, nearest.distance_to(place))
