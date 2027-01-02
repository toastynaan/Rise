class_name CharredBodies
extends Node3D
## What lightning kills smokes for a while, and its body twitches on the
## floor.
##
##   CharredBodies.of(self).add(place, body_scale)
##
## The black skin is set on the death itself, by ShockRules. A few smoke
## emitters are used in turn. Visual only.

const _GROUP: String = "charred_bodies"
const _EMITTERS: int = 12
const _SMOKE_TIME: float = 2.6
const _MAX_TWITCHES: int = 8
const _TWITCH_FORCE: float = 2.2
const _ADDS_PER_SECOND: float = 7.0

var _emitters: Array[GPUParticles3D] = []
var _ends: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0
var _allowance: float = 4.0
## Bodies that still jerk: [place, seconds until the next jerk, jerks left].
var _twitching: Array[Array] = []


static func of(source: Node) -> CharredBodies:
	var bodies: CharredBodies = source.get_tree().get_first_node_in_group(_GROUP) as CharredBodies
	if bodies == null:
		bodies = CharredBodies.new()
		Level.of(source).add_child(bodies)
	return bodies


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	for n in _EMITTERS:
		_emitters.append(_make_emitter())
	_ends.resize(_EMITTERS)


func add(place: Vector3, body_scale: float) -> void:
	if smoke(place + Vector3.UP * 0.25, body_scale, _SMOKE_TIME) and _twitching.size() < _MAX_TWITCHES:
		_twitching.append([place, 0.45, 3])


## A wisp of smoke. False if there has been enough of it lately.
func smoke(place: Vector3, body_scale: float, seconds: float = 0.5) -> bool:
	if _allowance < 1.0:
		return false
	_allowance -= 1.0
	var emitter: GPUParticles3D = _emitters[_next]
	emitter.global_position = place
	emitter.scale = Vector3.ONE * body_scale
	emitter.emitting = true
	_ends[_next] = seconds
	_next = (_next + 1) % _EMITTERS
	return true


func _process(delta: float) -> void:
	_allowance = minf(_allowance + _ADDS_PER_SECOND * delta, 5.0)
	for n in _EMITTERS:
		if _ends[n] > 0.0:
			_ends[n] -= delta
			if _ends[n] <= 0.0:
				_emitters[n].emitting = false


func _physics_process(delta: float) -> void:
	for n in range(_twitching.size() - 1, -1, -1):
		var body: Array = _twitching[n]
		body[1] -= delta
		if body[1] > 0.0:
			continue
		body[1] = randf_range(0.2, 0.5)
		body[2] -= 1
		var gore: DeathDirector = DeathDirector.find(self)
		if gore != null:
			gore.push_dead(body[0], 1.3, _TWITCH_FORCE)
		if body[2] <= 0:
			_twitching.remove_at(n)


func _make_emitter() -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.28
	process.direction = Vector3.UP
	process.spread = 14.0
	process.initial_velocity_min = 0.5
	process.initial_velocity_max = 1.1
	process.gravity = Vector3(0.15, 0.35, 0.0)
	process.scale_min = 0.6
	process.scale_max = 1.3
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	fade.colors = PackedColorArray([Color(0.1, 0.1, 0.11, 0.0), Color(0.1, 0.1, 0.11, 0.32), Color(0.2, 0.2, 0.22, 0.0)])
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = fade
	process.color_ramp = ramp
	var puff: QuadMesh = FrostLook.make_flake(0.5)
	(puff.material as StandardMaterial3D).vertex_color_use_as_albedo = true
	(puff.material as StandardMaterial3D).albedo_color = Color.WHITE
	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.process_material = process
	emitter.draw_pass_1 = puff
	emitter.amount = 9
	emitter.lifetime = 1.3
	emitter.emitting = false
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	add_child(emitter)
	return emitter
