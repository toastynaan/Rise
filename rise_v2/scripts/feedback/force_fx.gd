class_name ForceFx
extends Node3D
## The short effects of the Force school: shockwaves, domes of bent air
## and flashes of light.
##
##   ForceFx.burst(self, position, radius)         a ring, bent air, dust
##   ForceFx.ring(self, position, radius)          only the ring
##   ForceFx.beam(self, from, to, width)           a pull on something far
##
## The first call makes one node in the level with a few of each. They are
## used in turn, so any number of blasts costs no more than that.
##
## Visual only. See also ForceLook for things that last.

const _GROUP: String = "force_fx"
const _RINGS: int = 16
const _DOMES: int = 6
const _LIGHTS: int = 3
const _BEAMS: int = 30
const _RING_TIME: float = 0.42
const _DOME_GAP: float = 0.12
const _DOME_TIME: float = 0.26
const _BEAM_TIME: float = 0.22
const _LIGHT_TIME: float = 0.2
## A burst smaller than this gets no light, in meters.
const _BIG: float = 2.8
const _RING_SHADER: Shader = preload("res://shaders/force_ring.gdshader")

var _rings: Array[MeshInstance3D] = []
var _domes: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _next_ring: int = 0
var _next_dome: int = 0
var _last_dome: float = -1.0
var _next_light: int = 0
var _beams: Array[MeshInstance3D] = []
var _next_beam: int = 0
var _tweens: Dictionary = {}


## A blast on the floor that reaches `radius`.
static func burst(source: Node, at: Vector3, radius: float) -> void:
	var fx: ForceFx = _find(source)
	fx._show_ring(at, radius)
	fx._show_dome(at, radius)
	if radius >= _BIG:
		fx._show_light(at, radius)
		DustClouds.puff(source, at + Vector3.UP * 0.2, minf(radius * 0.4, 2.2))


static func ring(source: Node, at: Vector3, radius: float) -> void:
	_find(source)._show_ring(at, radius)


static func beam(source: Node, from: Vector3, to: Vector3, width: float) -> void:
	_find(source)._show_beam(from, to, width)


static func _find(source: Node) -> ForceFx:
	var fx: ForceFx = source.get_tree().get_first_node_in_group(_GROUP) as ForceFx
	if fx == null:
		fx = ForceFx.new()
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
		_rings.append(_add_visual(plane, material))
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 16
	for n in _DOMES:
		_domes.append(_add_visual(ball, ForceLook.air(0.05, 0.35)))
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 1.0
	rod.bottom_radius = 0.35
	rod.height = 1.0
	rod.radial_segments = 10
	rod.cap_top = false
	rod.cap_bottom = false
	for n in _BEAMS:
		_beams.append(_add_visual(rod, ForceLook.beam(0.0, 0.0)))
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.85, 0.55)
		light.light_energy = 0.0
		light.visible = false
		add_child(light)
		_lights.append(light)


func _add_visual(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = ForceLook.make_visual(mesh, material)
	visual.visible = false
	add_child(visual)
	return visual


func _show_ring(at: Vector3, radius: float) -> void:
	var visual: MeshInstance3D = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _RINGS
	visual.global_position = at + Vector3.UP * 0.14
	visual.scale = Vector3(radius, 1.0, radius) * 1.06
	visual.rotation = Vector3(0.0, randf() * TAU, 0.0)
	GroundTilt.lay(visual)
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("progress", 0.0)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 1.0, _RING_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(visual.hide)


func _show_dome(at: Vector3, radius: float) -> void:
	# Several bolts often burst together. One dome is enough for them.
	var now: float = Time.get_ticks_msec() / 1000.0
	if radius < _BIG and now - _last_dome < _DOME_GAP:
		return
	_last_dome = now
	var visual: MeshInstance3D = _domes[_next_dome]
	_next_dome = (_next_dome + 1) % _DOMES
	visual.global_position = at + Vector3.UP * 0.2
	visual.scale = Vector3.ONE * radius * 0.25
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("opacity", 1.0)
	# A wide dome fills the view, so it glows less.
	material.set_shader_parameter("glow", clampf(1.1 / radius, 0.12, 0.4))
	var tween: Tween = _restart(visual)
	tween.set_parallel(true)
	var size: Vector3 = Vector3(radius, radius * 0.6, radius) * 0.95
	tween.tween_property(visual, "scale", size, _DOME_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(material, "shader_parameter/opacity", 0.0, _DOME_TIME)
	tween.chain().tween_callback(visual.hide)


func _show_light(at: Vector3, radius: float) -> void:
	var light: OmniLight3D = _lights[_next_light]
	_next_light = (_next_light + 1) % _LIGHTS
	light.global_position = at + Vector3.UP * 1.6
	light.omni_range = radius * 2.0
	light.light_energy = 2.2
	var tween: Tween = _restart(light)
	tween.tween_property(light, "light_energy", 0.0, _LIGHT_TIME)
	tween.tween_callback(light.hide)


## The beam is widest where it takes hold, at `to`.
func _show_beam(from: Vector3, to: Vector3, width: float) -> void:
	if from.distance_squared_to(to) < 0.01:
		return
	var visual: MeshInstance3D = _beams[_next_beam]
	_next_beam = (_next_beam + 1) % _BEAMS
	visual.global_transform = ForceLook.stretch(from, to, width)
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("opacity", 0.8)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/opacity", 0.0, _BEAM_TIME)
	tween.tween_callback(visual.hide)


## Shows a node and stops what it was still doing.
func _restart(visual: Node3D) -> Tween:
	var old: Tween = _tweens.get(visual)
	if old != null:
		old.kill()
	visual.show()
	var tween: Tween = create_tween()
	_tweens[visual] = tween
	return tween
