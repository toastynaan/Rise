class_name WorldWound
extends Node3D
## The Wound in the World: a long red tear that hangs high in the direction
## the camera looked, and drips, for as long as every wound is a door. Visual
## only: OpenVeinRule does the work.

const _AHEAD: float = 15.0
const _HEIGHT: float = 6.3
const _SIZE: Vector2 = Vector2(6.0, 1.35)
const _OPEN_TIME: float = 0.4
const _DRIP_GAP: float = 0.3

var player: PlayerController
var time_left: float = 8.0

var _age: float = 0.0
var _drip_wait: float = 0.0
var _tear: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tear = VeinTears.make()
	VoidLook.set_value(_tear, &"rim_width", 0.12)
	add_child(_tear)
	var ahead: Vector3 = SkillAim.get_flat_direction(player)
	global_position = player.global_position + ahead * _AHEAD + Vector3.UP * _HEIGHT
	look_at(global_position - ahead)
	_tear.scale = Vector3(_SIZE.x, _SIZE.y, 1.0)
	GameEvents.camera_shake_requested.emit(0.5)
	Sfx.play(&"blast", -3.0)


func _process(delta: float) -> void:
	_age += delta
	time_left -= delta
	if time_left <= 0.0:
		queue_free()
		return
	var open: float = clampf(minf(_age / _OPEN_TIME, time_left / _OPEN_TIME), 0.0, 1.0)
	VoidLook.set_value(_tear, &"open", open * (0.92 + 0.08 * sin(_age * 5.0)))
	_drip_wait -= delta
	if _drip_wait <= 0.0:
		_drip_wait = _DRIP_GAP
		var side: Vector3 = global_basis.x * randf_range(-0.7, 0.7) * _SIZE.x
		BloodFx.spray(self, global_position + side + Vector3.DOWN * 0.7, Vector3.DOWN, 0.9)
