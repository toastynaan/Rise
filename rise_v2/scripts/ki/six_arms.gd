class_name SixArms
extends Node3D
## The four ghost arms that wait behind the player's shoulders. Flurry adds
## it at Legendary and strikes with them. Visual only.

const _SHOULDERS: Array[Vector3] = [Vector3(0.38, 1.6, 0.2), Vector3(0.4, 1.25, 0.2), Vector3(-0.4, 1.25, 0.2), Vector3(-0.38, 1.6, 0.2)]
const _TIPS: Array[Vector3] = [Vector3(0.95, 2.05, 0.1), Vector3(1.05, 1.2, 0.1), Vector3(-1.05, 1.2, 0.1), Vector3(-0.95, 2.05, 0.1)]

var player: PlayerController

var _time: float = 0.0
var _arms: Array[MeshInstance3D] = []
var _hands: Array[MeshInstance3D] = []


## Where arm `n` grows from, seen from the player's feet.
static func get_shoulder(n: int, facing: Vector3) -> Vector3:
	return Basis.looking_at(facing, Vector3.UP) * _SHOULDERS[n % _SHOULDERS.size()]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var look: ShaderMaterial = KiLook.ghost(0.16)
	for n in _SHOULDERS.size():
		_arms.append(SoulLook.show(KiLook.arm(), look))
		_hands.append(SoulLook.show(KiLook.fist(), look))
		add_child(_arms[n])
		add_child(_hands[n])


func _process(delta: float) -> void:
	_time += delta
	var body: Node3D = player.get_node("VisualRoot")
	visible = body.visible
	global_transform = Transform3D(body.global_basis.orthonormalized(), player.get_global_transform_interpolated().origin)
	for n in _arms.size():
		var tip: Vector3 = _TIPS[n] + Vector3(0.0, sin(_time * 2.4 + n * 1.7) * 0.06, cos(_time * 2.0 + n) * 0.05)
		var way: Vector3 = tip - _SHOULDERS[n]
		_arms[n].transform = SoulLook.aim(_SHOULDERS[n], way, Vector3(0.8, 0.8, way.length()))
		_hands[n].transform = SoulLook.aim(tip, Vector3.FORWARD, Vector3.ONE * 0.85)
