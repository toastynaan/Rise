class_name MainMenu
extends Control
## The first thing the player sees: the name of the game and the menu, in front
## of the Vista.
##
## Attach to the root of scenes/menu/main_menu.tscn, a Control over the whole
## screen with the vista as its child. Pages open on top of it: the character
## screen, the codex and the settings. They are MenuPages and close with Esc.
##
## Arrows, W and S or the mouse select. E, Enter, Space or a click choose.

const _LEFT: float = 190.0
const _LOGO_AT: Vector2 = Vector2(372.0, 250.0)
const _LIST_TOP: float = 438.0

var _entries: Dictionary[StringName, MenuEntry] = {}
var _front: Control = Control.new()
var _page: MenuPage
## "Begin Ascent" asks once before it ends a saved run.
var _has_asked: bool = false

@onready var _vista: Node3D = $Vista


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_front.set_anchors_preset(Control.PRESET_FULL_RECT)
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_front)
	_add_shade()
	var logo: MenuLogo = MenuLogo.new()
	logo.position = _LOGO_AT
	_front.add_child(logo)
	_build_list()
	_read_saved_run()
	_select_first()


func _unhandled_input(event: InputEvent) -> void:
	if _page != null:
		return
	if MenuLook.is_key(event, KEY_E):
		var selected: MenuEntry = get_viewport().gui_get_focus_owner() as MenuEntry
		if selected != null:
			selected.choose()
	elif MenuLook.is_key(event, KEY_W):
		_step(-1)
	elif MenuLook.is_key(event, KEY_S):
		_step(1)


## Opens a page: character, codex or settings. The name of a tab of the character
## screen opens that tab.
func open(what: StringName) -> void:
	match what:
		&"codex":
			_page = CodexPage.new()
		&"settings":
			_page = SettingsPage.new()
		_:
			_page = CharacterPage.new()
	_page.closed.connect(_on_page_closed)
	add_child(_page)
	_page.show_tab(what)
	_front.visible = false
	_vista.visible = false
	Sfx.play(&"ui_pick", -6.0)


func _on_page_closed() -> void:
	_page.queue_free()
	_page = null
	_front.visible = true
	_vista.visible = true
	_select_first()


func _build_list() -> void:
	var list: VBoxContainer = VBoxContainer.new()
	list.position = Vector2(_LEFT, _LIST_TOP)
	list.add_theme_constant_override("separation", 7)
	_front.add_child(list)
	_add_entry(list, &"continue", "Continue Run", _continue)
	_add_entry(list, &"begin", "Begin Ascent", _begin)
	_add_entry(list, &"character", "Character", open.bind(&"character"))
	_add_entry(list, &"practice", "Practice Yard", Ascent.open_practice)
	_add_entry(list, &"codex", "Codex", open.bind(&"codex"))
	_add_entry(list, &"settings", "Settings", open.bind(&"settings"))
	_add_entry(list, &"exit", "Exit", get_tree().quit)
	_entries[&"practice"].set_note("Try out any move")
	var hint: HBoxContainer = MenuLook.key_hint("E", "Select")
	hint.position = Vector2(_LEFT + 18.0, _LIST_TOP + 462.0)
	_front.add_child(hint)


func _add_entry(list: VBoxContainer, id: StringName, text: String, action: Callable) -> void:
	var entry: MenuEntry = MenuEntry.new(text)
	entry.chosen.connect(action)
	list.add_child(entry)
	_entries[id] = entry


func _read_saved_run() -> void:
	var saved: Dictionary = SavedRun.peek()
	_entries[&"continue"].is_open = not saved.is_empty()
	if not saved.is_empty():
		_entries[&"continue"].set_note("Floor %d, level %d" % [saved["depth"], saved["level"]])


func _select_first() -> void:
	_entries[&"character"].set_note(Heroes.current.display_name)
	if _entries[&"continue"].is_open:
		_entries[&"continue"].grab_focus()
	else:
		_entries[&"begin"].grab_focus()


func _step(way: int) -> void:
	var open_ones: Array[MenuEntry] = []
	for entry: MenuEntry in _entries.values():
		if entry.is_open:
			open_ones.append(entry)
	var now: int = open_ones.find(get_viewport().gui_get_focus_owner())
	open_ones[posmod(now + way, open_ones.size())].grab_focus()


func _continue() -> void:
	Ascent.resume()


func _begin() -> void:
	if _entries[&"continue"].is_open and not _has_asked:
		_has_asked = true
		_entries[&"begin"].set_note("This ends your saved run. Press again to begin.")
		return
	Ascent.begin()


## The dark left side that the menu is read on.
func _add_shade() -> void:
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(MenuLook.NIGHT, 0.92))
	fade.set_color(1, Color(MenuLook.NIGHT, 0.0))
	fade.add_point(0.58, Color(MenuLook.NIGHT, 0.74))
	var picture: GradientTexture2D = GradientTexture2D.new()
	picture.gradient = fade
	var shade: TextureRect = TextureRect.new()
	shade.texture = picture
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.anchor_right = 0.48
	shade.anchor_bottom = 1.0
	_front.add_child(shade)
