class_name WaterSheet
extends MeshInstance3D
## A sheet of water that is thrown out and up, as a crown around a place. It flies, falls
## and tears by itself. Visual only.
##
##   WaterSheet.crown(self, place, 1.5, 1.2)                   how far out, how high
##   WaterSheet.burst(self, place, way, 0.5)                   off a body that was hit

const _SHADER: Shader = preload("res://schools/water/shared/sheet.gdshader")
const _COLUMNS: int = 88
const _ROWS: int = 14
const _GROUP: String = "water_sheets"
## With more than this many at once, new ones are left out.
const _MOST: int = 36

var _seconds: float = 0.5
var _age: float = 0.0


static func crown(source: Node, place: Vector3, out: float, height: float, seconds: float = 0.55, delay: float = 0.0) -> void:
	_throw(source, place, GroundTilt.get_basis(source, place), Vector3(out * 0.22, out, height), seconds, delay)


## A small crown that opens against the blow, in the air.
static func burst(source: Node, place: Vector3, way: Vector3, size: float, is_dark: bool = false) -> void:
	var up: Vector3 = (Vector3.UP * 1.2 - way.normalized()).normalized()
	_throw(source, place, Basis(Quaternion(Vector3.UP, up)), Vector3(size * 0.15, size, size * 0.9), 0.3, 0.0, is_dark)


static func _throw(source: Node, place: Vector3, turn: Basis, size: Vector3, seconds: float, delay: float, is_dark: bool = false) -> void:
	if source.get_tree().get_node_count_in_group(_GROUP) >= _MOST:
		return
	var sheet: WaterSheet = WaterSheet.new()
	WaterGrid.show(sheet, _SHADER, _COLUMNS, _ROWS)
	sheet._seconds = seconds
	sheet._age = -delay
	sheet.visible = delay <= 0.0
	sheet.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sheet.add_to_group(_GROUP)
	sheet.set_instance_shader_parameter(&"shape", Vector4(size.x, size.y, size.z, randf()))
	sheet.set_instance_shader_parameter(&"dark", float(is_dark))
	sheet.set_instance_shader_parameter(&"life", 0.0)
	Level.of(source).add_child(sheet)
	sheet.global_transform = Transform3D(turn, place)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _seconds:
		queue_free()
	elif _age >= 0.0:
		visible = true
		set_instance_shader_parameter(&"life", _age / _seconds)
