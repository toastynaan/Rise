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
## The player sets two things in the pause menu, see PicturePanel: how many rows of
## pixels the picture has ("picture_lines" in Settings), and its grain. The size of a
## pixel is always a whole number of screen pixels, or the picture would shimmer.
##
## Grain is two things at once: how far the colours are apart that the fixed pattern
## has to hide (shaders/psx/screen.gdshader), and how strong the textures are on all
## surfaces (the shader global "surface_grain").

const _SHADER: Shader = preload("res://shaders/psx/screen.gdshader")
## Fewer rows than this, and nobody can tell what comes at them.
const FEWEST_LINES: int = 180
## Steps of each colour at the normal grain, and the most there can be.
const _COLOR_STEPS: float = 40.0
const _MOST_STEPS: float = 255.0
## Below the HUD and everything else that is flat.
const _LAYER: int = -100

## Screen pixels to one pixel of the picture. 0 takes what the player has set.
var pixel: int = 0

var _material: ShaderMaterial = ShaderMaterial.new()


static func put_on(viewport: Viewport, pixel_size: int = 0) -> PixelScreen:
	var screen: PixelScreen = PixelScreen.new()
	screen.pixel = pixel_size
	viewport.add_child(screen)
	return screen


## How many screen pixels high one pixel is when the picture has `lines` rows.
static func get_step(lines: float, screen_height: float) -> int:
	return clampi(roundi(screen_height / maxf(lines, 1.0)), 1, get_most_step(screen_height))


static func get_most_step(screen_height: float) -> int:
	return maxi(floori(screen_height / FEWEST_LINES), 1)


func _ready() -> void:
	layer = _LAYER
	_material.shader = _SHADER
	var sheet: ColorRect = ColorRect.new()
	sheet.material = _material
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sheet)
	get_viewport().size_changed.connect(_fit)
	Settings.changed.connect(_on_setting_changed)
	_fit()
	_set_grain()


func _on_setting_changed(key: StringName) -> void:
	match key:
		&"picture_lines":
			_fit()
		&"grain":
			_set_grain()


func _set_grain() -> void:
	var grain: float = Settings.get_value(&"grain")
	_material.set_shader_parameter("steps", minf(_COLOR_STEPS / maxf(grain, 0.01), _MOST_STEPS))
	RenderingServer.global_shader_parameter_set(&"surface_grain", grain)


func _fit() -> void:
	var viewport: Viewport = get_viewport()
	var size: Vector2i = _get_size(viewport)
	var step: int = pixel
	if step <= 0:
		step = get_step(Settings.get_value(&"picture_lines"), size.y)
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
