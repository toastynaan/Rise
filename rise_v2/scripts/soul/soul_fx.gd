class_name SoulFx
extends Node3D
## The short effects of the Soul school, all pooled.
##
##   SoulFx.ring(self, place, 3.0)          a ring that runs outward
##   SoulFx.implode(self, place, 3.0)       a ring that runs inward
##   SoulFx.tear(self, place, yaw)          a soul is ripped up out of a body
##   SoulFx.bite(self, place, size)         something bit a tough enemy
##   SoulFx.sweep(self, place, way, 6.5)    a scythe goes round. `turn` in
##                                          radians, `seconds` for one sweep
##   SoulFx.flash(self, place, reach)       a short light, if one is due
##
## Visual only.

const _GROUP: String = "soul_fx"
const _RINGS: int = 14
const _RING_TIME: float = 0.34
const _SWEEPS: int = 6
const _TEARS: int = 90
const _TEAR_TIME: float = 0.5
const _TEAR_RISE: float = 1.5
const _LIGHTS: int = 3
const _LIGHTS_PER_SECOND: float = 3.0
const _RING_SHADER: Shader = preload("res://shaders/force_ring.gdshader")
const _SWEEP_SHADER: Shader = preload("res://shaders/soul_sweep.gdshader")

var _rings: Array[MeshInstance3D] = []
var _sweeps: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _tweens: Dictionary = {}
var _next: Dictionary = {}
var _light_wait: float = 0.0
var _tears: MultiMesh
## Each one is [place, yaw, age].
var _tear_list: Array[Array] = []


static func ring(source: Node, at: Vector3, radius: float) -> void:
	_find(source)._show_ring(at, radius, false)


static func implode(source: Node, at: Vector3, radius: float) -> void:
	_find(source)._show_ring(at, radius, true)


static func tear(source: Node, at: Vector3, yaw: float) -> void:
	var fx: SoulFx = _find(source)
	if fx._tear_list.size() < _TEARS:
		fx._tear_list.append([at, yaw, 0.0])


static func bite(source: Node, at: Vector3, size: float) -> void:
	var fx: SoulFx = _find(source)
	fx._show_ring(at + Vector3.UP * 0.9 * size, 1.1 * size, true)
	fx._show_light(at, 4.0)


static func sweep(source: Node, at: Vector3, way: Vector3, radius: float, turn: float = TAU, seconds: float = 0.35) -> void:
	_find(source)._show_sweep(at, way, radius, turn, seconds)


static func flash(source: Node, at: Vector3, reach: float) -> void:
	_find(source)._show_light(at, reach)


static func _find(source: Node) -> SoulFx:
	var fx: SoulFx = source.get_tree().get_first_node_in_group(_GROUP) as SoulFx
	if fx == null:
		fx = SoulFx.new()
		Level.of(source).add_child(fx)
	return fx


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _RINGS:
		var visual: MeshInstance3D = _add_flat(plane, _RING_SHADER)
		var material: ShaderMaterial = visual.material_override
		material.set_shader_parameter("tint", SoulLook.TINT)
		material.set_shader_parameter("core_color", Vector3(0.88, 1.0, 0.95))
		_rings.append(visual)
	for n in _SWEEPS:
		_sweeps.append(_add_flat(plane, _SWEEP_SHADER))
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(0.5, 1.0, 0.8)
		light.light_specular = 0.2
		light.visible = false
		add_child(light)
		_lights.append(light)
	var ghost: ShaderMaterial = SoulLook.ghost_material()
	ghost.set_shader_parameter("body", 0.14)
	ghost.set_shader_parameter("outline", 0.75)
	ghost.set_shader_parameter("fray", Vector2(0.6, 1.3))
	_tears = PooledBatch.add_to(self, MannequinMesh.build(MannequinSpec.UPPER_PARTS), ghost, _TEARS, false)


func _process(delta: float) -> void:
	_light_wait -= delta
	for n in range(_tear_list.size() - 1, -1, -1):
		_tear_list[n][2] += delta / _TEAR_TIME
		if _tear_list[n][2] >= 1.0:
			_tear_list.remove_at(n)
	_tears.visible_instance_count = _tear_list.size()
	# Many at once are fainter, so that they do not hide the crowd.
	var most: float = minf(1.0, 5.0 / sqrt(_tear_list.size() + 1.0))
	for n in _tear_list.size():
		var age: float = _tear_list[n][2]
		var rise: float = _TEAR_RISE * (1.0 - (1.0 - age) * (1.0 - age))
		# It stretches as it is pulled out.
		var shape: Basis = Basis(Vector3.UP, _tear_list[n][1]) * Basis.from_scale(Vector3(1.0 - age * 0.55, 1.0 + age * 0.7, 1.0 - age * 0.55))
		_tears.set_instance_transform(n, Transform3D(shape, (_tear_list[n][0] as Vector3) + Vector3.UP * rise))
		_tears.set_instance_custom_data(n, Color(fmod(n * 0.37, 1.0), (1.0 - age * age) * most, 1.5, 0.0))


func _show_ring(at: Vector3, radius: float, is_inward: bool) -> void:
	var visual: MeshInstance3D = _take(_rings)
	visual.global_position = at + Vector3.UP * 0.15
	visual.scale = Vector3(radius, 1.0, radius) * 1.06
	visual.rotation.y = randf() * TAU
	var material: ShaderMaterial = visual.material_override
	var from: float = 0.0
	var to: float = 1.0
	if is_inward:
		from = 0.75
		to = 0.0
	material.set_shader_parameter("progress", from)
	# A wide one is fainter, or it covers the floor in light.
	material.set_shader_parameter("strength", clampf(1.4 / sqrt(radius), 0.22, 0.75))
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", to, _RING_TIME).from(from).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(visual.hide)


func _show_sweep(at: Vector3, way: Vector3, radius: float, turn: float, seconds: float) -> void:
	var visual: MeshInstance3D = _take(_sweeps)
	visual.global_transform = Transform3D(Basis.looking_at(way, Vector3.UP) * Basis.from_scale(Vector3(radius, 1.0, radius)), at + Vector3.UP * 0.8)
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("turn", turn)
	material.set_shader_parameter("progress", 0.0)
	material.set_shader_parameter("strength", 1.0)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 1.0, seconds).from(0.0)
	tween.tween_property(material, "shader_parameter/strength", 0.0, 0.18)
	tween.tween_callback(visual.hide)


func _show_light(at: Vector3, reach: float) -> void:
	if _light_wait > 0.0:
		return
	_light_wait = 1.0 / _LIGHTS_PER_SECOND
	var light: OmniLight3D = _take(_lights)
	light.global_position = at + Vector3.UP * 1.8
	light.omni_range = reach
	light.light_energy = 0.0
	var tween: Tween = _restart(light)
	tween.tween_property(light, "light_energy", 1.8, 0.06)
	tween.tween_property(light, "light_energy", 0.0, 0.35)
	tween.tween_callback(light.hide)


func _add_flat(plane: PlaneMesh, shader: Shader) -> MeshInstance3D:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	var visual: MeshInstance3D = SoulLook.show(plane, material)
	visual.visible = false
	add_child(visual)
	return visual


## The next of a pool, in turn.
func _take(pool: Array) -> Node3D:
	var slot: int = int(_next.get(pool[0], 0))
	_next[pool[0]] = (slot + 1) % pool.size()
	return pool[slot]


## Shows a node and stops what it was still doing.
func _restart(visual: Node3D) -> Tween:
	var old: Tween = _tweens.get(visual)
	if old != null:
		old.kill()
	visual.show()
	var tween: Tween = create_tween()
	_tweens[visual] = tween
	return tween
