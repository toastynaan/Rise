class_name UpsideHall
extends Node3D
## The opening of the Inverted Hall while it stands: a hole in the air with
## the frozen room above it, upside down. Drops its icicles one after another
## on the toughest enemies below, or on anybody if no tough one is there.
##
## Made by the Inverted Hall ability: set the values, then add it on the
## floor under the opening. The icicles are HallIcicles.

const HEIGHT: float = 6.8
const _OPEN_TIME: float = 0.4
const _SHUT_TIME: float = 0.35
const _GAP: float = 0.8
const _PILLARS: int = 9
const _MOUTH_COLOR: Color = Color(0.45, 0.78, 1.0)

var radius: float = 6.0
var duration: float = 4.0
var icicles: int = 10
var burst: float = 1.6
var hit: HitInfo
## How many have dropped so far.
var dropped: int = 0

var _age: float = 0.0
var _mouth: MeshInstance3D
var _room: Node3D
var _falls: HallIcicles


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_falls = HallIcicles.new()
	_falls.hit = hit
	_falls.burst = burst
	add_child(_falls)
	_build()


func _physics_process(delta: float) -> void:
	_age += delta
	var gap: float = (duration - _OPEN_TIME) / maxf(icicles, 1.0)
	while dropped < icicles and _age >= _OPEN_TIME + dropped * gap:
		_drop()
		dropped += 1
	if _age >= duration + _SHUT_TIME and _falls.is_idle():
		queue_free()


## The toughest first, then the next, and round again.
func _drop() -> void:
	var foes: Array[Foe] = Foe.toughest(self, global_position, radius + 1.0, 4, _GAP)
	if foes.is_empty():
		var place: Vector3 = global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * radius * randf_range(0.2, 0.8)
		_falls.drop(null, place, HEIGHT)
		return
	var foe: Foe = foes[dropped % foes.size()]
	_falls.drop(foe, foe.get_position(), HEIGHT)


func _process(_delta: float) -> void:
	var open: float = smoothstep(0.0, _OPEN_TIME, _age) * (1.0 - smoothstep(duration, duration + _SHUT_TIME, _age))
	VoidLook.set_value(_mouth, &"open", maxf(open, 0.01))
	_mouth.visible = open > 0.0
	_room.scale = Vector3.ONE * maxf(open, 0.01)
	_room.visible = open > 0.0


## What one sees of the other room: its pillars hang down through the hole.
func _build() -> void:
	_mouth = VoidLook.make_mouth(true)
	VoidLook.set_value(_mouth, &"rim_color", _MOUTH_COLOR)
	VoidLook.set_value(_mouth, &"core_color", Color(0.95, 1.0, 1.0))
	VoidLook.set_value(_mouth, &"darkness", 0.93)
	VoidLook.set_value(_mouth, &"rim_width", 0.05)
	add_child(_mouth)
	_mouth.basis = Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(radius * 1.15, 1.0, radius * 1.15))
	_mouth.position = Vector3.UP * HEIGHT
	_room = Node3D.new()
	add_child(_room)
	_room.position = Vector3.UP * HEIGHT
	var ice: ShaderMaterial = FrostLook.ice_single(0.8)
	ice.set_shader_parameter("single_tint", Vector3(0.62, 0.74, 0.9))
	ice.set_shader_parameter("near_fade", 7.0)
	for n in _PILLARS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * n / _PILLARS + 0.2) * radius * lerpf(0.42, 0.82, float(n % 3) * 0.5)
		var tall: float = randf_range(1.3, 2.4)
		_add_block(way + Vector3.DOWN * tall * 0.5, Vector3(0.75, tall, 0.75), ice)
		# The capital, wider, at the end that hangs lowest.
		_add_block(way + Vector3.DOWN * tall, Vector3(1.15, 0.28, 1.15), ice)
		_add_spikes(way + Vector3.DOWN * (tall + 0.12))
	_add_snow()


func _add_block(at: Vector3, size: Vector3, material: Material) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	var visual: MeshInstance3D = FireLook.make_visual(box, material)
	visual.position = at
	_room.add_child(visual)


func _add_spikes(at: Vector3) -> void:
	var parts: Array[Array] = []
	for n in 4:
		var side: Vector3 = Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))
		parts.append([at + side, Vector3.DOWN, randf_range(0.07, 0.13), randf_range(0.4, 0.9)])
	var visual: MeshInstance3D = FireLook.make_visual(_make_hanging(parts), FrostLook.ice_single())
	_room.add_child(visual)


## make_crystals() cannot turn a crystal right over, so lean it a little.
func _make_hanging(parts: Array[Array]) -> ArrayMesh:
	for part in parts:
		part[1] = (part[1] as Vector3 + Vector3(0.02, 0.0, 0.01)).normalized()
	return FrostLook.make_crystals(parts)


func _add_snow() -> void:
	var snow: GPUParticles3D = GPUParticles3D.new()
	snow.amount = 140
	snow.lifetime = 2.2
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(radius * 0.7, 0.2, radius * 0.7)
	process.direction = Vector3.DOWN
	process.spread = 18.0
	process.initial_velocity_min = 2.0
	process.initial_velocity_max = 4.5
	process.gravity = Vector3(0.0, -1.5, 0.0)
	process.scale_min = 0.5
	process.scale_max = 1.3
	snow.process_material = process
	snow.draw_pass_1 = FrostLook.make_flake(0.07, 0.8)
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_room.add_child(snow)
