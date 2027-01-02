class_name SpikePatch
extends Node3D
## One thicket of Blood Spikes: a small pool opens, and hard spikes shoot up out of
## it through everyone who stands there.
##
## Made in code by blood_spikes.gd: set the values below and add it to the level at
## its place on the floor.

const _WARN_TIME: float = 0.13
const _POOL_SHADER: Shader = preload("res://shaders/blood_pool.gdshader")
const _HANG_HEIGHT: float = 1.0
const _HANG_LANDING: float = 6.0

var hit: HitInfo
## Glass Garden: what the splinters deal when it breaks. Null for none.
var break_hit: HitInfo
var break_radius: float = 2.2
var radius: float = 1.0
var size: float = 1.0
var stays: float = 0.9
var delay: float = 0.0
## Light enemies are lifted off their feet.
var hoists: bool = false

var _age: float = 0.0
var _is_up: bool = false
var _has_broken: bool = false
var _pool: MeshInstance3D
var _material: ShaderMaterial = ShaderMaterial.new()
var _horde: HordeSim


func _ready() -> void:
	_horde = HordeSim.find(self)
	_age = -delay
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_material.shader = _POOL_SHADER
	_material.render_priority = 2
	_pool = BloodLook.make_visual(plane, _material)
	_pool.position.y = 0.08
	_pool.scale = Vector3.ONE * 0.01
	add_child(_pool)


func _process(_delta: float) -> void:
	var ends: float = _WARN_TIME + stays + 0.25
	var share: float = smoothstep(0.0, _WARN_TIME, _age) * smoothstep(0.0, 0.25, ends - _age)
	_pool.scale = Vector3(radius, 1.0, radius) * 1.05 * maxf(share, 0.01)
	_material.set_shader_parameter("opacity", share)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _WARN_TIME and not _is_up:
		_is_up = true
		_shoot_up()
	if break_hit != null and not _has_broken and _age >= _WARN_TIME + stays:
		_has_broken = true
		Hits.circle(self, global_position, break_radius, break_hit)
		BloodSplash.shatter(self, global_position + Vector3.UP * 0.8, Vector3.UP, 14, 0.34)
		Sfx.play(&"impact", -10.0)
	if _age >= _WARN_TIME + stays + 0.25:
		queue_free()


func _shoot_up() -> void:
	SpikeBurst.thicket(self, global_position, size, stays)
	Hits.circle(self, global_position, radius, hit)
	BloodSplash.crown(self, global_position, radius * 0.8)
	SpilledBlood.of(self).spill(global_position, 0.5)
	if not hoists:
		return
	for index in _horde.query_circle(global_position, radius):
		if not _horde.is_agent_heavy(index):
			_horde.bodies.hang(index, _HANG_HEIGHT * size, stays, _HANG_LANDING, hit.source)
