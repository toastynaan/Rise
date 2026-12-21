class_name UiKit
extends RefCounted
## Small helpers that give every screen the same look.
##
## Every screen builds its controls in code and uses these, so a colour
## or font size is changed in one place.
##
## Reading keys on a screen: use _unhandled_input, as PauseMenu does. Use
## _input only for a key the engine's own focus navigation would take
## first (Tab and the arrow keys). StatusWindow does that for Tab.

const TEXT: Color = Color(0.92, 0.91, 0.87)
const MUTED: Color = Color(0.62, 0.62, 0.66)
const GOLD: Color = Color(0.95, 0.8, 0.42)
const DANGER: Color = Color(0.9, 0.25, 0.22)
const PANEL: Color = Color(0.06, 0.06, 0.09, 0.92)
const HEALTH: Color = Color(0.78, 0.18, 0.2)
const XP: Color = Color(0.35, 0.9, 0.8)


static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var node: Label = Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	node.add_theme_constant_override("outline_size", 4)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## A flat box: a background colour and an optional border.
static func box(background: Color, border: Color = Color(0.0, 0.0, 0.0, 0.0), border_width: int = 0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(12.0)
	return style


## A bar that fills from 0 to 1.
static func bar(fill: Color, size: Vector2) -> ProgressBar:
	var node: ProgressBar = ProgressBar.new()
	node.min_value = 0.0
	node.max_value = 1.0
	node.step = 0.0
	node.show_percentage = false
	node.custom_minimum_size = size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back: StyleBoxFlat = box(Color(0.0, 0.0, 0.0, 0.6))
	back.set_content_margin_all(0.0)
	var front: StyleBoxFlat = box(fill)
	front.set_content_margin_all(0.0)
	node.add_theme_stylebox_override("background", back)
	node.add_theme_stylebox_override("fill", front)
	return node


static func button(text: String, size: int = 22) -> Button:
	var node: Button = Button.new()
	node.text = text
	node.add_theme_font_size_override("font_size", size)
	node.custom_minimum_size = Vector2(220.0, 48.0)
	return node


## For example 125 seconds becomes "2:05".
static func clock_text(seconds: float) -> String:
	var whole: int = maxi(ceili(seconds), 0)
	return "%d:%02d" % [whole / 60, whole % 60]


## The dark sheet a full-screen menu puts over the game.
static func shade(opacity: float = 0.6) -> ColorRect:
	var sheet: ColorRect = ColorRect.new()
	sheet.color = Color(0.0, 0.0, 0.02, opacity)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	return sheet


## A column that fills the screen and stacks its children in the middle.
static func centered_column() -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 14)
	return column


## Which number key was pressed: 0 for the 1 key, 1 for the 2 key and so
## on. -1 if the event is not a number key going down. It reads the key's
## place on the keyboard, so it works on every layout.
static func number_key_index(event: InputEvent) -> int:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return -1
	var index: int = key.physical_keycode - KEY_1
	if index < 0 or index > 8:
		return -1
	return index
