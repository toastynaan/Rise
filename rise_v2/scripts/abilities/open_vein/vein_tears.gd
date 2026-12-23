class_name VeinTears
extends Node3D
## Red tears in the air: the wounds that something goes into or comes out
## of in the Open Vein Fusion. Pooled. Visual only.
##
##   VeinTears.open(self, chest, 1.0)       a tear 2 m high, gone in a blink
##   var tear: MeshInstance3D = VeinTears.make()   one that you open, turn to
##   VeinTears.face(tear)                          the camera and free yourself

const _GROUP: String = "vein_tears"
const _MOST: int = 14
const _TIME: float = 0.42
const _WIDTH: float = 0.62

var _tears: Array[MeshInstance3D] = []
var _ages: PackedFloat32Array = PackedFloat32Array()
var _next: int = 0


static func open(source: Node, place: Vector3, size: float) -> void:
	var tears: VeinTears = source.get_tree().get_first_node_in_group(_GROUP) as VeinTears
	if tears == null:
		tears = VeinTears.new()
		Level.of(source).add_child(tears)
	tears._show(place, size)


## A red mouth 2 m wide and high. Set "open" from 0 to 1 with VoidLook.
static func make() -> MeshInstance3D:
	var tear: MeshInstance3D = VoidLook.make_mouth(true)
	VoidLook.set_value(tear, &"rim_color", Color(0.72, 0.0, 0.03))
	VoidLook.set_value(tear, &"core_color", Color(1.0, 0.16, 0.14))
	VoidLook.set_value(tear, &"rim_width", 0.17)
	VoidLook.set_value(tear, &"darkness", 0.9)
	VoidLook.set_value(tear, &"open", 0.0)
	return tear


## Turns it so that the camera sees it from the front.
static func face(tear: Node3D) -> void:
	var camera: Camera3D = tear.get_viewport().get_camera_3d()
	if camera != null:
		tear.rotation = Vector3(0.0, camera.global_rotation.y, 0.0)


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for n in _MOST:
		var tear: MeshInstance3D = make()
		tear.visible = false
		add_child(tear)
		_tears.append(tear)
		_ages.append(1.0)


func _process(delta: float) -> void:
	for n in _MOST:
		if _ages[n] >= 1.0:
			continue
		_ages[n] += delta / _TIME
		if _ages[n] >= 1.0:
			_tears[n].hide()
			continue
		VoidLook.set_value(_tears[n], &"open", minf(_ages[n] * 6.0, (1.0 - _ages[n]) * 1.8))


func _show(place: Vector3, size: float) -> void:
	var tear: MeshInstance3D = _tears[_next]
	_ages[_next] = 0.0
	_next = (_next + 1) % _MOST
	tear.global_position = place
	face(tear)
	# One right beside the player stays small, or it hides them.
	var room: float = lerpf(0.45, 1.0, ClearView.get_room(self, place, 0.7, 2.4))
	tear.scale = Vector3(_WIDTH, 1.0, 1.0) * size * room
	VoidLook.set_value(tear, &"open", 0.02)
	tear.show()
