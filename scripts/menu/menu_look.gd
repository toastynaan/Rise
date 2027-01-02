class_name MenuLook
extends RefCounted
## The look of the main menu and its pages: night blue, violet light, and the
## crystal that is the mark of the game. UiKit has the look of the game itself.

const NIGHT: Color = Color("0a0b20")
const TEXT: Color = Color("e9e6f7")
const QUIET: Color = Color("a5a2c8")
const VIOLET: Color = Color("8a3dff")
const VIOLET_LIGHT: Color = Color("cfa8ff")
const VIOLET_DEEP: Color = Color("35137c")

## Letter sizes.
const TITLE: int = 40
const HEADING: int = 34
const ENTRY: int = 30
const BODY: int = 21

static var _glow: GradientTexture2D


static func label(text: String, size: int, color: Color = TEXT) -> Label:
	return UiKit.label(text, size, color)


static func centered(text: String, size: int, color: Color = TEXT) -> Label:
	var node: Label = label(text, size, color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return node


## A tall crystal of four facets with a soft light around it. Call it from _draw().
static func draw_crystal(canvas: CanvasItem, middle: Vector2, half: Vector2, glow: float = 1.0) -> void:
	canvas.draw_texture_rect(_get_glow(), Rect2(middle - half * Vector2(3.4, 1.35), half * Vector2(6.8, 2.7)), false, Color(VIOLET, minf(0.75 * glow, 1.0)))
	var top: Vector2 = middle - Vector2(0.0, half.y)
	var foot: Vector2 = middle + Vector2(0.0, half.y)
	var left: Vector2 = middle - Vector2(half.x, 0.0)
	var right: Vector2 = middle + Vector2(half.x, 0.0)
	# The ridge stands a little to the left, so the crystal looks turned.
	var ridge: Vector2 = middle - Vector2(half.x * 0.22, half.y * 0.04)
	canvas.draw_colored_polygon(PackedVector2Array([top, ridge, left]), Color("b57bff"))
	canvas.draw_colored_polygon(PackedVector2Array([top, right, ridge]), Color("7b34ea"))
	canvas.draw_colored_polygon(PackedVector2Array([left, ridge, foot]), Color("8744f0"))
	canvas.draw_colored_polygon(PackedVector2Array([ridge, right, foot]), Color("4c18ae"))
	canvas.draw_line(top, ridge, Color(1.0, 0.9, 1.0, 0.85), 1.5, true)
	canvas.draw_line(ridge, foot, Color(0.9, 0.75, 1.0, 0.45), 1.0, true)


## A soft round light, made once.
static func _get_glow() -> GradientTexture2D:
	if _glow == null:
		var fade: Gradient = Gradient.new()
		fade.set_color(0, Color.WHITE)
		fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		fade.add_point(0.4, Color(1.0, 1.0, 1.0, 0.36))
		_glow = GradientTexture2D.new()
		_glow.gradient = fade
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow


## A thin line that is bright at `from` and gone at `to`.
static func draw_ray(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float = 1.6) -> void:
	canvas.draw_polyline_colors(PackedVector2Array([from, to]), PackedColorArray([color, Color(color, 0.0)]), width, true)


## A key in a small frame and what it does, for example "[E] Select".
static func key_hint(key: String, text: String) -> HBoxContainer:
	var frame: StyleBoxFlat = StyleBoxFlat.new()
	frame.bg_color = Color(NIGHT, 0.5)
	frame.border_color = TEXT
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(5)
	frame.content_margin_left = 8.0
	frame.content_margin_right = 8.0
	var cap: PanelContainer = PanelContainer.new()
	cap.add_theme_stylebox_override("panel", frame)
	cap.add_child(centered(key, 18))
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.custom_minimum_size = Vector2(34.0, 30.0)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(cap)
	row.add_child(label(text, 24))
	return row


## Whether a key that stands at this place on the keyboard just went down.
static func is_key(event: InputEvent, place: Key) -> bool:
	var key: InputEventKey = event as InputEventKey
	return key != null and key.pressed and not key.echo and key.physical_keycode == place
