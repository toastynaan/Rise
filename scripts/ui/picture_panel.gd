class_name PicturePanel
extends PanelContainer
## Two sliders for the look of the picture: how large its pixels are and how much
## grain it has. Part of the pause menu. It lies at the lower edge and nothing is
## dimmed, so that one sees at once what a change does. See PixelScreen.

signal closed

const _WIDE: float = 720.0
const _ABOVE_EDGE: float = 48.0
const _MOST_GRAIN: float = 2.0

var _pixels: HSlider
var _grain: HSlider
var _pixels_text: Label = UiKit.label("", 20, UiKit.MUTED)
var _grain_text: Label = UiKit.label("", 20, UiKit.MUTED)


func _ready() -> void:
	add_theme_stylebox_override("panel", UiKit.panel())
	custom_minimum_size = Vector2(_WIDE, 0.0)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	offset_top = -_ABOVE_EDGE
	offset_bottom = -_ABOVE_EDGE
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	_pixels = _add_slider(column, "Pixel size", _pixels_text, 1.0)
	_grain = _add_slider(column, "Grain", _grain_text, 0.05)
	_grain.max_value = _MOST_GRAIN
	_pixels.value_changed.connect(_set_pixels)
	_grain.value_changed.connect(_set_grain)
	_add_buttons(column)


func open() -> void:
	visible = true
	_show_values()
	_pixels.grab_focus()


func close() -> void:
	visible = false
	closed.emit()


func _show_values() -> void:
	var tall: float = _get_screen_height()
	_pixels.min_value = 1.0
	_pixels.max_value = PixelScreen.get_most_step(tall)
	_pixels.set_value_no_signal(PixelScreen.get_step(Settings.get_value(&"picture_lines"), tall))
	_grain.set_value_no_signal(Settings.get_value(&"grain"))
	_show_texts()


func _set_pixels(size_in_pixels: float) -> void:
	Settings.set_value(&"picture_lines", _get_screen_height() / size_in_pixels)
	_show_texts()


func _set_grain(grain: float) -> void:
	Settings.set_value(&"grain", grain)
	_show_texts()


func _show_texts() -> void:
	_pixels_text.text = "%d rows" % roundi(_get_screen_height() / _pixels.value)
	if _pixels.value <= 1.0:
		_pixels_text.text = "Off"
	_grain_text.text = "%d%%" % roundi(_grain.value * 100.0)


func _reset() -> void:
	for key: StringName in [&"picture_lines", &"grain"]:
		Settings.set_value(key, Settings.get_default(key))
	_show_values()


func _get_screen_height() -> float:
	return float(get_window().size.y)


func _add_slider(column: VBoxContainer, text: String, shown: Label, step: float) -> HSlider:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	var title: Label = UiKit.label(text, 24)
	title.custom_minimum_size = Vector2(150.0, 0.0)
	row.add_child(title)
	var slider: HSlider = HSlider.new()
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0.0, 34.0)
	for part: Array in [["slider", UiKit.PLANE.lightened(0.15)], ["grabber_area", UiKit.GOLD.darkened(0.25)], ["grabber_area_highlight", UiKit.GOLD]]:
		var style: StyleBoxFlat = UiKit.box(part[1])
		style.content_margin_top = 4.0
		style.content_margin_bottom = 4.0
		slider.add_theme_stylebox_override(part[0], style)
	row.add_child(slider)
	shown.custom_minimum_size = Vector2(110.0, 0.0)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(shown)
	return slider


func _add_buttons(column: VBoxContainer) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	column.add_child(row)
	var back: Button = UiKit.button("Back")
	back.pressed.connect(close)
	row.add_child(back)
	var reset: Button = UiKit.button("Reset")
	reset.pressed.connect(_reset)
	row.add_child(reset)
