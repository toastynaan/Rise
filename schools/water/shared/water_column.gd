class_name WaterColumn
extends MeshInstance3D
## A geyser. It shoots up by itself and stands until it is let go. Visual only.
##
##   var column: WaterColumn = WaterColumn.make(1.1, 3.0)    radius, height
##   add_child(column)
##   column.let_go(0.35)                                     it falls

const _SHADER: Shader = preload("res://schools/water/shared/column.gdshader")
const _COLUMNS: int = 48
const _ROWS: int = 44
const _RISES: float = 0.16


static func make(radius: float, height: float) -> WaterColumn:
	var column: WaterColumn = WaterColumn.new()
	WaterGrid.show(column, _SHADER, _COLUMNS, _ROWS)
	column.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	column.set_instance_shader_parameter(&"shape", Vector3(radius, height, randf()))
	column.set_instance_shader_parameter(&"risen", 0.0)
	column.set_instance_shader_parameter(&"fallen", 0.0)
	return column


func _ready() -> void:
	create_tween().tween_method(_set_risen, 0.05, 1.0, _RISES).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func let_go(seconds: float) -> void:
	if get_parent() != Level.of(self):
		reparent(Level.of(self))
	var tween: Tween = create_tween()
	tween.tween_method(_set_fallen, 0.0, 1.0, seconds)
	tween.tween_callback(queue_free)


func _set_risen(share: float) -> void:
	set_instance_shader_parameter(&"risen", share)


func _set_fallen(share: float) -> void:
	set_instance_shader_parameter(&"fallen", share)
