class_name SnowboundLook
extends RisenLook
## How the Snowbound looks from moment to moment: the cold light on the edges of
## his sheet, which grows with his power, and eyes that blink. His eyes shut for
## good when he dies.
##
## In the place of RisenLook: a child of RisenBody, named "Look".

const _SHADER: Shader = preload("res://shaders/snowbound/snowbound_body.gdshader")
const _EYES: Shader = preload("res://shaders/snowbound/snowbound_eyes.gdshader")
const _SHEET: Texture2D = preload("res://assets/characters/the_snowbound/snowbound_sheet.png")
const _BOARD: Texture2D = preload("res://assets/characters/the_snowbound/snowbound_board.png")
## Seconds a blink takes, and between two of them.
const _BLINK_TIME: float = 0.16
const _BLINK_WAIT: Vector2 = Vector2(1.8, 5.5)
## How far a hit squeezes his eyes shut.
const _WINCE: float = 0.75

var _eye_material: ShaderMaterial = ShaderMaterial.new()
var _blink: float = 0.0
var _blink_wait: float = 2.0


func _dress() -> void:
	_body_material.shader = _SHADER
	_body_material.set_shader_parameter("sheet", _SHEET)
	_body_material.set_shader_parameter("board", _BOARD)
	_eye_material.shader = _EYES
	(_body.skeleton.get_node("Body") as MeshInstance3D).material_override = _body_material
	(_body.skeleton.get_node("Eyes") as MeshInstance3D).material_override = _eye_material


func _process(delta: float) -> void:
	super(delta)
	_blink_wait -= delta
	if _blink_wait <= 0.0:
		_blink_wait = randf_range(_BLINK_WAIT.x, _BLINK_WAIT.y)
		_blink = 1.0
	_blink = move_toward(_blink, 0.0, delta / _BLINK_TIME)
	var open: float = 1.0 - sin(_blink * PI)
	open = minf(open, 1.0 - _flash_left / MannequinSpec.FLASH_TIME * _WINCE)
	_eye_material.set_shader_parameter("open", open * _get_alive())
