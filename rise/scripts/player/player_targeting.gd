class_name PlayerTargeting
extends Node3D
## Aim assist for the sword: finds the nearest enemy to attack.
##
## Add as a child of Player, named "Targeting".
##
## When a sword attack starts, PlayerController asks this node for a target.
## If an enemy is within lock_range and in sight, the player turns to it and
## steps toward it. Otherwise the attack goes where the player is steering.
##
## This node only finds the target and works out the step. It does not move
## or turn the player.

## Physics layers to look for targets on. Normally "enemy_hurtbox".
@export_flags_3d_physics var target_layers: int = 16
## Physics layers that block the lock. Normally just "world".
@export_flags_3d_physics var blocking_layers: int = 1
## Enemies farther than this are ignored, in meters.
@export var lock_range: float = 4.0
## How close to the target the step tries to end, in meters.
@export var preferred_distance: float = 1.4
## Top speed of the step toward a target, in m/s.
@export var max_closing_speed: float = 11.0
## Height above the player's feet where the line-of-sight check starts.
@export var sight_height: float = 1.0


## Returns the nearest enemy hurtbox in range and in sight, or null.
func find_target() -> Hurtbox:
	var area: SphereShape3D = SphereShape3D.new()
	area.radius = lock_range
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = area
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collision_mask = target_layers
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var nearest: Hurtbox = null
	var nearest_distance: float = INF
	for result: Dictionary in space.intersect_shape(query):
		var hurtbox: Hurtbox = result["collider"] as Hurtbox
		if hurtbox == null or not hurtbox.enabled or not _can_see(space, hurtbox):
			continue
		var distance: float = get_distance_to(hurtbox)
		if distance < nearest_distance:
			nearest = hurtbox
			nearest_distance = distance
	return nearest


## Flat distance from the player to a target, in meters.
func get_distance_to(target: Hurtbox) -> float:
	return _get_flat_offset(target).length()


## Flat direction from the player to a target.
func get_direction_to(target: Hurtbox) -> Vector3:
	return _get_flat_offset(target).normalized()


## The starting speed that carries the player to preferred_distance from the
## target, given how quickly the step slows down (friction, in m/s per second).
func get_closing_speed(target: Hurtbox, friction: float) -> float:
	var gap: float = maxf(get_distance_to(target) - preferred_distance, 0.0)
	return minf(sqrt(2.0 * friction * gap), max_closing_speed)


func _get_flat_offset(target: Hurtbox) -> Vector3:
	var offset: Vector3 = target.global_position - global_position
	offset.y = 0.0
	return offset


func _can_see(space: PhysicsDirectSpaceState3D, target: Hurtbox) -> bool:
	var from: Vector3 = global_position + Vector3.UP * sight_height
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, target.global_position, blocking_layers)
	return space.intersect_ray(ray).is_empty()
