class_name BloodFx
extends Node3D
## The short effects of the Blood school.
##
##   BloodFx.ring(self, place, radius)          a splash over the floor
##   BloodFx.burst(self, place, radius)         the same with spray and light
##   BloodFx.tendril(self, from, to, width)     a string of blood
##   BloodFx.draw_in(self, from, target, size)  a drop that flies to a node
##   BloodFx.mist(self, place, size)
##   BloodFx.spray(self, place, way, size)      drops only
##
## The first call makes one node in the level with a few of each. They are
## used in turn, so any number of effects costs no more than that.
##
## Visual only. See also BloodLook for things that last.

const _GROUP: String = "blood_fx"
const _RINGS: int = 16
const _STREAMS: int = 32
const _DROPS: int = 60
const _LIGHTS: int = 3
const _RINGS_PER_TICK: int = 4
const _RING_TIME: float = 0.4
const _STREAM_TIME: float = 0.28
const _DROP_TIME: float = 0.55
const _LIGHT_TIME: float = 0.25
## A stream hangs in a bow of this many points.
const _STREAM_POINTS: int = 12
const _RING_SHADER: Shader = preload("res://schools/blood/shared/splash_ring.gdshader")

var _rings: Array[MeshInstance3D] = []
var _streams: Array[BloodStrand] = []
var _drops: Array[MeshInstance3D] = []
var _lights: Array[OmniLight3D] = []
var _next_ring: int = 0
var _next_stream: int = 0
var _next_drop: int = 0
var _next_light: int = 0
var _tweens: Dictionary = {}
var _ring_tick: int = 0
var _rings_shown: int = 0
## Per drop: where it left, what it flies to, its age (below 0 it waits)
## and how far it swings out.
var _starts: PackedVector3Array = PackedVector3Array()
var _targets: Array[Node3D] = []
var _ages: PackedFloat32Array = PackedFloat32Array()
var _swings: PackedVector3Array = PackedVector3Array()
var _sizes: PackedFloat32Array = PackedFloat32Array()


static func ring(source: Node, at: Vector3, radius: float) -> void:
	_find(source)._show_ring(at, radius)


static func burst(source: Node, at: Vector3, radius: float) -> void:
	var fx: BloodFx = _find(source)
	if fx._show_ring(at, radius):
		fx._show_light(at, radius)
		BloodSplash.crown(source, at, radius)


static func tendril(source: Node, from: Vector3, to: Vector3, width: float) -> void:
	_find(source)._show_stream(from, to, width)


## `delay` lets the drops of one body follow each other.
static func draw_in(source: Node, from: Vector3, target: Node3D, size: float = 0.2, delay: float = 0.0) -> void:
	_find(source)._send_drop(from, target, size, delay)


static func mist(source: Node, at: Vector3, size: float) -> void:
	DustClouds.puff(source, at, size, BloodLook.MIST)


static func spray(source: Node, at: Vector3, way: Vector3, size: float) -> void:
	var gore: DeathDirector = DeathDirector.find(source)
	if gore != null:
		gore.bursts.fire(at, way, size)


static func _find(source: Node) -> BloodFx:
	var fx: BloodFx = source.get_tree().get_first_node_in_group(_GROUP) as BloodFx
	if fx == null:
		fx = BloodFx.new()
		Level.of(source).add_child(fx)
	return fx


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _RINGS:
		_rings.append(_add_visual(plane, _make_material(_RING_SHADER)))
	for n in _STREAMS:
		var strand: BloodStrand = BloodStrand.make(0.1, 0, 6.0)
		strand.visible = false
		add_child(strand)
		_streams.append(strand)
	var liquid: ShaderMaterial = BloodLook.liquid(0.0, 0.0, 0.4)
	for n in _DROPS:
		_drops.append(_add_visual(BloodLook.get_drop(), liquid))
		_targets.append(null)
	_starts.resize(_DROPS)
	_ages.resize(_DROPS)
	_swings.resize(_DROPS)
	_sizes.resize(_DROPS)
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = BloodLook.LIGHT
		light.visible = false
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	for n in _DROPS:
		if _targets[n] == null:
			continue
		_ages[n] += delta
		var share: float = _ages[n] / _DROP_TIME
		if not is_instance_valid(_targets[n]) or share >= 1.0:
			_targets[n] = null
			_drops[n].hide()
		elif share > 0.0:
			_move_drop(n, share)


## The drops speed up on their way, and stretch as they do.
func _move_drop(n: int, share: float) -> void:
	var goal: Vector3 = _targets[n].global_position + Vector3.UP * 1.1
	var place: Vector3 = _starts[n].lerp(goal, share * share) + _swings[n] * sin(share * PI)
	var way: Vector3 = place - _drops[n].global_position
	_drops[n].show()
	if way.length() > 0.02 and absf(way.normalized().y) < 0.98:
		_drops[n].look_at_from_position(place, place + way)
	else:
		_drops[n].global_position = place
	var size: float = _sizes[n] * (1.0 - 0.4 * share)
	_drops[n].scale = Vector3(size, size, size * (1.5 + 3.0 * share))


func _send_drop(from: Vector3, target: Node3D, size: float, delay: float) -> void:
	var n: int = _next_drop
	_next_drop = (_next_drop + 1) % _DROPS
	_starts[n] = from
	_targets[n] = target
	_ages[n] = -delay
	_swings[n] = Vector3(randf_range(-1.2, 1.2), randf_range(0.6, 2.2), randf_range(-1.2, 1.2))
	_sizes[n] = size
	_drops[n].global_position = from
	_drops[n].hide()


## False if there have been enough in this tick.
func _show_ring(at: Vector3, radius: float) -> bool:
	var tick: int = Engine.get_physics_frames()
	if tick != _ring_tick:
		_ring_tick = tick
		_rings_shown = 0
	_rings_shown += 1
	if _rings_shown > _RINGS_PER_TICK:
		return false
	var visual: MeshInstance3D = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _RINGS
	visual.global_position = at + Vector3.UP * 0.12
	visual.scale = Vector3(radius, 1.0, radius) * 1.07
	visual.rotation = Vector3(0.0, randf() * TAU, 0.0)
	GroundTilt.lay(visual)
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("radius", radius)
	material.set_shader_parameter("seed", randf() * 30.0)
	material.set_shader_parameter("progress", 0.0)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 1.0, _RING_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(visual.hide)
	return true


## It is thickest at `to`.
func _show_stream(from: Vector3, to: Vector3, width: float) -> void:
	if from.distance_squared_to(to) < 0.01:
		return
	var strand: BloodStrand = _streams[_next_stream]
	_next_stream = (_next_stream + 1) % _STREAMS
	strand.half_width = width * 0.75
	var points: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	var hang: float = minf(from.distance_to(to) * 0.08, 0.6)
	for n in _STREAM_POINTS:
		var share: float = float(n) / (_STREAM_POINTS - 1)
		points.append(from.lerp(to, share) + Vector3.DOWN * hang * sin(share * PI))
		widths.append(lerpf(0.3, 1.0, share))
	strand.show_path(points, widths)
	strand.set_torn(0.0)
	var tween: Tween = _restart(strand)
	tween.tween_method(strand.set_torn, 0.0, 1.0, _STREAM_TIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(strand.hide)


func _show_light(at: Vector3, radius: float) -> void:
	var light: OmniLight3D = _lights[_next_light]
	_next_light = (_next_light + 1) % _LIGHTS
	light.global_position = at + Vector3.UP * 1.5
	light.omni_range = maxf(radius * 2.0, 4.0)
	light.light_energy = 2.0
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


func _add_visual(mesh: Mesh, material: Material) -> MeshInstance3D:
	var visual: MeshInstance3D = BloodLook.make_visual(mesh, material)
	visual.visible = false
	add_child(visual)
	return visual


func _make_material(shader: Shader) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	return material
