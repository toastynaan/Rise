class_name WhiteHole
extends Node3D
## The far side of a Black Hole: a pale round opening in the air that shuts
## after a moment. Visual only.

const _TIME: float = 0.7
const _SIZE: float = 2.3

var _age: float = 0.0
var _look: MeshInstance3D


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_look = VoidLook.make_mouth(true)
	VoidLook.set_value(_look, &"rim_color", Color(0.86, 0.7, 1.0))
	VoidLook.set_value(_look, &"darkness", 0.25)
	add_child(_look)
	_look.basis = Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3(_SIZE, 1.0, _SIZE))


func _process(delta: float) -> void:
	_age += delta
	VoidLook.set_value(_look, &"open", clampf(minf(_age / 0.1, (_TIME - _age) / 0.25), 0.0, 1.0))
	if _age >= _TIME:
		queue_free()
