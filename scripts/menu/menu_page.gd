class_name MenuPage
extends Control
## A page of the main menu: a title with the crystal, tabs, and a way back.
##
## CharacterPage, CodexPage and SettingsPage extend this. A page names its tabs
## in _get_tabs() and fills `content` in _show(). Esc closes it. Q and E, A and D
## or the left and right arrows change the tab.

signal closed

const MARGIN: float = 112.0
const _HEAD: float = 96.0
const _TAB_WIDTH: float = 212.0

## Everything below the head. Emptied for each tab.
var content: Control = Control.new()
var tab: int = 0

var _tabs: Array[MenuTab] = []
var _mark: Control = Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_back()
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	_build_head()
	_select(0)


## The ids of the tabs and what they are called.
func _get_tabs() -> Dictionary[StringName, String]:
	return {}


func _get_title() -> String:
	return ""


## Fills `content` for the tab with this id.
func _show(_id: StringName) -> void:
	pass


## What lies behind the page.
func _build_back() -> void:
	var back: ColorRect = ColorRect.new()
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = preload("res://shaders/menu/page_back.gdshader")
	back.material = paint
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)


func show_tab(id: StringName) -> void:
	var place: int = _get_tabs().keys().find(id)
	if place >= 0 and place != tab:
		_select(place)


## Draws the tab again, after something on it has changed.
func refresh() -> void:
	for child in content.get_children():
		content.remove_child(child)
		child.queue_free()
	_show(_get_tabs().keys()[tab])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		closed.emit()
	elif event.is_action_pressed("ui_left") or MenuLook.is_key(event, KEY_A) or MenuLook.is_key(event, KEY_Q):
		_select(posmod(tab - 1, _tabs.size()))
	elif event.is_action_pressed("ui_right") or MenuLook.is_key(event, KEY_D) or MenuLook.is_key(event, KEY_E):
		_select(posmod(tab + 1, _tabs.size()))


func _select(place: int) -> void:
	tab = place
	for n in _tabs.size():
		_tabs[n].is_selected = n == place
	refresh()


func _build_head() -> void:
	_mark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mark.draw.connect(_draw_head)
	add_child(_mark)
	var title: Label = MenuLook.label(_get_title().to_upper(), MenuLook.TITLE)
	title.position = Vector2(MARGIN + 92.0, _HEAD - 28.0)
	add_child(title)
	var row: HBoxContainer = HBoxContainer.new()
	row.anchor_left = 0.5
	row.anchor_right = 0.5
	row.offset_left = -250.0
	row.offset_top = _HEAD - 32.0
	# One tab alone says no more than the title.
	row.visible = _get_tabs().size() > 1
	add_child(row)
	var names: Dictionary[StringName, String] = _get_tabs()
	for id in names:
		var made: MenuTab = MenuTab.new(names[id], _TAB_WIDTH)
		made.chosen.connect(_select.bind(_tabs.size()))
		row.add_child(made)
		_tabs.append(made)
	var back: HBoxContainer = MenuLook.key_hint("ESC", "Back")
	back.anchor_top = 1.0
	back.anchor_bottom = 1.0
	back.position = Vector2(MARGIN - 16.0, -92.0)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	back.gui_input.connect(_on_back_input)
	add_child(back)


func _on_back_input(event: InputEvent) -> void:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null and click.pressed:
		closed.emit()


## The crystal beside the title, and the thin line under the head. The selected
## tab lights up on that line.
func _draw_head() -> void:
	MenuLook.draw_crystal(_mark, Vector2(MARGIN + 34.0, _HEAD - 2.0), Vector2(19.0, 46.0))
	var line: float = _HEAD + 36.0
	for end: float in [MARGIN, _mark.size.x - MARGIN]:
		MenuLook.draw_ray(_mark, Vector2(_mark.size.x * 0.5, line), Vector2(end, line), Color(MenuLook.VIOLET_LIGHT, 0.4), 1.4)
