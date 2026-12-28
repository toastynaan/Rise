class_name StatusWindow
extends CanvasLayer
## The status window: spend attribute points and read the build.
##
## Attach to a CanvasLayer in the HUD, named "StatusWindow". Opened with
## the "status_window" action (Tab). Closed with Tab or Esc. The game is
## paused while it is open. The controls are built in code.
##
## Left side: the six attributes, each with a button to spend a point.
## Keys 1 to 6 spend a point too.
## Right side: class, abilities, passives and the list of classes. A class
## that has never been earned is shown as "???".
##
## Keys are read in _input, not _unhandled_input. Once a button has been
## clicked it holds keyboard focus, and the engine then uses Tab to move
## that focus before _unhandled_input ever sees the key.

var _player: PlayerController
var _is_open: bool = false
var _points_title: Label
var _attribute_values: Array[Label] = []
var _spend_buttons: Array[Button] = []
var _build_text: Label


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	_connect.call_deferred()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("status_window"):
		if _is_open:
			_close()
		elif not get_tree().paused and _player != null:
			_open()
		else:
			return
	elif _is_open and event.is_action_pressed("pause"):
		_close()
	elif not (_is_open and _spend_by_key(event)):
		return
	get_viewport().set_input_as_handled()


## Keys 1 to 6 spend a point on the attribute in that row. Returns true
## if the event was one of those keys.
func _spend_by_key(event: InputEvent) -> bool:
	var row: int = UiKit.number_key_index(event)
	if row < 0 or row >= PlayerStats.ATTRIBUTE_COUNT:
		return false
	_spend(row as PlayerStats.Attribute)
	return true


func _open() -> void:
	_is_open = true
	visible = true
	GamePause.push()
	_refresh()


func _close() -> void:
	_is_open = false
	visible = false
	GamePause.pop()


func _spend(attribute: PlayerStats.Attribute) -> void:
	if _player.stats.spend_free_point(attribute):
		Sfx.play(&"ui_pick")
		_refresh()


func _refresh() -> void:
	var stats: PlayerStats = _player.stats
	_points_title.text = "ATTRIBUTES   ·   points to spend: %d" % stats.free_points
	_points_title.add_theme_color_override("font_color", UiKit.TEXT)
	if stats.free_points > 0:
		_points_title.add_theme_color_override("font_color", UiKit.GOLD)
	for attribute in PlayerStats.ATTRIBUTE_COUNT:
		_attribute_values[attribute].text = str(stats.points[attribute])
		_spend_buttons[attribute].disabled = stats.free_points <= 0
	_build_text.text = _describe_build()


func _describe_build() -> String:
	var lines: PackedStringArray = PackedStringArray()
	var classes: PlayerClasses = _player.classes
	lines.append("CLASS:  " + classes.get_title())
	if classes.current != null:
		for rule in classes.get_rules():
			lines.append("  %s: %s" % [rule.title, rule.text])
		lines.append(classes.current.get_points_text())
	lines.append("")
	lines.append("ABILITIES")
	for ability in _player.loadout.get_abilities():
		lines.append("  %s   %s, rank %d%s" % [ability.get_display_name(), AbilityTier.NAMES[ability.tier], ability.get_shown_rank(), ability.get_form_text()])
		lines.append("      " + AbilityGrades.describe(ability.get_grades()))
	if not _player.fusions.get_held().is_empty():
		lines.append("")
		lines.append("FUSIONS")
		for id in _player.fusions.get_held():
			var fusion: FusionDefinition = Fusions.find_definition(id)
			lines.append("  %s: %s" % [fusion.display_name, fusion.rule])
	lines.append("")
	lines.append("PASSIVES")
	for id in _player.passives.get_held():
		var passive: SimplePassive = PlayerPassives.POOL.find(id)
		lines.append("  %s: %s" % [passive.title, passive.get_text(_player.passives.is_upgraded(id))])
	lines.append("")
	lines.append(PlayerTrophies.PLURAL.to_upper())
	for id: StringName in _player.trophies.get_counts():
		var trophy: TrophyDefinition = PlayerTrophies.get_pool().find(id)
		lines.append("  %d × %s: %s" % [_player.trophies.get_count(id), trophy.title, trophy.text])
	lines.append("")
	lines.append(_get_found_text(classes.catalog))
	return "\n".join(lines)


## The classes the player has ever held, for example "CLASSES FOUND  2 of 84".
func _get_found_text(catalog: ClassCatalog) -> String:
	var found: PackedStringArray = PackedStringArray()
	for definition in catalog.classes:
		if Codex.is_discovered(definition.id):
			found.append(definition.display_name)
	return "CLASSES FOUND  %d of %d\n  %s" % [found.size(), catalog.classes.size(), ", ".join(found)]


func _connect() -> void:
	_player = PlayerController.find(self)


func _build() -> void:
	add_child(UiKit.shade())

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1280.0, 720.0)
	panel.add_theme_stylebox_override("panel", UiKit.panel())
	center.add_child(panel)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 36)
	panel.add_child(columns)

	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size = Vector2(500.0, 0.0)
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	_points_title = UiKit.label("", 22, UiKit.GOLD)
	left.add_child(_points_title)
	for attribute in PlayerStats.ATTRIBUTE_COUNT:
		left.add_child(_make_attribute_row(attribute))
	left.add_child(UiKit.label("[1-6] spend a point     [Tab] or [Esc] close", 15, UiKit.MUTED))

	_build_text = UiKit.label("", 15)
	_build_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_build_text.custom_minimum_size = Vector2(700.0, 0.0)
	_build_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# A long run fills more than one screen.
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720.0, 720.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(_build_text)
	columns.add_child(scroll)


func _make_attribute_row(attribute: int) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var key_hint: Label = UiKit.label("[%d]" % (attribute + 1), 16, UiKit.MUTED)
	key_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(key_hint)
	var button: Button = UiKit.button("+", 24)
	button.custom_minimum_size = Vector2(48.0, 48.0)
	# The keys do this job. Without keyboard focus, a clicked button
	# cannot capture Tab, Space or Enter.
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_spend.bind(attribute))
	row.add_child(button)
	_spend_buttons.append(button)

	var value: Label = UiKit.label("0", 30)
	value.custom_minimum_size = Vector2(52.0, 0.0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(value)
	_attribute_values.append(value)

	var text: VBoxContainer = VBoxContainer.new()
	text.add_child(UiKit.label(PlayerStats.NAMES[attribute], 22))
	text.add_child(UiKit.label(PlayerStats.DESCRIPTIONS[attribute], 15, UiKit.MUTED))
	row.add_child(text)
	return row
