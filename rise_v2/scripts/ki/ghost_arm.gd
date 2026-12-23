class_name GhostArm
extends Node3D
## One arm of light: it shoots from a shoulder to a target and is gone.
## Pooled by KiFx. Visual only.

const _OUT: float = 0.05
const _HOLD: float = 0.07
const _BACK: float = 0.1

var _forearm: MeshInstance3D
var _hand: MeshInstance3D
var _look: ShaderMaterial
var _tween: Tween


func _init() -> void:
	_look = KiLook.ghost(0.3)
	_forearm = SoulLook.show(KiLook.arm(), _look)
	_hand = SoulLook.show(KiLook.fist(), _look)
	add_child(_forearm)
	add_child(_hand)
	hide()


func punch(from: Vector3, to: Vector3, size: float, is_heavy: bool) -> void:
	if from.distance_squared_to(to) < 0.01:
		return
	global_transform = SoulLook.aim(from, to - from, Vector3.ONE)
	_look.set_shader_parameter("body", 0.8 if is_heavy else 0.55)
	_look.set_shader_parameter("pale", Color.WHITE if is_heavy else KiLook.PALE)
	_hand.scale = Vector3.ONE * size
	_set_reach(0.15, size)
	show()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	var length: float = from.distance_to(to)
	_tween.tween_method(_set_reach.bind(size), length * 0.35, length, _OUT)
	_tween.tween_interval(_HOLD * (2.0 if is_heavy else 1.0))
	_tween.tween_method(_fade, 1.0, 0.0, _BACK)
	_tween.tween_callback(hide)


func _set_reach(length: float, size: float) -> void:
	_look.set_shader_parameter("single_strength", 1.0)
	_forearm.scale = Vector3(size * 0.8, size * 0.8, maxf(length, 0.05))
	_hand.position.z = -length


func _fade(strength: float) -> void:
	_look.set_shader_parameter("single_strength", strength)
