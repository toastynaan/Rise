class_name KiFx
extends Node3D
## The short effects of the Ki school, all pooled.
##
##   KiFx.punch(self, from, to, 1.0, false)  an arm of light strikes. `true`
##                                           makes it white and heavy
##   KiFx.heavy(self, place, way)            white flash and deep sound
##   KiFx.ring(self, place, 3.0)             a ring that runs outward
##   KiFx.burst(self, place, 2.3, way, 5.0)  a Ruptured body bursts. With a
##                                           way it is a fan of that length
##   KiFx.palm(self, place, way, 1.0)        an open hand strikes a body
##   KiFx.press(self, place, yaw, 3.0)       a hand is left in the floor
##   KiFx.streak(self, from, to)             something passes on
##
## Visual only, but for the sound of heavy blows.

const _GROUP: String = "ki_fx"
const _ARMS: int = 26
const _RINGS: int = 18
const _PALMS: int = 6
const _PRINTS: int = 6
const _STREAKS: int = 16
const _FLASHES: int = 3
const _PRINT_TIME: float = 5.0
const _RING_SHADER: Shader = preload("res://shaders/ki_ring.gdshader")

var _arms: Array[GhostArm] = []
var _rings: Array[MeshInstance3D] = []
var _palms: Array[MeshInstance3D] = []
var _prints: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _next: Dictionary = {}
var _tweens: Dictionary = {}
var _heavy_limit: PerSecond = PerSecond.new(6)
var _light_limit: PerSecond = PerSecond.new(4)


static func punch(source: Node, from: Vector3, to: Vector3, size: float, is_heavy: bool) -> void:
	var fx: KiFx = _find(source)
	(fx._take(fx._arms) as GhostArm).punch(from, to, size, is_heavy)


static func heavy(source: Node, place: Vector3, way: Vector3) -> void:
	var fx: KiFx = _find(source)
	if not fx._heavy_limit.claim():
		return
	fx._show_ring(place + Vector3.UP * 0.9, 1.5, PI, way, Color.WHITE, 0.16)
	fx._show_light(place)
	GameEvents.camera_shake_requested.emit(0.16)
	Sfx.play(&"grasp", -8.0)
	Sfx.play(&"impact", -5.0)


static func ring(source: Node, place: Vector3, radius: float) -> void:
	_find(source)._show_ring(place, radius, PI, Vector3.FORWARD, KiLook.TINT, 0.36)


static func burst(source: Node, place: Vector3, radius: float, way: Vector3, length: float) -> void:
	var fx: KiFx = _find(source)
	if way == Vector3.ZERO:
		fx._show_ring(place, radius, PI, Vector3.FORWARD, KiLook.TINT, 0.32)
	else:
		fx._show_ring(place, length, 0.62, way, KiLook.TINT, 0.32)
	if fx._light_limit.count() < 3:
		Sfx.play(&"blast", -12.0)
	fx._show_light(place)


static func palm(source: Node, place: Vector3, way: Vector3, size: float) -> void:
	_find(source)._show_palm(place, way, size)


static func press(source: Node, place: Vector3, yaw: float, size: float) -> void:
	_find(source)._show_print(place, yaw, size)


static func streak(source: Node, from: Vector3, to: Vector3) -> void:
	_find(source)._show_streak(from, to)


static func _find(source: Node) -> KiFx:
	var fx: KiFx = source.get_tree().get_first_node_in_group(_GROUP) as KiFx
	if fx == null:
		fx = KiFx.new()
		Level.of(source).add_child(fx)
	return fx


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _ARMS:
		var arm: GhostArm = GhostArm.new()
		add_child(arm)
		_arms.append(arm)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _RINGS:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _RING_SHADER
		_rings.append(_add(plane, material))
	for n in _PALMS:
		_palms.append(_add(KiLook.palm(), KiLook.ghost(0.5)))
	for n in _PRINTS:
		_prints.append(_add(KiLook.palm(), KiLook.print_mat()))
	for n in _STREAKS:
		_streaks.append(_add(KiLook.arm(), KiLook.ghost(0.5)))
	for n in _FLASHES:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(0.75, 0.88, 1.0)
		light.light_specular = 0.2
		light.omni_range = 4.0
		light.visible = false
		add_child(light)
		_lights.append(light)


func _show_ring(at: Vector3, radius: float, half_angle: float, way: Vector3, color: Color, seconds: float) -> void:
	var visual: MeshInstance3D = _take(_rings)
	if way.length_squared() < 0.01:
		way = Vector3.FORWARD
	visual.global_transform = SoulLook.aim(at + Vector3.UP * 0.15, way, Vector3(radius, 1.0, radius) * 1.07)
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("half_angle", half_angle + 0.1)
	material.set_shader_parameter("progress", 0.0)
	material.set_shader_parameter("strength", clampf(1.7 / sqrt(radius), 0.25, 0.9))
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 1.0, seconds).from(0.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(visual.hide)


func _show_palm(place: Vector3, way: Vector3, size: float) -> void:
	var visual: MeshInstance3D = _take(_palms)
	visual.global_transform = SoulLook.aim(place, way, Vector3.ONE * size * 0.5)
	var look: ShaderMaterial = visual.material_override
	look.set_shader_parameter("single_strength", 1.0)
	var tween: Tween = _restart(visual)
	tween.tween_property(visual, "scale", Vector3.ONE * size, 0.07)
	tween.tween_interval(0.08)
	tween.tween_property(look, "shader_parameter/single_strength", 0.0, 0.22).from(1.0)
	tween.tween_callback(visual.hide)


func _show_print(place: Vector3, yaw: float, size: float) -> void:
	var visual: MeshInstance3D = _take(_prints)
	var flat: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
	visual.global_transform = Transform3D(flat * Basis.from_scale(Vector3(size, size, 0.12)), place + Vector3.UP * 0.015)
	var look: StandardMaterial3D = visual.material_override
	look.albedo_color.a = 0.75
	var tween: Tween = _restart(visual)
	tween.tween_interval(_PRINT_TIME - 1.5)
	tween.tween_property(look, "albedo_color:a", 0.0, 1.5)
	tween.tween_callback(visual.hide)


func _show_streak(from: Vector3, to: Vector3) -> void:
	if from.distance_squared_to(to) < 0.01:
		return
	var visual: MeshInstance3D = _take(_streaks)
	visual.global_transform = SoulLook.aim(from, to - from, Vector3(0.7, 0.7, from.distance_to(to)))
	var look: ShaderMaterial = visual.material_override
	look.set_shader_parameter("single_strength", 0.9)
	var tween: Tween = _restart(visual)
	tween.tween_property(look, "shader_parameter/single_strength", 0.0, 0.25).from(0.9)
	tween.tween_callback(visual.hide)


func _show_light(at: Vector3) -> void:
	if not _light_limit.claim():
		return
	var light: OmniLight3D = _take(_lights)
	light.global_position = at + Vector3.UP * 1.6
	light.light_energy = 0.0
	var tween: Tween = _restart(light)
	tween.tween_property(light, "light_energy", 1.6, 0.04)
	tween.tween_property(light, "light_energy", 0.0, 0.2)
	tween.tween_callback(light.hide)


func _add(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = SoulLook.show(mesh, material)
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
