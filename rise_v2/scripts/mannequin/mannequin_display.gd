class_name MannequinDisplay
extends MeshInstance3D
## Shows one standing mannequin. Used for the player's placeholder body and
## for bosses.
##
## Attach to a MeshInstance3D. The mesh is built when the scene starts.

const MANNEQUIN_SHADER: Shader = preload("res://shaders/mannequin.gdshader")

## How white the body goes when hit. 1 is pure white.
const _FLASH_STRENGTH: float = 0.4

@export var tint: Color = Color(0.9, 0.82, 0.6)

var _material: ShaderMaterial = ShaderMaterial.new()
var _flash_left: float = 0.0


func _ready() -> void:
	mesh = MannequinMesh.build(MannequinSpec.ALL_PARTS)
	_material.shader = MANNEQUIN_SHADER
	_material.set_shader_parameter("use_single_tint", true)
	material_override = _material
	refresh_tint()
	set_process(false)


func _process(delta: float) -> void:
	_flash_left -= delta
	_material.set_shader_parameter("single_flash", clampf(_flash_left / MannequinSpec.FLASH_TIME, 0.0, 1.0) * _FLASH_STRENGTH)
	if _flash_left <= 0.0:
		set_process(false)


## Call after changing `tint` from code.
func refresh_tint() -> void:
	_material.set_shader_parameter("single_tint", tint)


## A short white flash, for when the body is hit.
func flash() -> void:
	_flash_left = MannequinSpec.FLASH_TIME
	set_process(true)
