class_name PixelScreen
extends CanvasLayer
## Draws a viewport's 3D picture with large, clean pixels and the colours of an
## old console. Menus and text lie on top of it and stay sharp.
##
## The autoload "GameScreen" does this for the game. A picture inside a picture,
## such as the portrait in the HUD, needs one of its own:
##
##   PixelScreen.put_on(sub_viewport, 2)
##
## `lines` is how many rows of pixels the game's picture has, about. The size of
## a pixel is always a whole number of screen pixels, or the picture would
## shimmer. See shaders/psx/screen.gdshader for the colours.

const _SHADER: Shader = preload("res://shaders/psx/screen.gdshader")
const LINES: int = 540
## Below the HUD and everything else that is flat.
const _LAYER: int = -100

## Screen pixels to one pixel of the picture. 0 works it out from LINES.
var pixel: int = 0

var _material: ShaderMaterial = ShaderMaterial.new()


static func put_on(viewport: Viewport, pixel_size: int = 0) -> PixelScreen:
	var screen: PixelScreen = PixelScreen.new()
	screen.pixel = pixel_size
	viewport.add_child(screen)
	return screen


func _ready() -> void:
	layer = _LAYER
	_material.shader = _SHADER
	var sheet: ColorRect = ColorRect.new()
	sheet.material = _material
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var viewport: Viewport = get_viewport()
	var size: Vector2i = _get_size(viewport)
	var step: int = pixel
	if step <= 0:
		step = maxi(roundi(size.y / float(LINES)), 1)
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
	# A touch more than the share, or 1920 / 3 can come out as 639.
	viewport.scaling_3d_scale = 1.0 / step + 0.00002
	# Godot sharpens textures when it draws a small picture. Here that flickers.
	viewport.texture_mipmap_bias = log(step) / log(2.0)
	_material.set_shader_parameter("cells", Vector2(size / step))


func _get_size(viewport: Viewport) -> Vector2i:
	if viewport is Window:
		return (viewport as Window).size
	return (viewport as SubViewport).size
