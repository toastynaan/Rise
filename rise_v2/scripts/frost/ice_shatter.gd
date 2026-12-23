class_name IceShatter
extends Node3D
## Statues that break. A Frozen enemy that dies falls apart into frozen
## limbs and lumps of ice, some with flesh in them. The lumps are real
## physics bodies: they bounce, roll and can be kicked by the player.
##
##   IceShatter.show_death(gore, death)             called by DeathDirector
##   IceShatter.break_ice(self, place, size, 0.5)   Brittle ice bursts off
##   IceShatter.throw(self, place, 5, velocity)     lumps from anything else
##
## One pool for the level, drawn in one batch. The oldest lump is used again
## when the pool is empty. Visual only.

const _GROUP: String = "ice_shatter"
const _LUMPS: int = 90
const _LIFETIME: float = 5.0
const _SHRINK_TIME: float = 0.5
## Lumps come in these sizes, in meters. Physics bodies cannot be scaled.
const _SIZES: Array[float] = [0.16, 0.22, 0.3, 0.42]
const _LUMPS_PER_SECOND: float = 110.0
const _MOST_AT_ONCE: float = 60.0
const _LUMPS_PER_BODY: int = 5
const _FLESH_CHANCE: float = 0.35
const _MAX_SPEED: float = 11.0
const _FAR: float = 30.0
const _LAYER: int = 1 << 3
## The level, other lumps and rubble, and the player, who kicks them.
const _MASK: int = 1 | 1 << 1 | 1 << 3
const _STATUE_TINT: Color = Color(0.45, 0.68, 0.8)

var _bodies: Array[RigidBody3D] = []
var _ages: PackedFloat32Array = PackedFloat32Array()
var _tints: PackedColorArray = PackedColorArray()
var _batch: MultiMesh
var _next: int = 0
var _allowance: float = _MOST_AT_ONCE


## Shows the death of an iced enemy. Returns true if nothing else has to be
## shown. A heavy body keeps its ragdoll.
static func show_death(gore: DeathDirector, death: DeathInfo) -> bool:
	var pool: IceShatter = _find(gore)
	var chest: Vector3 = death.position + Vector3.UP * 0.9 * death.body_scale
	var throw_speed: Vector3 = death.velocity.limit_length(_MAX_SPEED)
	FrostFx.chips(gore, chest)
	Sfx.play(&"impact", -9.0)
	var is_heavy: bool = death.type != null and death.type.is_heavy
	pool._throw(chest, _LUMPS_PER_BODY * (2 if is_heavy else 1), throw_speed, 0.45 * death.body_scale, _FLESH_CHANCE)
	death.tint = death.tint.lerp(_STATUE_TINT, 0.5)
	if is_heavy:
		return false
	gore.bursts.fire(chest, throw_speed * 0.5, death.body_scale * 0.6)
	gore.splats.add(death.position, randf_range(0.4, 0.8) * death.body_scale)
	Sfx.play(&"kill", -12.0)
	_throw_limbs(gore, death, throw_speed)
	return true


## Ice bursts off a body that lives on. `strength` from 0 to 1.
static func break_ice(source: Node, place: Vector3, size: float, strength: float) -> void:
	var chest: Vector3 = place + Vector3.UP * size
	_find(source)._throw(chest, 6 + roundi(strength * 10.0), Vector3.UP * 3.0, 0.6 * size, 0.0)
	FrostFx.burst(source, place, (1.2 + strength * 1.6) * size)
	FrostFx.chips(source, chest)
	if strength > 0.4:
		FrostFx.glint(source, chest, 5.0 * size)
		GameEvents.camera_shake_requested.emit(0.12 + strength * 0.2)
	Sfx.play(&"impact", -4.0)


static func throw(source: Node, place: Vector3, count: int, velocity: Vector3, spread: float = 0.4) -> void:
	_find(source)._throw(place, count, velocity, spread, 0.0)


## The frozen limbs fly as cheap pieces, still covered in ice.
static func _throw_limbs(gore: DeathDirector, death: DeathInfo, throw_speed: Vector3) -> void:
	var pieces: Array[GibSim.Piece] = [GibSim.Piece.HEAD, GibSim.Piece.ARM, GibSim.Piece.LEG, GibSim.Piece.LEG]
	var parts: Array[int] = [MannequinSpec.Part.HEAD, MannequinSpec.Part.ARM_LEFT, MannequinSpec.Part.LEG_LEFT, MannequinSpec.Part.LEG_RIGHT]
	if randf() < 0.4:
		pieces[1] = GibSim.Piece.UPPER
	for n in pieces.size():
		if death.missing & (1 << parts[n]) == 0 and gore.gibs.has_room(1):
			gore.gibs.add(pieces[n], death, throw_speed * randf_range(0.4, 0.9) + Vector3(randf_range(-2.5, 2.5), randf_range(1.0, 4.5), randf_range(-2.5, 2.5)))


static func _find(source: Node) -> IceShatter:
	var pool: IceShatter = source.get_tree().get_first_node_in_group(_GROUP) as IceShatter
	if pool == null:
		pool = IceShatter.new()
		Level.of(source).add_child(pool)
	return pool


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	_ages.resize(_LUMPS)
	_ages.fill(_LIFETIME)
	_tints.resize(_LUMPS)
	for n in _LUMPS:
		_bodies.append(_make_body(_SIZES[n % _SIZES.size()]))
	_batch = PooledBatch.add_to(self, FrostLook.get_chunk(), FrostLook.ice(), _LUMPS, false)


func _physics_process(delta: float) -> void:
	_allowance = minf(_allowance + _LUMPS_PER_SECOND * delta, _MOST_AT_ONCE)
	for n in _LUMPS:
		if _ages[n] >= _LIFETIME:
			continue
		_ages[n] += delta
		if _ages[n] >= _LIFETIME:
			_park(_bodies[n])


func _process(_delta: float) -> void:
	var shown: int = 0
	for n in _LUMPS:
		if _ages[n] >= _LIFETIME:
			continue
		var size: float = _SIZES[n % _SIZES.size()] * 1.25 * clampf((_LIFETIME - _ages[n]) / _SHRINK_TIME, 0.05, 1.0)
		var place: Transform3D = _bodies[n].get_global_transform_interpolated()
		_batch.set_instance_transform(shown, Transform3D(place.basis.scaled_local(Vector3(size, size * 0.8, size * 1.2)), place.origin))
		_batch.set_instance_color(shown, _tints[n])
		_batch.set_instance_custom_data(shown, Color(n * 0.077, 0.0, 0.0, 0.0))
		shown += 1
	_batch.visible_instance_count = shown


func _throw(place: Vector3, count: int, velocity: Vector3, spread: float, flesh: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(place) > _FAR:
		return
	for n in count:
		if _allowance < 1.0:
			return
		_allowance -= 1.0
		var away: Vector3 = Vector3(randf_range(-1.0, 1.0), randf_range(-0.7, 0.7), randf_range(-1.0, 1.0))
		var body: RigidBody3D = _bodies[_next]
		_ages[_next] = randf_range(0.0, 0.8)
		_tints[_next] = FrostLook.FLESH_TINT if randf() < flesh else FrostLook.TINT
		_next = (_next + 1) % _LUMPS
		body.freeze = false
		body.collision_layer = _LAYER
		body.collision_mask = _MASK
		body.global_transform = Transform3D(Basis.from_euler(away * PI), place + away * spread)
		body.reset_physics_interpolation()
		body.linear_velocity = velocity * randf_range(0.5, 1.0) + Vector3(away.x * 3.5, randf_range(1.0, 4.5), away.z * 3.5)
		body.angular_velocity = away * 12.0


func _make_body(size: float) -> RigidBody3D:
	var body: RigidBody3D = RigidBody3D.new()
	body.mass = 2.0
	body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = 0.25
	body.physics_material_override.bounce = 0.25
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(size, size * 0.8, size * 1.2)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	body.add_child(collider)
	add_child(body)
	_park(body)
	return body


func _park(body: RigidBody3D) -> void:
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
