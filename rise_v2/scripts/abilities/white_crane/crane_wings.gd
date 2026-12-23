class_name CraneWings
extends Node3D
## Two small wings of ice on the player's back while a kick carries them.
## Made by WhiteCraneRule, which sets `is_open`. Visual only.

const _SPAN: float = 0.95
const _BACK: Vector3 = Vector3(0.0, 1.35, 0.16)

var player: PlayerController
var is_open: bool = false

var _share: float = 0.0
var _time: float = 0.0
var _wings: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	for n in 2:
		var wing: MeshInstance3D = CraneLook.make_wing()
		_wings.append(wing)
		add_child(wing)
	hide()


func _process(delta: float) -> void:
	_time += delta
	_share = move_toward(_share, 1.0 if is_open else 0.0, delta * 7.0)
	visible = _share > 0.02
	if not visible:
		return
	var body: Node3D = player.get_node("VisualRoot")
	var turn: Basis = body.global_basis.orthonormalized()
	global_transform = Transform3D(turn, player.get_global_transform_interpolated().origin + turn * _BACK)
	var lift: float = 0.35 + 0.35 * sin(_time * 9.0)
	for n in 2:
		var side: float = 1.0 if n == 0 else -1.0
		_wings[n].transform = Transform3D(Basis(Vector3.BACK, side * lift) * Basis.from_scale(Vector3(side * _SPAN, _SPAN, _SPAN) * _share), Vector3(side * 0.1, 0.0, 0.0))
