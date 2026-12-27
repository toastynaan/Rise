extends Control
## The bottom of the HUD: the six automatic abilities with their tier, rank and
## cooldowns, and the two hand-fired skills with their buttons.
##
## Attach to a full-screen Control in the HUD, named "Slots". The chips are
## rebuilt whenever the player's abilities or skills change.

const _CHIP_SIZE: Vector2 = Vector2(150.0, 58.0)

var _player: PlayerController
var _row: HBoxContainer
## One cooldown bar per chip, with the function that gives its value.
var _bars: Array[ProgressBar] = []
var _sources: Array[Callable] = []


func _ready() -> void:
	_row = HBoxContainer.new()
	_row.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_row.offset_top = -86.0
	_row.offset_bottom = -22.0
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 8)
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_row)
	_connect.call_deferred()


func _process(_delta: float) -> void:
	for index in _bars.size():
		# The bar is full when the ability is ready.
		_bars[index].value = 1.0 - float(_sources[index].call())


func _connect() -> void:
	_player = PlayerController.find(self)
	if _player == null:
		return
	_player.loadout.changed.connect(_rebuild)
	_player.skills.changed.connect(_rebuild)
	_rebuild()


func _rebuild() -> void:
	for child in _row.get_children():
		child.queue_free()
	_bars.clear()
	_sources.clear()

	for ability in _player.loadout.get_abilities():
		_add_chip(ability.get_display_name(), "%s %d" % [AbilityTier.NAMES[ability.tier], ability.get_shown_rank()], _get_chip_color(ability), ability.get_cooldown_ratio)
	for n in AbilityLoadout.MAX_SLOTS + _player.loadout.extra_slots - _player.loadout.get_abilities().size():
		_add_chip("", "", UiKit.MUTED, Callable())

	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(18.0, 0.0)
	_row.add_child(gap)
	for slot in SkillSlots.SLOT_COUNT:
		var skill: ManualSkill = _player.skills.get_skill(slot)
		if skill == null:
			_add_chip("—", SkillSlots.SLOT_LABELS[slot], UiKit.MUTED, Callable())
		else:
			_add_chip(skill.definition.display_name, SkillSlots.SLOT_LABELS[slot], Schools.color_of(skill.definition.school), skill.get_cooldown_ratio)


## A Common ability shows its school's colour. A higher tier shows its own.
func _get_chip_color(ability: Ability) -> Color:
	if ability.tier == AbilityTier.Tier.COMMON:
		return Schools.color_of(ability.definition.school)
	return AbilityTier.COLORS[ability.tier]


func _add_chip(title: String, footer: String, color: Color, cooldown_source: Callable) -> void:
	var chip: PanelContainer = PanelContainer.new()
	chip.custom_minimum_size = _CHIP_SIZE
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = UiKit.box(Color(0.05, 0.05, 0.08, 0.8), color.darkened(0.3), 1)
	style.set_content_margin_all(6.0)
	chip.add_theme_stylebox_override("panel", style)
	_row.add_child(chip)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 1)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(column)
	var name_label: Label = UiKit.label(title, 14)
	name_label.clip_text = true
	column.add_child(name_label)
	column.add_child(UiKit.label(footer, 12, color))
	if cooldown_source.is_valid():
		var bar: ProgressBar = UiKit.bar(color, Vector2(0.0, 5.0))
		column.add_child(bar)
		_bars.append(bar)
		_sources.append(cooldown_source)
