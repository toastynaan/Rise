class_name LightningFx
extends Node3D
## The short effects of the Lightning school.
##
##   LightningFx.strike(self, place, radius)  a bolt from the sky
##   LightningFx.strike(self, place, radius, 2.0)  a huge one
##   LightningFx.burst(self, place, radius)   a ring over the floor and sparks
##   LightningFx.impact(self, place)          where a bolt hits a body
##   LightningFx.sparks(self, place)          a spray of sparks
##   LightningFx.flash(self, place, reach)    a short light, if one is due
##
## For comfort the screen must never strobe. All flashes of light share one
## limit, `_FLASHES_PER_SECOND`, and strikes that come too fast are drawn
## thin and dim. Use flash() and never a light of your own. Visual only.

const _GROUP: String = "lightning_fx"
const _FLASHES_PER_SECOND: float = 2.5
const _FLASH_RISE: float = 0.04
const _FLASH_FALL: float = 0.26
const _FLASH_ENERGY: float = 2.6
const _LIGHTS: int = 3
## Sky bolts at full strength. The rest are thin.
const _BRIGHT_PER_SECOND: float = 5.0
const _RINGS: int = 14
const _RING_TIME: float = 0.3
const _EMITTERS: int = 16
const _SPARKS_PER_SECOND: float = 30.0
const _SKY: float = 15.0
const _LIGHT_COLOR: Color = Color(0.5, 0.72, 1.0)
## A strike wider than this also shows a ring.
const _RING_FROM: float = 1.5

var _rings: Array[MeshInstance3D] = []
var _emitters: Array[GPUParticles3D] = []
var _lights: Array[OmniLight3D] = []
var _next_ring: int = 0
var _next_emitter: int = 0
var _next_light: int = 0
var _tweens: Dictionary = {}
var _spark_allowance: float = 6.0
var _bright_allowance: float = 3.0
var _flash_wait: float = 0.0


static func strike(source: Node, at: Vector3, radius: float, size: float = 1.0) -> void:
	var fx: LightningFx = _find(source)
	var shock: ShockRules = ShockRules.find(source)
	if shock != null:
		shock.landed.emit(at)
	var sky: Vector3 = at + Vector3(randf_range(-2.5, 2.5), _SKY, randf_range(-2.5, 2.5))
	var is_big: bool = size > 1.4
	if is_big or fx._bright_allowance >= 1.0:
		fx._bright_allowance -= 1.0
		LightningBolts.draw(source, sky, at, 0.5 * size, 0.28 + 0.06 * size, 1.0)
		LightningBolts.draw(source, sky + Vector3(1.5, 0.0, -1.0), at, 0.3 * size, 0.2, 0.7)
		ElectricGlows.add(source, at + Vector3.UP * 0.25, (1.0 + radius * 0.4) * size, 0.2)
		ElectricGlows.add(source, at, (1.5 + radius * 0.7) * size, 0.34, true)
		splay(source, at + Vector3.UP * 0.08, (1.5 + radius * 0.6) * size, 6)
		if radius > _RING_FROM:
			fx._show_ring(at, radius)
		fx._show_flash(at, 5.0 + radius * 2.0, minf(size, 1.7))
	else:
		LightningBolts.draw(source, sky, at, 0.26, 0.13, 0.35)
	fx._show_sparks(at + Vector3.UP * 0.2)
	FloorCharges.of(source).burn(at, clampf(radius, 0.7, 3.5))


## Short arcs that shoot out of a place, up and to all sides.
static func splay(source: Node, at: Vector3, reach: float, count: int) -> void:
	var turn: float = randf() * TAU
	for n in count:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, turn + TAU * (n + randf_range(-0.3, 0.3)) / count)
		var out: Vector3 = way * reach * randf_range(0.5, 1.1) + Vector3.UP * reach * randf_range(0.05, 0.75)
		LightningBolts.draw(source, at, at + out, randf_range(0.13, 0.24), randf_range(0.16, 0.3), 0.5)


## Where a bolt hits a body, in the air.
static func impact(source: Node, at: Vector3, size: float = 1.0, arcs: int = 4) -> void:
	ElectricGlows.add(source, at, 0.85 * size, 0.18)
	splay(source, at, 1.05 * size, arcs)
	_find(source)._show_sparks(at)


static func burst(source: Node, at: Vector3, radius: float) -> void:
	var fx: LightningFx = _find(source)
	fx._show_ring(at, radius)
	fx._show_sparks(at + Vector3.UP * 0.6)
	for n in 4:
		var way: Vector3 = Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)).normalized()
		LightningBolts.draw(source, at + Vector3.UP * randf_range(0.5, 1.4), at + way * radius * randf_range(0.7, 1.1) + Vector3.UP * 0.1, 0.22, 0.2, 0.4)


static func sparks(source: Node, at: Vector3) -> void:
	_find(source)._show_sparks(at)


static func flash(source: Node, at: Vector3, reach: float, strength: float = 1.0) -> void:
	_find(source)._show_flash(at, reach, strength)


static func _find(source: Node) -> LightningFx:
	var fx: LightningFx = source.get_tree().get_first_node_in_group(_GROUP) as LightningFx
	if fx == null:
		fx = LightningFx.new()
		Level.of(source).add_child(fx)
	return fx


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _RINGS:
		var visual: MeshInstance3D = MeshInstance3D.new()
		visual.mesh = plane
		visual.material_override = SchoolPaint.ring(Schools.School.LIGHTNING)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.visible = false
		add_child(visual)
		_rings.append(visual)
	for n in _EMITTERS:
		_emitters.append(_make_emitter())
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = _LIGHT_COLOR
		light.light_specular = 0.3
		light.visible = false
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	_spark_allowance = minf(_spark_allowance + _SPARKS_PER_SECOND * delta, 8.0)
	_bright_allowance = minf(_bright_allowance + _BRIGHT_PER_SECOND * delta, 3.0)
	_flash_wait -= delta


func _show_flash(at: Vector3, reach: float, strength: float) -> void:
	if _flash_wait > 0.0:
		return
	_flash_wait = 1.0 / _FLASHES_PER_SECOND
	var light: OmniLight3D = _lights[_next_light]
	_next_light = (_next_light + 1) % _LIGHTS
	light.global_position = at + Vector3.UP * 2.2
	light.omni_range = reach + 2.0
	light.light_energy = 0.0
	var tween: Tween = _restart(light)
	tween.tween_property(light, "light_energy", _FLASH_ENERGY * strength, _FLASH_RISE)
	tween.tween_property(light, "light_energy", 0.0, _FLASH_FALL).set_ease(Tween.EASE_OUT)
	tween.tween_callback(light.hide)


func _show_ring(at: Vector3, radius: float) -> void:
	var visual: MeshInstance3D = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _RINGS
	visual.global_position = at + Vector3.UP * 0.13
	visual.scale = Vector3(radius, 1.0, radius) * 1.06
	visual.rotation = Vector3(0.0, randf() * TAU, 0.0)
	GroundTilt.lay(visual)
	var material: ShaderMaterial = visual.material_override
	SchoolPaint.start_ring(material, radius)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 1.0, _RING_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(visual.hide)


func _show_sparks(at: Vector3) -> void:
	if _spark_allowance < 1.0:
		return
	_spark_allowance -= 1.0
	var emitter: GPUParticles3D = _emitters[_next_emitter]
	_next_emitter = (_next_emitter + 1) % _EMITTERS
	emitter.global_position = at
	emitter.restart()
	emitter.emitting = true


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
	process.direction = Vector3.UP
	process.spread = 70.0
	process.initial_velocity_min = 3.0
	process.initial_velocity_max = 11.0
	process.gravity = Vector3(0.0, -20.0, 0.0)
	process.scale_min = 0.5
	process.scale_max = 1.2
	process.scale_curve = FrostLook.shrink_over_life()
	var spark: BoxMesh = BoxMesh.new()
	spark.size = Vector3(0.011, 0.24, 0.011)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(0.9, 1.5, 2.4)
	spark.material = material
	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.process_material = process
	emitter.draw_pass_1 = spark
	emitter.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	emitter.amount = 12
	emitter.lifetime = 0.45
	emitter.one_shot = true
	emitter.explosiveness = 1.0
	emitter.emitting = false
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3.ONE * -5.0, Vector3.ONE * 10.0)
	add_child(emitter)
	return emitter
