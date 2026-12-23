class_name BottomlessCup
extends Node3D
## The Bottomless Cup, the Mythic step of the Soul Reaver line. A whirlpool of
## blood where The Spilled Cup ended. It drags the crowd in, wounds and Marks
## it, and drinks the Fading. Each one it drinks heals the player.
##
## Made by CupFlood, which sets the values.

const SOURCE: StringName = &"bottomless_cup"
const _TIME: float = 4.0
const _GROW_TIME: float = 0.4
const _PULL: float = 5.5
const _BITE_GAP: float = 0.5
const _DAMAGE_SHARE: float = 0.3
const _HEAL: float = 0.006
const _WISPS: int = 16
const _MOST_SHOWN: int = 6
const _CHURN: float = 2.6
const _POOL_SHADER: Shader = preload("res://shaders/blood_pool.gdshader")

var player: PlayerController
var hit: HitInfo
var radius: float = 5.0

var _age: float = 0.0
var _wait: float = 0.2
var _horde: HordeSim
var _look: ShaderMaterial = ShaderMaterial.new()
var _surface: MeshInstance3D
var _wisps: MultiMesh


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	_look.shader = _POOL_SHADER
	_look.render_priority = 2
	_look.set_shader_parameter("churn", _CHURN)
	_surface = BloodLook.make_visual(plane, _look)
	_surface.position.y = 0.1
	add_child(_surface)
	_wisps = PooledBatch.add_to(self, SoulLook.wisp(), SoulLook.wisp_material(), _WISPS, false)
	Sfx.play(&"well", -2.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age >= _TIME:
		set_physics_process(false)
		_close()
		return
	_horde.pull_circle(global_position, radius * 1.3, _PULL)
	_wait -= delta
	if _wait <= 0.0:
		_wait = _BITE_GAP
		_drink()


func _drink() -> void:
	var bite: HitInfo = SoulRules.make_hit(player, SOURCE, 0.0)
	bite.damage = hit.damage * _DAMAGE_SHARE
	bite.wounds = 1
	Hits.circle(self, global_position, radius, bite)
	var dead: PackedVector3Array = _horde.status.marks.execute_near(global_position, radius, SOURCE)
	player.blood.heal_share(_HEAL * dead.size())
	for n in mini(dead.size(), _MOST_SHOWN):
		BloodFx.draw_in(self, dead[n] + Vector3.UP, player, 0.24, n * 0.04)
	SpilledBlood.of(self).spill(global_position, radius * 0.5)
	BloodFx.ring(self, global_position, radius * 0.6)


func _process(_delta: float) -> void:
	var size: float = smoothstep(0.0, _GROW_TIME, _age) * smoothstep(0.0, _GROW_TIME, _TIME + _GROW_TIME - _age)
	_surface.scale = Vector3(radius, 1.0, radius) * maxf(size, 0.02)
	# Souls ride round on it and sink toward the middle.
	for n in _WISPS:
		var share: float = fmod(_age * 0.45 + float(n) / _WISPS, 1.0)
		var turn: float = n * 2.4 + _age * 2.0 + share * share * 7.0
		var out: float = radius * 0.92 * (1.0 - share) * size
		var place: Vector3 = Vector3(cos(turn) * out, 0.35 + 0.5 * share, sin(turn) * out)
		var way: Vector3 = Vector3(-sin(turn), 0.0, cos(turn)) - place * 0.15
		_wisps.set_instance_transform(n, SoulLook.aim(place, way, Vector3.ONE * 0.8))
		_wisps.set_instance_color(n, SoulLook.TINT)
		_wisps.set_instance_custom_data(n, Color(n * 0.13, 0.7 * smoothstep(0.0, 0.15, share) * smoothstep(1.0, 0.8, share) * size, 0.0, 0.0))
	_wisps.visible_instance_count = _WISPS


func _close() -> void:
	SoulFx.implode(self, global_position, radius)
	var tween: Tween = create_tween()
	tween.tween_property(self, "_age", _TIME + _GROW_TIME, _GROW_TIME)
	tween.tween_callback(queue_free)
