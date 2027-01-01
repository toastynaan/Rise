class_name GhostLook
extends Node3D
## The player as a ghost (Afterlife): a body of pale light in place of their
## own, and wisps of it left behind. Visual only.
##
##   leave()     the player is solid again

const _TRAIL: int = 4
const _TRAIL_GAP: float = 0.09
const _FADE: float = 5.0

var player: PlayerController

var _root: Node3D
var _own_body: Node3D
var _bodies: Array[MeshInstance3D] = []
var _looks: Array[ShaderMaterial] = []
var _places: Array[Transform3D] = []
var _wait: float = 0.0
var _walk: float = 0.0
var _shown: float = 0.0
var _is_leaving: bool = false


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_root = player.get_node("VisualRoot") as Node3D
	_own_body = _root.get_node("Body") as Node3D
	_own_body.hide()
	for n in _TRAIL + 1:
		var body: MeshInstance3D = KiLook.body(0.42 if n == 0 else 0.1)
		var look: ShaderMaterial = body.material_override
		look.set_shader_parameter("deep", SoulLook.DEEP)
		look.set_shader_parameter("pale", Color(0.82, 1.0, 0.93))
		look.set_shader_parameter("fray", Vector2(0.0, 0.9))
		look.set_shader_parameter("near_fade", Vector2(0.8, 2.0))
		add_child(body)
		_bodies.append(body)
		_looks.append(look)
		_places.append(_root.global_transform)


func _exit_tree() -> void:
	if is_instance_valid(_own_body):
		_own_body.show()


func leave() -> void:
	_is_leaving = true
	_own_body.show()


func _process(delta: float) -> void:
	_shown = move_toward(_shown, 0.0 if _is_leaving else 1.0, _FADE * delta)
	if _is_leaving and _shown <= 0.0:
		queue_free()
		return
	_walk += player.get_horizontal_speed() * delta * 2.2
	_places[0] = _root.get_global_transform_interpolated()
	_wait -= delta
	if _wait <= 0.0:
		_wait = _TRAIL_GAP
		for n in range(_TRAIL, 0, -1):
			_places[n] = _places[n - 1]
	for n in _bodies.size():
		_bodies[n].visible = _root.visible
		_bodies[n].global_transform = _places[n]
		_looks[n].set_shader_parameter("single_walk", _walk - n * 0.5)
		var strength: float = 1.0 if n == 0 else 0.55 * (1.0 - float(n) / (_TRAIL + 1))
		_looks[n].set_shader_parameter("single_strength", strength * _shown)
