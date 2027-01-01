class_name SteelSparks
extends Node3D
## Small sparks where a blade bites, and a short glint of light for heavy
## cuts.
##
##   SteelSparks.fire(self, position, direction)
##   SteelSparks.glint(self, position)
##
## The first call makes one of these in the level. It owns a few emitters
## and lights and uses them in turn, and skips what comes too fast. Visual
## only. Removing it changes nothing about gameplay.

const GROUP: StringName = &"steel_sparks"
const _EMITTERS: int = 14
const _SPARKS: int = 9
const _LIFETIME: float = 0.32
## The most bursts in one physics tick, and in a second.
const _MOST_PER_TICK: int = 2
const _MOST_PER_SECOND: float = 30.0
const _LIGHTS: int = 3
const _GLINT_TIME: float = 0.16
const _SPARK_COLOR: Color = Color(1.0, 0.78, 0.36)
const _GLINT_COLOR: Color = Color(0.72, 0.82, 1.0)

var _emitters: Array[GPUParticles3D] = []
var _lights: Array[OmniLight3D] = []
var _next_emitter: int = 0
var _next_light: int = 0
var _allowance: float = 0.0
var _last_tick: int = -1
var _fired_this_tick: int = 0


## Sparks at `position` that fly along `direction`.
static func fire(source: Node, position: Vector3, direction: Vector3) -> void:
	_find(source)._fire(position, direction)


## A short flash of light for a heavy cut.
static func glint(source: Node, position: Vector3, energy: float = 2.0, reach: float = 6.0) -> void:
	_find(source)._glint(position, energy, reach)


static func _find(source: Node) -> SteelSparks:
	var found: SteelSparks = source.get_tree().get_first_node_in_group(GROUP) as SteelSparks
	if found == null:
		found = SteelSparks.new()
		found.add_to_group(GROUP)
		Level.of(source).add_child(found)
	return found


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var mesh: Mesh = _make_spark_mesh()
	for n in _EMITTERS:
		_emitters.append(_make_emitter(mesh))
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = _GLINT_COLOR
		light.light_energy = 0.0
		light.light_specular = 0.15
		light.visible = false
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	_allowance = minf(_allowance + _MOST_PER_SECOND * delta, _MOST_PER_SECOND * 0.25)


func _fire(at: Vector3, direction: Vector3) -> void:
	var tick: int = Engine.get_physics_frames()
	if tick != _last_tick:
		_last_tick = tick
		_fired_this_tick = 0
	if _fired_this_tick >= _MOST_PER_TICK or _allowance < 1.0:
		return
	_fired_this_tick += 1
	_allowance -= 1.0
	var emitter: GPUParticles3D = _emitters[_next_emitter]
	_next_emitter = (_next_emitter + 1) % _EMITTERS
	var process: ParticleProcessMaterial = emitter.process_material as ParticleProcessMaterial
	process.direction = (direction + Vector3.UP * 0.5).normalized()
	emitter.global_position = at
	emitter.restart()
	emitter.emitting = true


func _glint(at: Vector3, energy: float, reach: float) -> void:
	var light: OmniLight3D = _lights[_next_light]
	_next_light = (_next_light + 1) % _LIGHTS
	light.global_position = at
	light.omni_range = reach
	light.light_energy = energy
	light.visible = true
	var tween: Tween = light.create_tween()
	tween.tween_property(light, "light_energy", 0.0, _GLINT_TIME).set_ease(Tween.EASE_OUT)
	tween.tween_callback(light.hide)


func _make_spark_mesh() -> Mesh:
	var spark: BoxMesh = BoxMesh.new()
	spark.size = Vector3(0.024, 0.24, 0.024)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = _SPARK_COLOR
	spark.material = material
	return spark


func _make_emitter(mesh: Mesh) -> GPUParticles3D:
	var process: ParticleProcessMaterial = ParticleProcessMaterial.new()
	process.spread = 55.0
	process.initial_velocity_min = 4.0
	process.initial_velocity_max = 11.0
	process.gravity = Vector3(0.0, -18.0, 0.0)
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var shrink_texture: CurveTexture = CurveTexture.new()
	shrink_texture.curve = shrink
	process.scale_curve = shrink_texture

	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.process_material = process
	emitter.draw_pass_1 = mesh
	emitter.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	emitter.amount = _SPARKS
	emitter.lifetime = _LIFETIME
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	emitter.emitting = false
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3(-5.0, -3.0, -5.0), Vector3(10.0, 8.0, 10.0))
	add_child(emitter)
	return emitter
