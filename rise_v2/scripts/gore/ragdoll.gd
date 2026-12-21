class_name Ragdoll
extends Node3D
## One physics ragdoll: seven rigid bodies held together by six joints.
##
## RagdollPool makes a fixed number of these when the level loads and
## reuses them. A ragdoll is parked (frozen, hidden, no collision) until
## activate() drops it where an enemy just died.
##
## A cut death passes the seams to open. Those joints are left unconnected,
## so the body falls apart there.
##
## Ragdoll parts are on the "ragdoll" physics layer and only collide with
## the world. They do not hit each other, the player or the swarm.

const _RAGDOLL_LAYER: int = 1 << 2
const _WORLD_MASK: int = 1
const _PART_MASS: float = 4.0
## Joints twist around their own X axis. This turns that axis to point up.
const _TWIST_UP: Basis = Basis(Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0))

## Seconds from activation until the ragdoll is parked again.
@export var lifetime: float = 4.0
## The parts shrink away over this many seconds at the end.
@export var fade_time: float = 0.5

## Seconds since activation.
var age: float = 0.0

var _active: bool = false
var _body_scale: float = 0.0
var _bodies: Array[RigidBody3D] = []
var _colliders: Array[CollisionShape3D] = []
var _meshes: Array[MeshInstance3D] = []
var _joints: Array[ConeTwistJoint3D] = []
var _material: StandardMaterial3D = StandardMaterial3D.new()


func _ready() -> void:
	_material.roughness = 0.85
	for part in MannequinSpec.PART_COUNT:
		_add_part(part)
	for seam in MannequinSpec.SEAM_COUNT:
		_add_joint()
	_park()


func _physics_process(delta: float) -> void:
	age += delta
	var time_left: float = lifetime - age
	if time_left <= 0.0:
		_park()
		return
	if time_left < fade_time:
		var size: Vector3 = Vector3.ONE * _body_scale * (time_left / fade_time)
		for mesh in _meshes:
			mesh.scale = size


func is_active() -> bool:
	return _active


## Drops the ragdoll where an enemy died. `cut_seams` lists the
## MannequinSpec.Seam values to leave open. Pass an empty list for a whole body.
func activate(death: DeathInfo, cut_seams: Array[int]) -> void:
	_active = true
	age = 0.0
	visible = true
	set_physics_process(true)
	_material.albedo_color = death.tint
	_resize(death.body_scale)
	var facing: Basis = Basis(Vector3.UP, death.yaw)
	var is_cut: bool = not cut_seams.is_empty()

	for part in MannequinSpec.PART_COUNT:
		var body: RigidBody3D = _bodies[part]
		var offset: Vector3 = MannequinSpec.PART_CENTERS[part] * death.body_scale
		body.global_transform = Transform3D(facing, death.position + facing * offset)
		body.reset_physics_interpolation()
		body.collision_layer = _RAGDOLL_LAYER
		body.collision_mask = _WORLD_MASK
		body.freeze = false
		body.linear_velocity = _get_part_velocity(part, death, is_cut)
		body.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0), randf_range(-6.0, 6.0))
		_meshes[part].scale = Vector3.ONE * death.body_scale

	for seam in MannequinSpec.SEAM_COUNT:
		var joint: ConeTwistJoint3D = _joints[seam]
		var anchor: Vector3 = MannequinSpec.SEAM_ANCHORS[seam] * death.body_scale
		joint.global_transform = Transform3D(facing * _TWIST_UP, death.position + facing * anchor)
		if seam in cut_seams:
			# A reused ragdoll may still be joined here from its last death.
			joint.node_a = NodePath()
			joint.node_b = NodePath()
			continue
		joint.node_a = joint.get_path_to(_bodies[MannequinSpec.SEAM_PARENTS[seam]])
		joint.node_b = joint.get_path_to(_bodies[MannequinSpec.SEAM_CHILDREN[seam]])


## Parts above a cut fly off. Parts below it mostly drop.
func _get_part_velocity(part: int, death: DeathInfo, is_cut: bool) -> Vector3:
	var scatter: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 1.0), randf_range(-1.0, 1.0))
	if not is_cut:
		return death.velocity * randf_range(0.8, 1.2) + scatter
	if SliceRules.is_above_cut(part, death.cut_height):
		return death.velocity + Vector3.UP * 2.5 + scatter * 1.5
	return death.velocity * 0.25 + scatter * 0.5


func _park() -> void:
	_active = false
	visible = false
	set_physics_process(false)
	for joint in _joints:
		joint.node_a = NodePath()
		joint.node_b = NodePath()
	for body in _bodies:
		body.freeze = true
		body.collision_layer = 0
		body.collision_mask = 0


## Physics bodies cannot be scaled, so a bigger enemy gets bigger shapes.
func _resize(body_scale: float) -> void:
	if is_equal_approx(body_scale, _body_scale):
		return
	_body_scale = body_scale
	for part in MannequinSpec.PART_COUNT:
		_colliders[part].shape = MannequinSpec.make_part_shape(part, body_scale)


func _add_part(part: int) -> void:
	var body: RigidBody3D = RigidBody3D.new()
	body.name = "Part%d" % part
	body.mass = _PART_MASS
	body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	body.angular_damp = 1.5
	add_child(body)

	var collider: CollisionShape3D = CollisionShape3D.new()
	body.add_child(collider)
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = MannequinSpec.make_part_mesh(part)
	mesh.material_override = _material
	body.add_child(mesh)

	_bodies.append(body)
	_colliders.append(collider)
	_meshes.append(mesh)


func _add_joint() -> void:
	var joint: ConeTwistJoint3D = ConeTwistJoint3D.new()
	joint.swing_span = deg_to_rad(55.0)
	joint.twist_span = deg_to_rad(35.0)
	add_child(joint)
	_joints.append(joint)
