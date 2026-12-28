class_name MannequinDisplay
extends MeshInstance3D
## Shows one standing mannequin. Used for rivals. The six bosses have bodies of
## their own, see BossRig.
##
## Attach to a MeshInstance3D. The mesh is built when the scene starts.

const MANNEQUIN_SHADER: Shader = preload("res://shaders/mannequin.gdshader")

## How white the body goes when hit. 1 is pure white.
const _FLASH_STRENGTH: float = 0.4

## Building it takes about 10 ms, so all of them share one. Never change it.
static var _shared_mesh: ArrayMesh

@export var tint: Color = Color(0.5, 0.43, 0.35)

var _material: ShaderMaterial = ShaderMaterial.new()
var _flash_left: float = 0.0
var _missing_bits: int = 0
var _ice_bits: int = 0


func _ready() -> void:
	if _shared_mesh == null:
		_shared_mesh = MannequinMesh.build(MannequinSpec.ALL_PARTS)
	mesh = _shared_mesh
	_material.shader = MANNEQUIN_SHADER
	_material.set_shader_parameter("use_single_tint", true)
	material_override = _material
	refresh_tint()
	set_process(false)


func _process(delta: float) -> void:
	_flash_left -= delta
	_paint(&"single_flash", clampf(_flash_left / MannequinSpec.FLASH_TIME, 0.0, 1.0) * _FLASH_STRENGTH)
	if _flash_left <= 0.0:
		set_process(false)


## Call after changing `tint` from code.
func refresh_tint() -> void:
	_paint(&"single_tint", tint)


## Hides limbs and lays bare open armor sides. See `missing` in HordeAgents.
func show_missing(bits: int) -> void:
	_missing_bits = bits
	_paint(&"single_missing", _missing_bits | _ice_bits)


## Covers the body with ice. See IceRules.
func show_ice(bits: int) -> void:
	if bits != _ice_bits:
		_ice_bits = bits
		show_missing(_missing_bits)


## Every change of the material goes through here. BossRig has many.
func _paint(property: StringName, value: Variant) -> void:
	_material.set_shader_parameter(property, value)


## A short white flash, for when the body is hit.
func flash() -> void:
	_flash_left = MannequinSpec.FLASH_TIME
	set_process(true)
