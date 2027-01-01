class_name HazardPool
extends Node3D
## Ground that burns for a while. It hurts whoever stands in it. Jump over it
## or go around.
##
## Made in code with HazardPool.spawn(). It frees itself. The fire has its own
## colour, and an edge in the danger colour, so that it is never mistaken for
## the player's.

const _BEAT: float = 0.45
## Feet higher than this are clear of it.
const _CLEAR_HEIGHT: float = 0.55
const _SHADER: Shader = preload("res://shaders/hazard_pool.gdshader")
const _LAVA: Color = Color("ff6a1c")

var _radius: float
var _time_left: float
var _damage: float
var _wait: float = 0.35
var _player: PlayerController
var _material: ShaderMaterial = ShaderMaterial.new()


static func spawn(level: Node, place: Vector3, radius: float, seconds: float, damage: float, color: Color = _LAVA) -> HazardPool:
	var pool: HazardPool = HazardPool.new()
	pool._radius = radius
	pool._time_left = seconds
	pool._damage = damage
	pool._build(color)
	level.add_child(pool)
	pool.global_position = place + Vector3.UP * 0.06
	GroundTilt.lay(pool)
	return pool


func _ready() -> void:
	_player = PlayerController.find(self)


func _physics_process(delta: float) -> void:
	delta *= EnemyAttacks.tempo
	_time_left -= delta
	_wait -= delta
	_material.set_shader_parameter("life", clampf(_time_left / 0.8, 0.0, 1.0))
	if _time_left <= 0.0:
		queue_free()
		return
	if _wait > 0.0 or _player == null or _time_left < 0.4 or EnemyAttacks.passes_under:
		return
	if EnemyAttacks.is_in_circle(_player.global_position, global_position, _radius * 0.92, _CLEAR_HEIGHT):
		_wait = _BEAT
		EnemyAttacks.strike_player(self, _player, _damage * EnemyAttacks.damage_scale)


func _build(color: Color) -> void:
	var disc: PlaneMesh = PlaneMesh.new()
	disc.size = Vector2.ONE * _radius * 2.0
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = disc
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_material.shader = _SHADER
	_material.set_shader_parameter("lava", color)
	_material.set_shader_parameter("edge", UiKit.DANGER)
	_material.set_shader_parameter("seed", randf() * 40.0)
	mesh.material_override = _material
	add_child(mesh)
