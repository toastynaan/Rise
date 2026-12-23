class_name GripHand
extends Node3D
## The hand of light of Iron Grip. It floats beside the player, shoots out to
## the arm it catches and stays closed on it. Visual only.
##
##   wait(), hold(foe, seconds), leave()

const _SIDE: Vector3 = Vector3(0.85, 1.25, -0.1)
const _WAIT_SIZE: float = 0.75
const _HOLD_SIZE: float = 1.25
const _FADE: float = 6.0
const _FLY: float = 18.0

var player: PlayerController

var _foe: Foe
var _left: float = 0.0
var _is_shown: bool = false
var _shown: float = 0.0
var _size: float = _WAIT_SIZE
var _place: Vector3
var _open: MeshInstance3D
var _closed: MeshInstance3D
var _look: ShaderMaterial


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = AegisLook.ghost(0.5)
	_look.set_shader_parameter("near_fade", Vector2(0.8, 2.0))
	_open = SoulLook.show(KiLook.palm(), _look)
	_closed = SoulLook.show(KiLook.fist(), _look)
	add_child(_open)
	add_child(_closed)
	_place = _get_rest()


func wait() -> void:
	_foe = null
	_is_shown = true


func hold(foe: Foe, seconds: float) -> void:
	_foe = foe
	_left = seconds
	_is_shown = true


func leave() -> void:
	_is_shown = false


func _get_rest() -> Vector3:
	return (player.get_node("VisualRoot") as Node3D).get_global_transform_interpolated() * _SIDE


func _process(delta: float) -> void:
	var goal: Vector3 = _get_rest() + Vector3.UP * sin(Time.get_ticks_msec() * 0.004) * 0.06
	var way: Vector3 = player.get_facing_direction()
	var size: float = _WAIT_SIZE
	if _foe != null:
		_left -= delta
		size = _HOLD_SIZE
		if _foe.get_boss() != null:
			size *= 1.4
		var place: Vector3 = _foe.get_position()
		way = RiftSpots.flat(place - player.global_position).normalized()
		var edge: float = 0.6 if _foe.get_boss() == null else _foe.get_boss().radius
		goal = place - way * edge + Vector3.UP * 1.45
		if _left <= 0.0:
			_foe = null
			_is_shown = false
	_shown = move_toward(_shown, 1.0 if _is_shown else 0.0, _FADE * delta)
	visible = _shown > 0.0
	if not visible:
		_place = _get_rest()
		_size = _WAIT_SIZE
		return
	var weight: float = 1.0 - exp(-_FLY * delta)
	_place = _place.lerp(goal, weight)
	_size = lerpf(_size, size, weight)
	_open.visible = _foe == null
	_closed.visible = _foe != null
	_open.global_transform = SoulLook.aim(_place, way, Vector3.ONE * _size)
	_closed.global_transform = SoulLook.aim(_place, way, Vector3.ONE * _size * 2.4)
	_look.set_shader_parameter("single_strength", _shown)
