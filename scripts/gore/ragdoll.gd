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
## Ragdoll parts are on the "ragdoll" physics layer. They collide with the
## world and with wall chunks, and the player kicks them aside. They do not
## hit each other or the swarm. A blast throws them again: see push().
##
## It takes the shape of whoever died, from their BodyKind.
##
## Limbs the enemy had already lost are left out. A red stump shows at
## every open joint, and a body that has been cut leaves a trail of blood. A body
## that was pierced has a burnt hole in its chest, and its edge cools.

const _RAGDOLL_LAYER: int = 1 << 2
const _WORLD_MASK: int = 1 | 1 << 1 | 1 << 3
const _BLOOD: Color = Color(0.4, 0.008, 0.016)
## Seconds between two drops of a cut body's trail, and how long it bleeds.
const _TRAIL_GAP: float = 0.09
const _TRAIL_TIME: float = 1.6
## A cut body starts a pool of blood at this age, in seconds.
const _POOL_AGE: float = 1.3
## How much blood is on the skin of the dead, from 0 to 1.
const _BLOODY: float = 0.35
## How much the edge of a hole glows at first and in the end, and the seconds between.
const _HOLE_HOT: float = 1.6
const _HOLE_COLD: float = 0.12
const _HOLE_COOLS: float = 4.0
const _PART_MASS: float = 4.0
## Joints twist around their own X axis. This turns that axis to point up.
const _TWIST_UP: Basis = Basis(Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0))

## Seconds from activation until the ragdoll is parked again.
@export var lifetime: float = 9.0
## The parts shrink away over this many seconds at the end.
@export var fade_time: float = 0.5

## Seconds since activation.
var age: float = 0.0

var _active: bool = false
var _body_scale: float = 0.0
var _kind: BodyKind
var _bodies: Array[RigidBody3D] = []
var _colliders: Array[CollisionShape3D] = []
var _meshes: Array[MeshInstance3D] = []
var _joints: Array[ConeTwistJoint3D] = []
## Two stumps per seam: one on each side of it.
var _stumps: Array[MeshInstance3D] = []
var _is_cut: bool = false
var _trail_wait: float = 0.0
var _gore: DeathDirector
## What the mannequin is painted with, and other bodies, by BodyKind.
var _material: StandardMaterial3D = StandardMaterial3D.new()
var _painted: Dictionary = {}
## The same for bodies with a hole in the chest.
var _pierced: Dictionary = {}
## The paint whose hole still glows, or null.
var _hot_paint: ShaderMaterial


func _ready() -> void:
	_material.roughness = 0.85
	for part in MannequinSpec.PART_COUNT:
		_add_part(part)
	for seam in MannequinSpec.SEAM_COUNT:
		_add_joint()
		_add_stump(MannequinSpec.SEAM_PARENTS[seam], seam)
		_add_stump(MannequinSpec.SEAM_CHILDREN[seam], seam)
	_park()


func _physics_process(delta: float) -> void:
	age += delta
	var time_left: float = lifetime - age
	if time_left <= 0.0:
		_park()
		return
	if _is_cut and age - delta < _POOL_AGE and age >= _POOL_AGE and _gore != null:
		_gore.leave_pool(_bodies[MannequinSpec.Part.PELVIS].global_position, _body_scale, _kind.blood)
	if _is_cut and age < _TRAIL_TIME:
		_leave_trail(delta)
	if _hot_paint != null:
		_hot_paint.set_shader_parameter("hole_heat", lerpf(_HOLE_COLD, _HOLE_HOT, pow(maxf(1.0 - age / _HOLE_COOLS, 0.0), 2.0)))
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
	_is_cut = not cut_seams.is_empty() or death.missing != 0
	_take_shape(BodyKind.of(death.type), death.body_scale)
	_paint(death.tint, death.get_bore_turn())
	var facing: Basis = Basis(Vector3.UP, death.yaw)
	var is_cut: bool = not cut_seams.is_empty()

	for part in MannequinSpec.PART_COUNT:
		var body: RigidBody3D = _bodies[part]
		var offset: Vector3 = _kind.get_center(part) * death.body_scale
		body.global_transform = Transform3D(facing, death.position + facing * offset)
		body.reset_physics_interpolation()
		body.collision_layer = _RAGDOLL_LAYER
		body.collision_mask = _WORLD_MASK
		body.freeze = false
		body.linear_velocity = _get_part_velocity(part, death, is_cut)
		body.angular_velocity = Vector3(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0), randf_range(-6.0, 6.0))
		_meshes[part].scale = Vector3.ONE * death.body_scale
		var is_missing: bool = death.missing & (1 << part) != 0
		body.visible = not is_missing
		if is_missing:
			body.freeze = true
			body.collision_layer = 0
			body.collision_mask = 0

	for seam in MannequinSpec.SEAM_COUNT:
		var joint: ConeTwistJoint3D = _joints[seam]
		var anchor: Vector3 = _kind.get_anchor(seam) * death.body_scale
		joint.global_transform = Transform3D(facing * _TWIST_UP, death.position + facing * anchor)
		var is_open: bool = seam in cut_seams or death.missing & (1 << MannequinSpec.SEAM_CHILDREN[seam]) != 0
		for side in 2:
			_stumps[seam * 2 + side].visible = is_open
			_stumps[seam * 2 + side].scale = Vector3.ONE * death.body_scale
			_stumps[seam * 2 + side].position = (_kind.get_anchor(seam) - _kind.get_center(_get_seam_part(seam, side))) * death.body_scale
		if is_open:
			# A reused ragdoll may still be joined here from its last death.
			joint.node_a = NodePath()
			joint.node_b = NodePath()
			continue
		joint.node_a = joint.get_path_to(_bodies[MannequinSpec.SEAM_PARENTS[seam]])
		joint.node_b = joint.get_path_to(_bodies[MannequinSpec.SEAM_CHILDREN[seam]])


## Moves the whole body along without letting it turn. Call every tick.
func carry(velocity: Vector3) -> void:
	for body in _bodies:
		if not body.freeze:
			body.linear_velocity = velocity
			body.angular_velocity = Vector3.ZERO


## Holds the chest at `place` while the rest hangs from it. Call every tick.
func hold_chest(place: Vector3) -> void:
	var chest: RigidBody3D = _bodies[MannequinSpec.Part.CHEST]
	chest.freeze = true
	chest.collision_layer = 0
	chest.collision_mask = 0
	chest.global_position = place


## Throws the body away from a blast.
func push(center: Vector3, radius: float, force: float, lift: float) -> void:
	for body in _bodies:
		var away: Vector3 = body.global_position - center
		if body.freeze or away.length() > radius:
			continue
		away.y = 0.0
		body.linear_velocity += (away.normalized() + Vector3.UP * lift) * force * randf_range(0.6, 1.0)
	# Stay a while longer: someone has just looked at it.
	age = minf(age, lifetime * 0.5)


func _get_seam_part(seam: int, side: int) -> int:
	if side == 0:
		return MannequinSpec.SEAM_PARENTS[seam]
	return MannequinSpec.SEAM_CHILDREN[seam]


func _leave_trail(delta: float) -> void:
	_trail_wait -= delta
	if _trail_wait > 0.0:
		return
	_trail_wait = _TRAIL_GAP
	if _gore == null:
		_gore = DeathDirector.find(self)
	var part: RigidBody3D = _bodies[randi() % _bodies.size()]
	if _gore != null and not part.freeze and part.linear_velocity.length() > 1.0:
		_gore.drip(part.global_position, _body_scale, _kind.blood)


## Parts above a cut fly off. Parts below it mostly drop.
func _get_part_velocity(part: int, death: DeathInfo, is_cut: bool) -> Vector3:
	var scatter: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(0.0, 1.0), randf_range(-1.0, 1.0))
	if not is_cut:
		return death.velocity * randf_range(0.8, 1.2) + scatter
	if SliceRules.is_above_cut(part, death.cut_height, _kind):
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
func _take_shape(kind: BodyKind, body_scale: float) -> void:
	if kind == _kind and is_equal_approx(body_scale, _body_scale):
		return
	var is_new_kind: bool = kind != _kind
	_kind = kind
	_body_scale = body_scale
	for part in MannequinSpec.PART_COUNT:
		_colliders[part].shape = kind.make_shape(part, body_scale)
		if is_new_kind:
			_meshes[part].mesh = MannequinMesh.build([part], kind.get_center(part), kind)


## `hole` is DeathInfo.get_bore_turn(): 0 for a body without one.
func _paint(tint: Color, hole: float) -> void:
	var material: Material = _material
	_hot_paint = null
	if _kind.is_plain():
		_material.albedo_color = tint.lerp(_BLOOD, 0.1)
	else:
		var paints: Dictionary = _pierced if hole > 0.0 else _painted
		if not paints.has(_kind):
			paints[_kind] = _kind.make_material(hole > 0.0)
			paints[_kind].set_shader_parameter("use_single_tint", true)
			paints[_kind].set_shader_parameter("single_blood", _BLOODY)
		material = paints[_kind]
		material.set_shader_parameter("single_tint", tint)
		if hole > 0.0:
			_hot_paint = material
			_hot_paint.set_shader_parameter("single_hole", hole)
	for mesh in _meshes:
		mesh.material_override = material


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
	body.add_child(mesh)

	_bodies.append(body)
	_colliders.append(collider)
	_meshes.append(mesh)


func _add_stump(part: int, seam: int) -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.068
	ball.height = 0.136
	ball.radial_segments = 8
	ball.rings = 4
	if seam == MannequinSpec.Seam.WAIST:
		ball.radius = 0.13
		ball.height = 0.14
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = _BLOOD
	material.roughness = 0.2
	ball.material = material
	var stump: MeshInstance3D = MeshInstance3D.new()
	stump.mesh = ball
	stump.visible = false
	_bodies[part].add_child(stump)
	_stumps.append(stump)


func _add_joint() -> void:
	var joint: ConeTwistJoint3D = ConeTwistJoint3D.new()
	joint.swing_span = deg_to_rad(55.0)
	joint.twist_span = deg_to_rad(35.0)
	add_child(joint)
	_joints.append(joint)
