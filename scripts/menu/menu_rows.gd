class_name MenuRows
extends ScrollContainer
## A list on a page of the main menu: headings, and lines with a name, a word
## about it and a text. It scrolls with the wheel, W and S or the arrows.
##
##   var rows: MenuRows = MenuRows.new()
##   rows.add_heading("Fire", "12 moves")
##   rows.add_row("Fireball", "", "Throws a ball of fire.", color)

const _STEP: float = 90.0
const _SMOOTH: float = 14.0

var _column: VBoxContainer = VBoxContainer.new()
var _goal: float = 0.0


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_theme_constant_override("separation", 16)
	add_child(_column)


## A short line with a small crystal in front of it.
static func make_point(text: String, color: Color = MenuLook.VIOLET_LIGHT) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(MenuLook.label("◆", 15, color))
	(row.get_child(0) as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(MenuLook.label(text, 23))
	return row


func add_heading(text: String, note: String = "") -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	row.add_child(MenuLook.label(text, MenuLook.HEADING))
	var said: Label = MenuLook.label(note, MenuLook.BODY, MenuLook.QUIET)
	said.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(said)
	_column.add_child(row)


func add_row(title: String, note: String, text: String, color: Color = MenuLook.VIOLET_LIGHT) -> void:
	var block: VBoxContainer = VBoxContainer.new()
	block.add_theme_constant_override("separation", 3)
	var head: HBoxContainer = make_point(title, color)
	(head.get_child(1) as Label).add_theme_font_size_override("font_size", 26)
	head.add_child(MenuLook.label(note, MenuLook.BODY, color.lightened(0.25)))
	block.add_child(head)
	if not text.is_empty():
		block.add_child(_make_text(text, 32))
	_column.add_child(block)


func add_text(text: String) -> void:
	_column.add_child(_make_text(text, 0))


func _make_text(text: String, indent: int) -> MarginContainer:
	var said: Label = MenuLook.label(text, MenuLook.BODY, MenuLook.QUIET)
	said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var room: MarginContainer = MarginContainer.new()
	room.add_theme_constant_override("margin_left", indent)
	# The bar on the right side needs room.
	room.add_theme_constant_override("margin_right", 24)
	room.add_child(said)
	return room


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_down", true) or MenuLook.is_key(event, KEY_S):
		_goal += _STEP
	elif event.is_action_pressed("ui_up", true) or MenuLook.is_key(event, KEY_W):
		_goal -= _STEP


func _process(delta: float) -> void:
	# The wheel moves the list itself. The goal is only for the keys.
	if is_zero_approx(_goal):
		return
	var step: float = _goal * (1.0 - exp(-delta * _SMOOTH))
	if absf(step) < 1.0:
		step = signf(_goal) * minf(absf(_goal), 1.0)
	scroll_vertical += roundi(step)
	_goal -= roundi(step)
