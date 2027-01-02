class_name MenuTab
extends Control
## The name of one tab at the top of a MenuPage. The selected one stands on a
## violet light.

signal chosen

const _TALL: float = 68.0

var is_selected: bool = false:
	set(new_selected):
		is_selected = new_selected
		_label.add_theme_color_override("font_color", MenuLook.TEXT if is_selected else MenuLook.QUIET)
		queue_redraw()

var _label: Label


func _init(text: String, wide: float) -> void:
	custom_minimum_size = Vector2(wide, _TALL)
	_label = MenuLook.centered(text, 26, MenuLook.QUIET)
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		chosen.emit()


func _draw() -> void:
	if not is_selected:
		return
	var foot: Vector2 = Vector2(size.x * 0.5, size.y)
	var clear: Color = Color(MenuLook.VIOLET, 0.0)
	var corners: PackedVector2Array = PackedVector2Array([Vector2(0.0, 8.0), Vector2(size.x, 8.0), size, Vector2(0.0, size.y)])
	draw_polygon(corners, PackedColorArray([clear, clear, Color(MenuLook.VIOLET, 0.34), Color(MenuLook.VIOLET, 0.34)]))
	for side: float in [-1.0, 1.0]:
		MenuLook.draw_ray(self, foot, foot + Vector2(size.x * 0.56 * side, 0.0), MenuLook.VIOLET_LIGHT, 3.0)
	draw_colored_polygon(UiKit.diamond(foot, 7.0), MenuLook.TEXT)
