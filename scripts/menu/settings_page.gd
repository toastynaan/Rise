class_name SettingsPage
extends MenuPage
## The settings page. Every change counts at once. See the autoload "Settings".

const _WIDE: float = 760.0


func _get_title() -> String:
	return "Settings"


func _get_tabs() -> Dictionary[StringName, String]:
	return {&"settings": "Settings"}


func _show(_id: StringName) -> void:
	var column: VBoxContainer = VBoxContainer.new()
	column.anchor_left = 0.5
	column.anchor_right = 0.5
	column.offset_left = -_WIDE * 0.5
	column.offset_right = _WIDE * 0.5
	column.offset_top = 260.0
	column.add_theme_constant_override("separation", 34)
	content.add_child(column)
	_add_slider(column, "Volume", &"volume", 0.0, 1.0)
	_add_slider(column, "Mouse speed", &"mouse_speed", 0.2, 3.0)
	_add_switch(column, "Invert camera, up and down", &"invert_camera")
	_add_switch(column, "Fullscreen", &"fullscreen")
	(column.get_child(0).get_child(1) as Control).grab_focus.call_deferred()


func _add_slider(column: VBoxContainer, text: String, key: StringName, low: float, high: float) -> void:
	var slider: HSlider = HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = Settings.get_value(key)
	slider.custom_minimum_size = Vector2(300.0, 34.0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part: Array in [["slider", MenuLook.VIOLET_DEEP], ["grabber_area", MenuLook.VIOLET], ["grabber_area_highlight", MenuLook.VIOLET]]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = part[1]
		style.content_margin_top = 4.0
		style.content_margin_bottom = 4.0
		slider.add_theme_stylebox_override(part[0], style)
	var shown: Label = MenuLook.label(_get_percent(slider.value), 26, MenuLook.VIOLET_LIGHT)
	shown.custom_minimum_size = Vector2(90.0, 0.0)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	slider.value_changed.connect(func(value: float) -> void:
		Settings.set_value(key, value)
		shown.text = _get_percent(value))
	_add_line(column, text, [slider, shown])


func _add_switch(column: VBoxContainer, text: String, key: StringName) -> void:
	var button: Button = UiKit.button(_get_answer(key), 24)
	button.custom_minimum_size = Vector2(120.0, 48.0)
	button.add_theme_stylebox_override("normal", UiKit.box(MenuLook.VIOLET_DEEP))
	button.add_theme_stylebox_override("hover", UiKit.box(MenuLook.VIOLET))
	button.add_theme_stylebox_override("pressed", UiKit.box(MenuLook.VIOLET))
	button.add_theme_stylebox_override("focus", _make_frame())
	button.add_theme_color_override("font_hover_color", MenuLook.TEXT)
	button.add_theme_color_override("font_pressed_color", MenuLook.TEXT)
	button.pressed.connect(func() -> void:
		Settings.set_value(key, not Settings.get_value(key))
		button.text = _get_answer(key))
	_add_line(column, text, [button])


func _add_line(column: VBoxContainer, text: String, parts: Array[Control]) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var name_label: Label = MenuLook.label(text, 28)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	for part in parts:
		row.add_child(part)
	column.add_child(row)


func _make_frame() -> StyleBoxFlat:
	var frame: StyleBoxFlat = UiKit.box(Color.TRANSPARENT, MenuLook.VIOLET_LIGHT, 2)
	frame.draw_center = false
	return frame


func _get_percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)


func _get_answer(key: StringName) -> String:
	if Settings.get_value(key):
		return "On"
	return "Off"
