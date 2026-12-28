class_name MoveShapes
extends Node3D
## What the signs of the moves look like. Small and short, so that they
## never hide the ground or the swarm. Visual only.
##
## Made by MoveSigns, as its child. That is a plain Node, so what is shown
## here stays where it happened while the player runs on. Every shape has a
## few copies that are used in turn. What flies is made in MoveParticles.

const _COPIES: int = 3
const _RING_SHADER: Shader = preload("res://shaders/force_ring.gdshader")
const _DUST: Color = Color(0.62, 0.56, 0.46)
const _BONE: Color = Color(0.93, 0.89, 0.78)
const _RING_REACH: float = 2.6
const _RING_TIME: float = 0.45
## The ring travels along with this share of the player's speed. Without it
## a fast player never sees it.
const _RING_DRIFT: float = 0.45
## How fast the dust of the ring and of the puff on a wall runs, in m/s.
const _RING_DUST_SPEED: float = 7.6
const _PUFF_SPEED: float = 3.0
const _KICK_REACH: float = 1.0
const _KICK_TIME: float = 0.3
## Half the width and half the length of a streak, in meters.
const _STREAK_SIZE: Vector2 = Vector2(0.08, 2.1)
## How far to each side of the feet a streak runs, in meters.
const _STREAK_SIDE: float = 0.32
const _STREAK_TIME: float = 0.4
const _STAR_SIZE: float = 0.6
const _STAR_TIME: float = 0.22

var _rings: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []
var _stars: Array[MeshInstance3D] = []
var _ring_dust: Array[GPUParticles3D] = []
var _puffs: Array[GPUParticles3D] = []
var _fans: Array[GPUParticles3D] = []
var _bones: Array[GPUParticles3D] = []
var _chips: Array[GPUParticles3D] = []
var _fires: Array[GPUParticles3D] = []
var _tweens: Dictionary[Node3D, Tween] = {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	var star: ArrayMesh = MoveParticles.make_flat_shape(4, 0.2)
	var streak: ArrayMesh = MoveParticles.make_flat_shape(2, 1.0)
	for n in _COPIES:
		_rings.append(_add_visual(plane, _make_ring_material()))
		_stars.append(_add_visual(star, MoveParticles.make_flat_material(_BONE)))
		_ring_dust.append(_add_emitter(MoveParticles.make_ring_dust(_RING_DUST_SPEED, 28)))
		_puffs.append(_add_emitter(MoveParticles.make_ring_dust(_PUFF_SPEED, 12)))
		_fans.append(_add_emitter(MoveParticles.make_fan()))
		_bones.append(_add_emitter(MoveParticles.make_bones()))
		_chips.append(_add_emitter(MoveParticles.make_chips()))
		_fires.append(_add_emitter(MoveParticles.make_fire()))
	for n in _COPIES * 2:
		_streaks.append(_add_visual(streak, MoveParticles.make_flat_material(_DUST)))


## Clean landing: a ring of dust that runs outward along the ground.
func show_ring(place: Vector3, speed: Vector3) -> void:
	var ground: Basis = GroundTilt.get_basis(self, place)
	var drift: Vector3 = ground * speed * _RING_DRIFT * _RING_TIME
	_drift(_show_wave(place, ground, _RING_REACH, _RING_TIME), drift)
	_drift(_fire(_ring_dust, place + Vector3.UP * 0.1, ground), drift)


## Slide hop: a low fan of dust kicked out behind the feet.
func show_fan(place: Vector3, way: Vector3) -> void:
	_fire(_fans, place + Vector3.UP * 0.1, GroundTilt.get_basis(self, place) * _face(way))


## Dash into a slide: two streaks along the ground, one for each foot.
func show_streaks(place: Vector3, way: Vector3) -> void:
	var ground: Basis = GroundTilt.get_basis(self, place) * _face(way)
	for side: float in [-_STREAK_SIDE, _STREAK_SIDE]:
		var from: Vector3 = place + ground * Vector3(side, 0.06, 0.0)
		_show_streak(from, ground)


## Head hop: bits of bone and a flat star where the shoe came down.
func show_bones(place: Vector3) -> void:
	_fire(_bones, place, Basis.IDENTITY)
	var star: Node3D = _take(_stars)
	star.global_transform = Transform3D(_face_camera(), place)
	star.scale = Vector3.ONE * _STAR_SIZE * 0.4
	var tween: Tween = _restart(star)
	tween.tween_property(star, "scale", Vector3.ONE * _STAR_SIZE, _STAR_TIME * 0.35).set_ease(Tween.EASE_OUT)
	tween.tween_property(star, "scale", Vector3.ONE * 0.01, _STAR_TIME * 0.65).set_ease(Tween.EASE_IN)
	tween.tween_callback(star.hide)


## Kick off: a flat puff on the wall and a few chips. `off` points away from
## the wall.
func show_kick(place: Vector3, off: Vector3) -> void:
	var wall: Basis = Basis(Quaternion(Vector3.UP, off))
	_show_wave(place, wall, _KICK_REACH, _KICK_TIME)
	_fire(_puffs, place + off * 0.1, wall)
	_fire(_chips, place + off * 0.1, wall)


## Extra jump: a puff of the fire in his eyes, under his feet.
func show_fire(place: Vector3) -> void:
	_fire(_fires, place, Basis.IDENTITY)


## A flat wave that runs outward. The surface it lies on has its up along
## the basis' up.
func _show_wave(place: Vector3, surface: Basis, reach: float, seconds: float) -> Node3D:
	var ring: MeshInstance3D = _take(_rings) as MeshInstance3D
	ring.global_transform = Transform3D(surface * Basis(Vector3.UP, randf() * TAU), place + surface.y * 0.12)
	ring.scale = Vector3(reach, 1.0, reach)
	var material: ShaderMaterial = ring.material_override as ShaderMaterial
	material.set_shader_parameter("progress", 0.0)
	var tween: Tween = _restart(ring)
	tween.tween_property(material, "shader_parameter/progress", 1.0, seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(ring.hide)
	return ring


func _drift(shape: Node3D, way: Vector3) -> void:
	create_tween().tween_property(shape, "global_position", shape.global_position + way, _RING_TIME)


func _show_streak(from: Vector3, ground: Basis) -> void:
	var streak: MeshInstance3D = _take(_streaks) as MeshInstance3D
	var long: Vector3 = Vector3(_STREAK_SIZE.x, _STREAK_SIZE.y, 1.0)
	# The shape stands upright. Laid down, it runs along the way.
	streak.global_transform = Transform3D(ground * Basis(Vector3.RIGHT, -PI * 0.5), from)
	streak.scale = Vector3(long.x, 0.2, 1.0)
	var material: StandardMaterial3D = streak.material_override as StandardMaterial3D
	material.albedo_color = _DUST
	var tween: Tween = _restart(streak).set_parallel(true)
	tween.tween_property(streak, "scale", long, _STREAK_TIME * 0.4).set_ease(Tween.EASE_OUT)
	tween.tween_property(streak, "global_position", from - ground.z * _STREAK_SIZE.y, _STREAK_TIME * 0.4).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, _STREAK_TIME).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(streak.hide)


func _fire(emitters: Array[GPUParticles3D], place: Vector3, turn: Basis) -> Node3D:
	var emitter: GPUParticles3D = _take(emitters) as GPUParticles3D
	emitter.global_transform = Transform3D(turn, place)
	emitter.restart()
	return emitter


## The next one of a kind, in turn.
func _take(copies: Array) -> Node3D:
	var next: Node3D = copies.pop_front()
	copies.push_back(next)
	return next


## Shows a shape and stops what it was still doing.
func _restart(shape: Node3D) -> Tween:
	if _tweens.has(shape):
		_tweens[shape].kill()
	shape.show()
	_tweens[shape] = create_tween()
	return _tweens[shape]


## Turned so that forward is `way`, which is flat.
func _face(way: Vector3) -> Basis:
	if way.length() < 0.01:
		return Basis.IDENTITY
	return Basis.looking_at(way)


func _face_camera() -> Basis:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Basis.IDENTITY
	return camera.global_basis * Basis(Vector3.BACK, randf_range(-0.4, 0.4))


func _add_visual(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = FireLook.make_visual(mesh, material)
	visual.visible = false
	add_child(visual)
	return visual


func _add_emitter(emitter: GPUParticles3D) -> GPUParticles3D:
	add_child(emitter)
	return emitter


func _make_ring_material() -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _RING_SHADER
	material.set_shader_parameter("tint", _DUST)
	material.set_shader_parameter("core_color", Vector3(_BONE.r, _BONE.g, _BONE.b))
	return material
