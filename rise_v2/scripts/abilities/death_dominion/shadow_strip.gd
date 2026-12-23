class_name ShadowStrip
extends Node3D
## One Long Shadow: the player's shadow, stretched over the floor. It starts
## at the player's feet, turns the way the player runs, and keeps everyone in
## it Marked. Set the values and add it to the level.

const _SHADER: Shader = preload("res://shaders/long_shadow.gdshader")
const _GROW_TIME: float = 0.45
const _FADE_TIME: float = 0.5
## How fast it turns after the running player, in radians a second.
const _TURN: float = 1.7
const _MARK_TICKS: int = 8
const _LIFT: float = 0.07

var way: Vector3 = Vector3.FORWARD
var length: float = 12.0
var width: float = 3.6
var seconds: float = 5.0

var _age: float = 0.0
var _tick: int = 0
var _player: PlayerController
var _look: ShaderMaterial


func has_place(place: Vector3) -> bool:
	var offset: Vector3 = RiftSpots.flat(place - global_position)
	var ahead: float = offset.dot(way)
	return ahead > -0.5 and ahead <= length * _get_growth() and absf(offset.cross(way).y) <= width * 0.5


func _ready() -> void:
	_player = PlayerController.find(self)
	DeathDominionRule.of(self).shadows.append(self)
	_look = ShaderMaterial.new()
	_look.shader = _SHADER
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(1.0, 1.0)
	plane.center_offset = Vector3(0.0, 0.0, -0.5)
	var visual: MeshInstance3D = SoulLook.show(plane, _look)
	visual.position.y = _LIFT
	add_child(visual)
	_follow()
	reset_physics_interpolation()


func _exit_tree() -> void:
	var rule: DeathDominionRule = DeathDominionRule.of(_player) if is_instance_valid(_player) and _player.is_inside_tree() else null
	if rule != null:
		rule.shadows.erase(self)


func _physics_process(delta: float) -> void:
	_age += delta
	_tick += 1
	if _age >= seconds:
		queue_free()
		return
	# The way the player wants to go, not where the crowd pushes them.
	var run: Vector3 = RiftSpots.flat(_player.get_move_direction())
	if run.length() > 0.1:
		var turn: float = way.signed_angle_to(run.normalized(), Vector3.UP)
		way = way.rotated(Vector3.UP, clampf(turn, -_TURN * delta, _TURN * delta))
	_follow()
	if _tick % _MARK_TICKS == 0:
		_mark()


func _follow() -> void:
	global_position = _player.global_position
	global_basis = Basis.looking_at(way, Vector3.UP) * Basis.from_scale(Vector3(width, 1.0, length * maxf(_get_growth(), 0.02)))
	_look.set_shader_parameter("strength", clampf((seconds - _age) / _FADE_TIME, 0.0, 1.0))


func _get_growth() -> float:
	return ease(clampf(_age / _GROW_TIME, 0.0, 1.0), 0.4)


func _mark() -> void:
	var marks: MarkRules = MarkRules.find(self)
	for foe in LightningTargets.around(self, global_position + way * length * 0.5, length * 0.5 + width):
		if has_place(foe.get_position()):
			marks.mark_foe(foe)
