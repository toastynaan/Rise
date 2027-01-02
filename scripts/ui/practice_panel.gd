class_name PracticePanel
extends CanvasLayer
## The writing on the screen in the practice yard. Left: the moves of the school,
## and the tier and form of the one being tried. Right: the targets, what the
## move does to them, and the keys.
##
## Add to the yard as a CanvasLayer named "Panel". Built in code. It only shows
## what PracticeMoves and PracticeTargets know.

const _MARGIN: float = 34.0
const _LEFT_WIDTH: float = 250.0
const _RIGHT_WIDTH: float = 330.0
## Seconds between two looks at the numbers. Faster is hard to read.
const _NUMBERS_EVERY: float = 0.25

var _yard: PracticeYard
var _wait: float = 0.0
var _title: Label
## The schools that Q and E lead to.
var _beside: Label
var _rows: VBoxContainer
var _details: Label
var _targets: Label
var _rate: Label
var _kills: Label
var _stage: Label


func _ready() -> void:
	_yard = get_parent() as PracticeYard
	_build()
	_connect.call_deferred()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _NUMBERS_EVERY
	_rate.text = "%.0f damage a second" % _yard.targets.get_damage_rate()
	_kills.text = "%d fallen" % _yard.targets.kills


func _connect() -> void:
	_yard.moves.changed.connect(_on_move_changed)
	_yard.targets.changed.connect(_show_targets)
	_yard.changed.connect(_show_targets)
	_show_targets()
	# The first move may already be in the player's hands.
	if _yard.moves.current != null:
		_show_moves()


func _on_move_changed() -> void:
	_yard.targets.count_again()
	_show_moves()


func _show_moves() -> void:
	var moves: PracticeMoves = _yard.moves
	_title.text = Schools.name_of(moves.school).to_upper()
	_title.add_theme_color_override("font_color", Schools.color_of(moves.school))
	_beside.text = "Q  %s     E  %s" % [Schools.name_of(moves.get_school_beside(-1)), Schools.name_of(moves.get_school_beside(1))]
	for row in _rows.get_children():
		row.free()
	for definition in moves.list:
		var is_current: bool = definition == moves.current
		var title: String = definition.display_name + ("" if moves.is_rebuilt(definition) else "  (old)")
		var row: Label = UiKit.label(("▸ " if is_current else "   ") + title, 18, UiKit.TEXT if is_current else UiKit.MUTED)
		_rows.add_child(row)
	var tier: int = moves.get_tier()
	_details.text = "%s, %s" % [AbilityTier.NAMES[tier], "all upgrades" if moves.has_upgrades else "no upgrades"]
	if tier >= AbilityTier.Tier.RARE and not moves.get_forms().is_empty():
		_details.text += "\nForm: " + moves.get_forms()[moves.form].title
	if moves.get_epic() != null:
		_details.text += "\nEpic: " + moves.get_epic().title
	if moves.problem != "":
		_details.text = moves.problem
	_details.add_theme_color_override("font_color", AbilityTier.COLORS[tier])


func _show_targets() -> void:
	var targets: PracticeTargets = _yard.targets
	_targets.text = "%d  %s" % [targets.kind + 1, PracticeTargets.NAMES[targets.kind]]
	if targets.never_die:
		_targets.text += ", never die"
	_stage.text = "Night" if _yard.is_night else "Day"
	if _yard.is_slow:
		_stage.text += ", slow motion"


func _build() -> void:
	var left: VBoxContainer = _add_panel(Control.PRESET_CENTER_LEFT, _LEFT_WIDTH)
	_title = _add_line(left, 22, UiKit.TEXT)
	_beside = _add_line(left, 15, UiKit.COLD)
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override("separation", 0)
	left.add_child(_rows)
	_details = _add_line(left, 17, UiKit.TEXT)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var right: VBoxContainer = _add_panel(Control.PRESET_BOTTOM_RIGHT, _RIGHT_WIDTH)
	_rate = _add_line(right, 26, UiKit.TEXT)
	_kills = _add_line(right, 18, UiKit.MUTED)
	_targets = _add_line(right, 18, UiKit.COLD)
	_stage = _add_line(right, 18, UiKit.COLD)
	for keys in PracticeYard.KEYS:
		_add_line(right, 15, UiKit.MUTED).text = keys


func _add_panel(place: Control.LayoutPreset, width: float) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	column.custom_minimum_size.x = width
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(Color(UiKit.INK, UiKit.STRIP)))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_and_offsets_preset(place)
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	if place == Control.PRESET_CENTER_LEFT:
		panel.offset_left = _MARGIN
	else:
		panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		panel.offset_right = -_MARGIN
		panel.offset_bottom = -_MARGIN
	panel.add_child(column)
	add_child(panel)
	return column


func _add_line(column: VBoxContainer, size: int, color: Color) -> Label:
	var line: Label = UiKit.label("", size, color)
	column.add_child(line)
	return line
