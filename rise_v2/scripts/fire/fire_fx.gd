class_name FireFx
extends Node3D
## The short effects of the Fire school.
##
##   FireFx.burst(self, place, radius)            a ball of fire that breaks
##                                                up, ring, embers, scorch
##   FireFx.ring(self, place, radius)             only the ring
##   FireFx.pillar(self, place, radius, height, seconds)
##   FireFx.embers(self, place)                   a puff of sparks
##   FireFx.glow(self, place, radius, seconds)    the floor heats up
##
## The first call makes one node in the level with a few of each. They are
## used in turn, and calls that come too fast are skipped. Visual only.

const _GROUP: String = "fire_fx"
const _BALLS: int = 18
const _RINGS: int = 18
const _PILLARS: int = 16
const _EMBERS: int = 14
const _LIGHTS: int = 4
const _MARKS: int = 48
const _BALL_TIME: float = 0.34
const _RING_TIME: float = 0.4
const _LIGHT_TIME: float = 0.22
const _MARK_TIME: float = 7.0
## A burst smaller than this gets no light, in meters.
const _BIG: float = 2.3
## The most puffs of embers in a second.
const _EMBERS_PER_SECOND: float = 22.0
const _RING_SHADER: Shader = preload("res://shaders/force_ring.gdshader")
const _RING_COLOR: Color = Color(1.0, 0.36, 0.07)

var _balls: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _pillars: Array[MeshInstance3D] = []
var _embers: Array[GPUParticles3D] = []
var _lights: Array[OmniLight3D] = []
## The next one of each kind to use, by its list.
var _next: Dictionary = {}
var _tweens: Dictionary = {}
var _ember_allowance: float = 4.0
var _marks: MultiMeshInstance3D
var _mark_buffer: PackedFloat32Array = PackedFloat32Array()
## Scorched floor: [place, radius, age, seconds, glow, seed].
var _mark_list: Array[Array] = []


static func burst(source: Node, at: Vector3, radius: float) -> void:
	var fx: FireFx = _find(source)
	fx._show_ball(at, radius)
	fx._show_ring(at, radius)
	fx._show_embers(at)
	fx._add_mark(at, radius * 0.75, _MARK_TIME, 0.9)
	if radius >= _BIG:
		fx._show_light(at, radius)
		DustClouds.puff(source, at + Vector3.UP * 0.6, minf(radius * 0.4, 1.8), Color(0.13, 0.11, 0.1))


static func ring(source: Node, at: Vector3, radius: float) -> void:
	_find(source)._show_ring(at, radius)


static func pillar(source: Node, at: Vector3, radius: float, height: float, seconds: float) -> void:
	var fx: FireFx = _find(source)
	fx._show_pillar(at, radius, height, seconds, 0.0)
	fx._show_pillar(at, radius * 0.5, height * 1.12, seconds, 1.0)
	fx._show_ring(at, radius * 1.7)
	fx._show_embers(at + Vector3.UP * 1.2)
	fx._show_light(at, radius * 2.0 + 1.0)
	fx._add_mark(at, radius * 1.4, _MARK_TIME, 1.3)


static func embers(source: Node, at: Vector3) -> void:
	_find(source)._show_embers(at)


static func glow(source: Node, at: Vector3, radius: float, seconds: float) -> void:
	_find(source)._add_mark(at, radius, seconds, 2.0)


static func _find(source: Node) -> FireFx:
	var fx: FireFx = source.get_tree().get_first_node_in_group(_GROUP) as FireFx
	if fx == null:
		fx = FireFx.new()
		Level.of(source).add_child(fx)
	return fx


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _BALLS:
		var blast: ShaderMaterial = FireLook.ball()
		blast.set_shader_parameter("blast", 1.0)
		_balls.append(_add_visual(FireLook.sphere(), blast))
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _RINGS:
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _RING_SHADER
		material.set_shader_parameter("tint", _RING_COLOR)
		material.set_shader_parameter("core_color", Vector3(1.0, 0.55, 0.16))
		_rings.append(_add_visual(plane, material))
	for n in _PILLARS:
		_pillars.append(_add_visual(FireLook.tube(), FireLook.wall(7.0, 1.5)))
	var spark: Mesh = FireLook.make_spark_mesh(0.07)
	for n in _EMBERS:
		_embers.append(_make_embers(spark))
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.visible = false
		add_child(light)
		_lights.append(light)
	_marks = FirePatchesView.make_floor(_MARKS)
	_mark_buffer.resize(_MARKS * 16)
	add_child(_marks)


func _process(delta: float) -> void:
	_ember_allowance = minf(_ember_allowance + _EMBERS_PER_SECOND * delta, 6.0)
	var shown: int = 0
	for n in range(_mark_list.size() - 1, -1, -1):
		var mark: Array = _mark_list[n]
		mark[2] += delta
		var share: float = mark[2] / float(mark[3])
		if share >= 1.0:
			_mark_list.remove_at(n)
			continue
		# The glow goes first. The soot stays a while.
		var heat: float = float(mark[4]) * pow(1.0 - share, 4.0) * minf(mark[2] / 0.08, 1.0)
		FirePatchesView.write_floor(_mark_buffer, shown, mark[0], mark[1], mark[5], heat, (1.0 - share) * 0.75, 0.0)
		shown += 1
	if shown > 0:
		_marks.multimesh.buffer = _mark_buffer
	_marks.multimesh.visible_instance_count = shown


func _add_mark(at: Vector3, radius: float, seconds: float, heat: float) -> void:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.nav.is_walkable_at(at):
		return
	if _mark_list.size() >= _MARKS:
		_mark_list.remove_at(0)
	_mark_list.append([Vector3(at.x, horde.nav.height_at(at) - 0.015, at.z), radius, 0.0, seconds, heat, randf()])


func _show_ball(at: Vector3, radius: float) -> void:
	var visual: MeshInstance3D = _take(_balls) as MeshInstance3D
	visual.global_position = at
	visual.scale = Vector3.ONE * radius * 0.3
	visual.rotation.y = randf() * TAU
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("burnt", 0.0)
	# A wide ball fills the view, so it is less bright.
	material.set_shader_parameter("brightness", clampf(2.2 / radius, 0.55, 1.15))
	var tween: Tween = _restart(visual).set_parallel(true)
	tween.tween_property(visual, "scale", Vector3(radius, radius * 0.8, radius) * 0.66, _BALL_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(visual, "global_position:y", at.y + radius * 0.3, _BALL_TIME)
	tween.tween_property(material, "shader_parameter/burnt", 1.0, _BALL_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.chain().tween_callback(visual.hide)


func _show_ring(at: Vector3, radius: float) -> void:
	var visual: MeshInstance3D = _take(_rings) as MeshInstance3D
	visual.global_position = Vector3(at.x, _floor_height(at) + 0.13, at.z)
	visual.scale = Vector3(radius, 1.0, radius) * 1.06
	visual.rotation = Vector3(0.0, randf() * TAU, 0.0)
	GroundTilt.lay(visual)
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("progress", 0.0)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 1.0, _RING_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(visual.hide)


## A column that shoots up, stands for `seconds` and thins out. A `core` of
## 1 is the bright middle.
func _show_pillar(at: Vector3, radius: float, height: float, seconds: float, core: float) -> void:
	var visual: MeshInstance3D = _take(_pillars) as MeshInstance3D
	var material: ShaderMaterial = visual.material_override
	material.set_shader_parameter("girth", 5.0 + radius * 3.0)
	material.set_shader_parameter("speed", 3.4)
	material.set_shader_parameter("fullness", 0.55 + 0.45 * core)
	material.set_shader_parameter("brightness", 0.75 + 0.2 * core)
	material.set_shader_parameter("opacity", 1.0)
	visual.global_position = at
	visual.scale = Vector3(radius * 0.7, 0.3, radius * 0.7)
	var tween: Tween = _restart(visual)
	tween.tween_method(_stretch_pillar.bind(visual, at, radius, height), 0.05, 1.0, 0.13).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(maxf(seconds - 0.4, 0.05))
	tween.set_parallel(true)
	tween.tween_property(material, "shader_parameter/opacity", 0.0, 0.3)
	tween.tween_property(visual, "scale:x", radius * 0.45, 0.3)
	tween.tween_property(visual, "scale:z", radius * 0.45, 0.3)
	tween.chain().tween_callback(visual.hide)


func _stretch_pillar(share: float, visual: MeshInstance3D, at: Vector3, radius: float, height: float) -> void:
	visual.scale = Vector3(radius * lerpf(0.6, 1.0, share), height * share, radius * lerpf(0.6, 1.0, share))
	visual.global_position = at + Vector3.UP * height * share * 0.5


func _show_embers(at: Vector3) -> void:
	if _ember_allowance < 1.0:
		return
	_ember_allowance -= 1.0
	var emitter: GPUParticles3D = _take(_embers) as GPUParticles3D
	emitter.global_position = at
	emitter.restart()
	emitter.emitting = true


func _show_light(at: Vector3, radius: float) -> void:
	var light: OmniLight3D = _take(_lights) as OmniLight3D
	light.global_position = at + Vector3.UP * 1.6
	light.omni_range = radius * 2.0 + 2.0
	light.light_energy = 3.0
	var tween: Tween = _restart(light)
	tween.tween_property(light, "light_energy", 0.0, _LIGHT_TIME)
	tween.tween_callback(light.hide)


func _floor_height(at: Vector3) -> float:
	var horde: HordeSim = HordeSim.find(self)
	if horde == null or not horde.nav.is_walkable_at(at):
		return at.y
	return horde.nav.height_at(at)


## The next one of a list, in turn.
func _take(list: Array) -> Node3D:
	var key: int = list[0].get_instance_id()
	var place: int = _next.get(key, 0)
	_next[key] = (place + 1) % list.size()
	return list[place]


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
	var visual: MeshInstance3D = FireLook.make_visual(mesh, material)
	visual.visible = false
	add_child(visual)
	return visual


func _make_embers(spark: Mesh) -> GPUParticles3D:
	var emitter: GPUParticles3D = GPUParticles3D.new()
	emitter.process_material = FireLook.make_spark_process(0.4, 6.0, 75.0)
	emitter.draw_pass_1 = spark
	emitter.amount = 16
	emitter.lifetime = 1.1
	emitter.one_shot = true
	emitter.explosiveness = 0.9
	emitter.emitting = false
	emitter.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitter.visibility_aabb = AABB(Vector3.ONE * -6.0, Vector3.ONE * 12.0)
	add_child(emitter)
	return emitter
