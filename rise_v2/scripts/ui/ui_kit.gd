class_name UiKit
extends RefCounted
## Small helpers that give every screen the same look.
##
## The M1 screens build their controls in code and use these, so a colour
## or font size is changed in one place.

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
