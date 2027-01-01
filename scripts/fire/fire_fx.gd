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
const _BIGGEST_BALL: float = 1.3
const _RINGS: int = 18
const _EMBERS: int = 14
const _LIGHTS: int = 4
const _RING_TIME: float = 0.4
const _LIGHT_TIME: float = 0.22
## A burst smaller than this gets no light, in meters.
const _BIG: float = 2.3
## The most puffs of embers in a second.
const _EMBERS_PER_SECOND: float = 22.0

var _rings: Array[MeshInstance3D] = []
var _embers: Array[GPUParticles3D] = []
var _lights: Array[OmniLight3D] = []
## The next one of each kind to use, by its list.
var _next: Dictionary = {}
var _tweens: Dictionary = {}
var _ember_allowance: float = 4.0


static func burst(source: Node, at: Vector3, radius: float) -> void:
	# A big one is the same ball with a wider ring. Blown up, its plates are
	# all one would see.
	FireBlast.play(source, at, Vector3.ZERO, minf(radius, _BIGGEST_BALL))
	if radius > _BIGGEST_BALL:
		ring(source, at, radius)
		BurntGround.scorch(source, at, radius)
	if radius >= _BIG:
		_find(source)._show_light(at, radius)
		DustClouds.puff(source, at + Vector3.UP * 0.6, minf(radius * 0.4, 1.8), Color(0.13, 0.11, 0.1))


static func ring(source: Node, at: Vector3, radius: float) -> void:
	_find(source)._show_ring(at, radius)


static func pillar(source: Node, at: Vector3, radius: float, height: float, seconds: float) -> void:
	var fx: FireFx = _find(source)
	FireJet.shoot(source, at, radius, height, seconds)
	fx._show_light(at, radius * 2.0 + 1.0)


static func embers(source: Node, at: Vector3) -> void:
	_find(source)._show_embers(at)


static func glow(source: Node, at: Vector3, radius: float, seconds: float) -> void:
	BurntGround.scorch(source, at, radius * 1.3, minf(seconds * 0.4, 1.5))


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
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _RINGS:
		_rings.append(_add_visual(plane, SchoolPaint.ring(Schools.School.FIRE)))
	var spark: Mesh = FireLook.make_spark_mesh(0.07)
	for n in _EMBERS:
		_embers.append(_make_embers(spark))
	for n in _LIGHTS:
		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = Color(1.0, 0.55, 0.2)
		light.visible = false
		add_child(light)
		_lights.append(light)


func _process(delta: float) -> void:
	_ember_allowance = minf(_ember_allowance + _EMBERS_PER_SECOND * delta, 6.0)


func _show_ring(at: Vector3, radius: float) -> void:
	var visual: MeshInstance3D = _take(_rings) as MeshInstance3D
	visual.global_position = Vector3(at.x, _floor_height(at) + 0.13, at.z)
	visual.scale = Vector3(radius, 1.0, radius) * 1.06
	visual.rotation = Vector3(0.0, randf() * TAU, 0.0)
	GroundTilt.lay(visual)
	var material: ShaderMaterial = visual.material_override
	SchoolPaint.start_ring(material, radius)
	var tween: Tween = _restart(visual)
	tween.tween_property(material, "shader_parameter/progress", 1.0, _RING_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(visual.hide)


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
	light.light_energy = 1.3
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
