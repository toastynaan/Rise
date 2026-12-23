class_name AbyssView
extends Node3D
## How a hole of the Devouring Abyss looks: a deep pit in the floor with
## something violet far down, and a rim that turns. The fuller it is, the
## brighter and faster the rim. Visual only.
##
##   show_hole(radius, open, fill)   call it every frame
##   gulp()                          it swallowed something

const _WIDEST: float = 3.0
const _LIFT: float = 0.07
const _DEEP: Color = Color(0.34, 0.12, 0.72)
const _FED: Color = Color(0.2, 0.62, 0.66)

var _pit: MultiMesh
var _rim: MeshInstance3D
var _gulp: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE * _WIDEST * 2.4
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/pit.gdshader")
	material.set_shader_parameter("is_round", true)
	material.set_shader_parameter("half_size", Vector2(_WIDEST, _WIDEST))
	material.set_shader_parameter("depth", 5.0)
	material.set_shader_parameter("earth", Color(0.13, 0.09, 0.2))
	_pit = PooledBatch.add_to(self, sheet, material, 1, false)
	_pit.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3.UP * _LIFT))
	_pit.visible_instance_count = 1
	_rim = VoidLook.make_floor(0.0, 1.6)
	_rim.position.y = _LIFT + 0.03
	add_child(_rim)
	show_hole(0.0, 0.0, 0.0)


func gulp() -> void:
	_gulp = 1.0


func show_hole(radius: float, open: float, fill: float) -> void:
	_gulp = maxf(_gulp - get_process_delta_time() * 4.0, 0.0)
	var wide: float = radius * open
	_pit.set_instance_custom_data(0, Color(wide / _WIDEST, 0.0, 0.0, 0.0))
	# The souls it has eaten glow at the bottom.
	var light: Color = _DEEP.lerp(_FED, fill * 0.45 + _gulp * 0.3) * (0.5 + fill * 0.12 + _gulp * 0.5)
	_pit.set_instance_color(0, light.srgb_to_linear())
	var reach: float = maxf(wide * 1.16 + 0.24 + _gulp * 0.16, 0.01)
	_rim.scale = Vector3(reach, 1.0, reach)
	VoidLook.set_value(_rim, &"fade", open * (0.6 + 0.4 * fill))
	VoidLook.set_value(_rim, &"tint", VoidLook.TINT.lerp(_FED, _gulp * 0.6 + fill * 0.15))
	VoidLook.set_value(_rim, &"sealed", fill)
