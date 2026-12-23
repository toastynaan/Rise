class_name EmptySuit
extends Node3D
## The barrier that the player has stepped out of (Afterlife): an empty suit of
## light. Once a second it answers up to 30 enemies near it. After three
## seconds it breaks like a full barrier. Enemies ignore it, and it protects
## nobody. Made by AfterlifeRule.leave_suit().

const TIME: float = 3.0
const MOST: int = 30
const REACH: float = 5.0
const _FIRST: float = 0.4
const _PACE: float = 3.6
const _SEEK: float = 16.0
const _LOOK_TICKS: int = 20
const _PIECES: int = 9

var aegis: AegisRules
## Mythic: it walks at the thickest group.
var walks: bool = false
var yaw: float = 0.0
## Counted for tests.
var answered_count: int = 0

var _left: float = TIME
var _wait: float = _FIRST
var _tick: int = 0
var _goal: Vector3 = Vector3.INF
var _flash: float = 1.0
var _walked: float = 0.0
var _look: ShaderMaterial
var _shell: ShaderMaterial
var _horde: HordeSim


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_horde = HordeSim.find(self)
	var body: MeshInstance3D = AegisLook.body(0.2)
	_look = body.material_override
	_look.set_shader_parameter("near_fade", Vector2(1.2, 3.0))
	add_child(body)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 32
	ball.rings = 16
	_shell = ShaderMaterial.new()
	_shell.shader = preload("res://shaders/aegis_bubble.gdshader")
	var shell: MeshInstance3D = SoulLook.show(ball, _shell)
	shell.scale = Vector3(1.05, 1.3, 1.05)
	shell.position.y = 1.0
	add_child(shell)


func _physics_process(delta: float) -> void:
	_left -= delta
	_wait -= delta
	_tick += 1
	_flash = move_toward(_flash, 0.0, delta * 3.0)
	if walks:
		_walk(delta)
	rotation.y = yaw
	_look.set_shader_parameter("body", 0.2 + 0.4 * _flash)
	_look.set_shader_parameter("single_walk", 1.3 + _walked * 2.4)
	_shell.set_shader_parameter("share", clampf(_left / TIME, 0.15, 1.0))
	_shell.set_shader_parameter("hit_light", _flash)
	if _wait <= 0.0:
		_wait += 1.0
		_answer()
	if _left <= 0.0:
		aegis.burst(global_position, _PIECES)
		Sfx.play(&"breach", -6.0)
		GameEvents.camera_shake_requested.emit(0.3)
		queue_free()


func _answer() -> void:
	_flash = 1.0
	AegisFx.ring(self, global_position, REACH)
	Sfx.play(&"arrow", -8.0)
	var count: int = 0
	for foe in LightningTargets.around(self, global_position, REACH):
		if count >= MOST:
			break
		count += 1
		aegis.answer_foe(foe, RiftSpots.flat(foe.get_position() - global_position).normalized())
	answered_count += count


func _walk(delta: float) -> void:
	if _tick % _LOOK_TICKS == 1:
		_goal = RiftSpots.find_group(_horde, global_position, 0.0, _SEEK)
	if not _goal.is_finite() or RiftSpots.flat_distance(_goal, global_position) < 0.8:
		return
	var way: Vector3 = RiftSpots.flat(_goal - global_position).normalized()
	var to: Vector3 = global_position + way * _PACE * delta
	if _horde.nav.is_walkable_at(to):
		global_position = RiftSpots.on_floor(_horde, to)
		_walked += _PACE * delta
		yaw = lerp_angle(yaw, atan2(-way.x, -way.z), minf(8.0 * delta, 1.0))
