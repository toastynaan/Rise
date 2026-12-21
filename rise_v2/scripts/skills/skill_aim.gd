class_name SkillAim
extends RefCounted
## Finds the point on the ground the camera is looking at, for skills that
## are aimed with the camera.


## The aimed point, kept within `max_range` of the player.
static func get_ground_point(player: PlayerController, max_range: float) -> Vector3:
	var camera: Camera3D = player.get_viewport().get_camera_3d()
	var origin: Vector3 = player.global_position
	if camera == null:
		return origin
	var from: Vector3 = camera.global_position
	var forward: Vector3 = -camera.global_basis.z
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, from + forward * 60.0, 1)
	var result: Dictionary = player.get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = from + forward * 20.0
	if not result.is_empty():
		point = result["position"]

	var flat: Vector3 = point - origin
	flat.y = 0.0
	point = origin + flat.limit_length(max_range)
	var horde: HordeSim = HordeSim.find(player)
	if horde != null:
		point.y = horde.nav.height_at(point)
	return point
