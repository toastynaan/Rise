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

## The look follows Rise_Spec_V2/14_ART_STYLE.md: big flat shapes with
## cut corners, ink shadows, no outlines, light with hard edges.

const TEXT: Color = Color("ece6d6")
const MUTED: Color = Color("93a5b1")
## Nearly black, a little blue: what everything else lies on.
const INK: Color = Color("0a101b")
const PANEL: Color = Color(INK, 0.95)
## A plane that catches a little light, such as a button.
const PLANE: Color = Color("1d2b3b")
## The cold light: the interface itself.
const COLD: Color = Color("7fb8c9")
## The warm light. It means "go here" or "pick this", and nothing else.
const GOLD: Color = Color("f4c566")
## The danger colour. It means "this can kill you", and nothing else.
const DANGER: Color = Color("ff2e86")
const HEALTH: Color = Color("e2595a")
const XP: Color = Color("62c6e2")
## The font of every screen. It lists fonts by name and takes the first one
## that the player's computer has.
const FONT: Font = preload("res://resources/ui/hud_font.tres")

## How solid the ink behind the HUD is. Less than this gets muddy on bright
## mist.
const STRIP: float = 0.84

const _CUT: int = 14


## Text that lies on ink. For text right on top of the game, see outlined().
static func label(text: String, size: int, color: Color = TEXT) -> Label:
	var node: Label = Label.new()
	node.text = text
	node.add_theme_font_override("font", FONT)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## A label with an edge of ink, for text with nothing behind it but the game.
static func outlined(text: String, size: int, color: Color = TEXT) -> Label:
	var node: Label = label(text, size, color)
	node.add_theme_color_override("font_outline_color", Color(INK, 0.9))
	node.add_theme_constant_override("outline_size", 5)
	return node


## A flat plane with cut corners.
static func box(background: Color, border: Color = Color(0.0, 0.0, 0.0, 0.0), border_width: int = 0) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(_CUT)
	# One step from side to side of a corner is a straight cut.
	style.corner_detail = 1
	style.set_content_margin_all(12.0)
	return style


## The plane a window lies on, with a hard shadow beside it.
static func panel() -> StyleBoxFlat:
	var style: StyleBoxFlat = box(PANEL)
	style.set_corner_radius_all(_CUT * 2)
	style.set_content_margin_all(34.0)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 1
	style.shadow_offset = Vector2(12.0, 14.0)
	return style


## Puts a slanted strip of ink behind `content`, so that it reads on bright
## mist. The strip is as wide as what it holds.
static func strip(content: Control, opacity: float = STRIP) -> PanelContainer:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(INK, opacity)
	style.skew = Vector2(0.35, 0.0)
	style.content_margin_left = 26.0
	style.content_margin_right = 26.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 6.0
	var node: PanelContainer = PanelContainer.new()
	node.add_theme_stylebox_override("panel", style)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.add_child(content)
	return node


## Four corners around `at`: the small shape that everything here repeats.
static func diamond(at: Vector2, reach: float, tall: float = 1.0) -> PackedVector2Array:
	return PackedVector2Array([
		at + Vector2(0.0, -reach * tall), at + Vector2(reach, 0.0), at + Vector2(0.0, reach * tall), at + Vector2(-reach, 0.0)])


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


## A flat button. The warm light falls on the one under the mouse.
static func button(text: String, size: int = 22) -> Button:
	var node: Button = Button.new()
	node.text = text
	node.add_theme_font_override("font", FONT)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", TEXT)
	for state: String in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		node.add_theme_color_override(state, INK)
	node.add_theme_color_override("font_disabled_color", Color(MUTED, 0.45))
	var focus: StyleBoxFlat = box(Color.TRANSPARENT, GOLD, 2)
	focus.draw_center = false
	for look: Array in [["normal", box(PLANE)], ["hover", box(GOLD)], ["pressed", box(GOLD.darkened(0.2))], ["disabled", box(Color(PLANE, 0.35))], ["focus", focus]]:
		var style: StyleBoxFlat = look[1]
		style.set_content_margin_all(4.0)
		style.set_corner_radius_all(9)
		node.add_theme_stylebox_override(look[0], style)
	node.custom_minimum_size = Vector2(220.0, 48.0)
	return node


## For example 125 seconds becomes "2:05".
static func clock_text(seconds: float) -> String:
	var whole: int = maxi(ceili(seconds), 0)
	return "%d:%02d" % [whole / 60, whole % 60]


## The dark sheet a full-screen menu puts over the game, with a few lights.
static func shade(opacity: float = 0.6) -> ColorRect:
	var sheet: ColorRect = ColorRect.new()
	sheet.color = Color(INK.darkened(0.4), opacity)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.add_child(UiMotes.new())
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
