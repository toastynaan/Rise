class_name MeleeHitbox
extends Area3D
## The volume an attack can hit.
##
## Add as an Area3D with one CollisionShape3D child. It is an Area3D only so
## the shape can be seen and edited in the editor. Its own collision layers,
## mask and monitoring are all off.
##
## Whoever owns the attack asks this node for targets on every physics tick
## while the attack is active. Each call checks the shape directly against
## the physics world, so the result does not depend on visuals or on signal
## timing.
##
## Two ways to ask:
## - find_new_targets(): for swings. A target is returned once per swing.
## - find_targets(): every target in the shape right now. The caller decides
##   how often each one may be hit (the orbiting blades do this).
##
## A target behind world geometry is never returned (line-of-sight check).

## Physics layers to look for hurtboxes on, such as "enemy_hurtbox".
@export_flags_3d_physics var target_layers: int = 0
## Physics layers that block the attack. Normally just "world".
@export_flags_3d_physics var blocking_layers: int = 1
## The character the attack comes from. The line-of-sight check starts at
## this node. Leave empty to use the root of the scene this hitbox is in.
@export var sight_origin: Node3D
## Height above sight_origin where the line-of-sight check starts.
@export var sight_height: float = 1.0
## Scales the hit shape outward from this node. Upgrades change this. The
## shape drawn in the editor stays at its normal size.
@export var reach_multiplier: float = 1.0

var _already_hit: Array[Hurtbox] = []

@onready var _shape_node: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	if sight_origin == null:
		sight_origin = owner as Node3D


## Call at the start of each swing so targets can be hit again.
func start_swing() -> void:
	_already_hit.clear()


## Returns the hurtboxes inside the shape that this swing has not hit yet.
func find_new_targets() -> Array[Hurtbox]:
	var new_targets: Array[Hurtbox] = []
	for hurtbox: Hurtbox in find_targets():
		if not _already_hit.has(hurtbox):
			_already_hit.append(hurtbox)
			new_targets.append(hurtbox)
	return new_targets


## Returns every hurtbox inside the shape that the attack can reach.
func find_targets() -> Array[Hurtbox]:
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _shape_node.shape
	var reach: Transform3D = Transform3D(Basis.from_scale(Vector3.ONE * reach_multiplier), Vector3.ZERO)
	query.transform = global_transform * reach * _shape_node.transform
	query.collision_mask = target_layers
	query.collide_with_areas = true
	query.collide_with_bodies = false

	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var targets: Array[Hurtbox] = []
	for result: Dictionary in space.intersect_shape(query):
		var hurtbox: Hurtbox = result["collider"] as Hurtbox
		if hurtbox != null and hurtbox.enabled and _has_line_of_sight(space, hurtbox):
			targets.append(hurtbox)
	return targets


## False when world geometry sits between the attacker and the target.
func _has_line_of_sight(space: PhysicsDirectSpaceState3D, hurtbox: Hurtbox) -> bool:
	var from: Vector3 = sight_origin.global_position + Vector3.UP * sight_height
	var to: Vector3 = hurtbox.global_position
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to, blocking_layers)
	return space.intersect_ray(ray).is_empty()
