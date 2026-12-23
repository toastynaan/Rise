class_name FrostFx
extends Node3D
## The short effects of the Frost school.
##
##   FrostFx.burst(self, place, radius)   ring, splinters, cold mist
##   FrostFx.ring(self, place, radius)    only the ring
##   FrostFx.chips(self, place)           a spray of splinters
##   FrostFx.mist(self, place, radius)
##   FrostFx.glint(self, place, reach)    a short cold light
##
## The first call makes one node in the level with a few of each. They are
## used in turn, and calls that come too fast are skipped. Visual only.

const _GROUP: String = "frost_fx"
const _RINGS: int = 18
const _EMITTERS: int = 16
const _LIGHTS: int = 4
const _RING_TIME: float = 0.42
const _LIGHT_TIME: float = 0.25
## A burst smaller than this gets no light, in meters.
const _BIG: float = 2.3
const _CHIPS_PER_SECOND: float = 26.0
const _RING_SHADER: Shader = preload("res://shaders/force_ring.gdshader")
const _MIST_COLOR: Color = Color(0.62, 0.76, 0.86)
const _LIGHT_COLOR: Color = Color(0.5, 0.82, 1.0)

var _rings: Array[MeshInstance3D] = []
var _emitters: Array[GPUParticles3D] = []
var _lights: Array[OmniLight3D] = []
var _next_ring: int = 0
var _next_emitter: int = 0
var _next_light: int = 0
var _tweens: Dictionary = {}
var _allowance: float = 5.0


static func burst(source: Node, at: Vector3, radius: float) -> void:
	var fx: FrostFx = _find(source)
	fx._show_ring(at, radius)
	fx._show_chips(at + Vector3.UP * 0.5)
	if radius >= _BIG:
		fx._show_light(at, radius * 2.0)
		mist(source, at + Vector3.UP * 0.4, radius * 0.5)


static func ring(source: Node, at: Vector3, radius: float) -> void:
	_find(source)._show_ring(at, radius)


static func chips(source: Node, at: Vector3) -> void:
	_find(source)._show_chips(at)


static func mist(source: Node, at: Vector3, radius: float) -> void:
	DustClouds.puff(source, at, minf(radius, 1.7), _MIST_COLOR)


static func glint(source: Node, at: Vector3, reach: float) -> void:
	_find(source)._show_light(at, reach)


static func _find(source: Node) -> FrostFx:
	var fx: FrostFx = source.get_tree().get_first_node_in_group(_GROUP) as FrostFx
	if fx == null:
		fx = FrostFx.new()
		Level.of(source).add_child(fx)
	return fx


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _RINGS:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _RING_SHADER
		material.set_shader_parameter("tint", Color(0.26, 0.62, 0.9))
		material.set_shader_parameter("core_color", Vector3(0.75, 0.95, 1.0))
		var visual: MeshInstance3D = MeshInstance3D.new()
		visual.mesh = plane
		visual.material_override = material
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.visible = false
		add_child(visual)
		_rings.append(visual)
	for n in _EMITTERS:
		_emitters.append(_make_emitter())
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = _LIGHT_COLOR
		light.visible = false
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	_allowance = minf(_allowance + _CHIPS_PER_SECOND * delta, 7.0)


func _show_ring(at: Vector3, radius: float) -> void:
	var visual: MeshInstance3D = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _RINGS
	visual.global_position = at + Vector3.UP * 0.14
	visual.scale = Vector3(radius, 1.0, radius) * 1.06
	visual.rotation.y = randf() * TAU
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("progress", 0.0)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 1.0, _RING_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(visual.hide)


func _show_chips(at: Vector3) -> void:
	if _allowance < 1.0:
		return
	_allowance -= 1.0
	var emitter: GPUParticles3D = _emitters[_next_emitter]
	_next_emitter = (_next_emitter + 1) % _EMITTERS
	emitter.global_position = at
	emitter.restart()
	emitter.emitting = true


func _show_light(at: Vector3, reach: float) -> void:
	var light: OmniLight3D = _lights[_next_light]
	_next_light = (_next_light + 1) % _LIGHTS
	light.global_position = at + Vector3.UP * 1.5
	light.omni_range = reach + 2.0
	light.light_energy = 2.4
	var tween: Tween = _restart(light)
	tween.tween_property(light, "light_energy", 0.0, _LIGHT_TIME)
	tween.tween_callback(light.hide)


## Shows a node and stops what it was still doing.
func _restart(visual: Node3D) -> Tween:
	var old: Tween = _tweens.get(visual)
	if old != null:
		old.kill()
	visual.show()
	var tween: Tween = create_tween()
	_tweens[visual] = tween
	return tween


func _make_emitter() -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.35
	process.direction = Vector3.UP
	process.spread = 80.0
	process.initial_velocity_min = 2.0
	process.initial_velocity_max = 7.0
	process.gravity = Vector3(0.0, -17.0, 0.0)
	process.angular_velocity_min = -500.0
	process.angular_velocity_max = 500.0
	process.scale_min = 0.4
	process.scale_max = 1.3
	process.scale_curve = FrostLook.shrink_over_life()
	var chip: PrismMesh = PrismMesh.new()
	chip.size = Vector3(0.07, 0.15, 0.04)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(0.66, 0.87, 0.97)
	material.roughness = 0.1
	material.emission_enabled = true
	material.emission = Color(0.35, 0.68, 0.9)
	material.emission_energy_multiplier = 0.5
	chip.material = material
	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.process_material = process
	emitter.draw_pass_1 = chip
	emitter.amount = 16
	emitter.lifetime = 0.8
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	emitter.emitting = false
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3.ONE * -6.0, Vector3.ONE * 12.0)
	add_child(emitter)
	return emitter
