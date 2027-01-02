class_name MenuEntry
extends Control
## One line of the main menu. The one that is selected lies on violet light and
## has an arrow.
##
##   var entry: MenuEntry = MenuEntry.new("Begin Ascent")
##   entry.chosen.connect(...)
##
## The mouse selects what it points at, so mouse and keys share one selection.

signal chosen

const _SIZE: Vector2 = Vector2(400.0, 54.0)
const _INDENT: float = 84.0
const _LIGHTS_UP: float = 12.0

var is_open: bool = true:
	set(new_open):
		is_open = new_open
		focus_mode = Control.FOCUS_ALL if is_open else Control.FOCUS_NONE
		_label.add_theme_color_override("font_color", MenuLook.TEXT if is_open else Color(MenuLook.QUIET, 0.45))

var _label: Label
var _note: Label
var _light: float = 0.0


func _init(text: String) -> void:
	custom_minimum_size = _SIZE
	focus_mode = Control.FOCUS_ALL
	_label = MenuLook.label(text, MenuLook.ENTRY)
	_label.position = Vector2(_INDENT, 0.0)
	_label.size = Vector2(0.0, _SIZE.y)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)
	_note = MenuLook.label("", 19, MenuLook.QUIET)
	_note.position = Vector2(_SIZE.x + 22.0, 0.0)
	_note.size = Vector2(0.0, _SIZE.y)
	_note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_note)
	mouse_entered.connect(_on_mouse_entered)


## A few words beside the line, seen while it is selected.
func set_note(text: String) -> void:
	_note.text = text


func choose() -> void:
	if is_open:
		chosen.emit()


func _gui_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	var is_click: bool = click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	if is_click or event.is_action_pressed("ui_accept"):
		accept_event()
		choose()


func _process(delta: float) -> void:
	var goal: float = 1.0 if has_focus() else 0.0
	_note.modulate.a = _light
	if is_equal_approx(goal, _light):
		return
	_light = lerpf(_light, goal, 1.0 - exp(-delta * _LIGHTS_UP))
	if absf(goal - _light) < 0.01:
		_light = goal
	queue_redraw()


func _draw() -> void:
	if _light <= 0.0:
		return
	for n in 4:
		var wide: float = 4.0 + n * 5.0
		draw_rect(Rect2(Vector2.ZERO, _SIZE).grow(wide), Color(MenuLook.VIOLET, 0.07 * _light))
	var left: Color = Color(Color("7a2ff0"), 0.92 * _light)
	var right: Color = Color(MenuLook.VIOLET_DEEP, 0.72 * _light)
	var corners: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(_SIZE.x, 0.0), _SIZE, Vector2(0.0, _SIZE.y)])
	draw_polygon(corners, PackedColorArray([left, right, right, left]))
	draw_rect(Rect2(Vector2.ZERO, _SIZE), Color(Color("b98aff"), _light), false, 2.0)
	for x: float in [0.0, _SIZE.x]:
		draw_colored_polygon(UiKit.diamond(Vector2(x, _SIZE.y * 0.5), 6.0, 1.6), Color(MenuLook.VIOLET_LIGHT, _light))
	var tip: Vector2 = Vector2(54.0, _SIZE.y * 0.5)
	draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-22.0, -12.0), tip + Vector2(-22.0, 12.0)]), Color(MenuLook.TEXT, _light))


func _on_mouse_entered() -> void:
	if is_open:
		grab_focus()
