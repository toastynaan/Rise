class_name TrainingMenu
extends CanvasLayer
## The training arena's build menu: any ability, passive, class and Fusion
## at any tier, plus the enemies to try them on.
##
## Add to the sandbox arena as a CanvasLayer named "TrainingMenu". Opened
## and closed with the "training_menu" action (T). The game is paused while
## it is open. The controls are built in code.
##
## Top: one button per school. The abilities and rules shown are those of the
## chosen school and its Fusions.
##
## Left: abilities. - and + move the tier, from "off" to Mythic. "Form"
## goes through an ability's Rare forms, "Epic" through its transformations:
## the mixed ones, and those of the Fusions the player holds.
## Right: class, Fusions, passives, attributes and enemies.

const _OFF: int = -1
const _BOSSES: Dictionary = {
	"Knight": "res://scenes/enemies/knight.tscn",
	"Archer": "res://scenes/enemies/archer.tscn",
	"Mage": "res://scenes/enemies/mage.tscn",
	"1 Aldren": "res://scenes/enemies/seal_warden.tscn",
	"2 Halvard": "res://scenes/enemies/throne_king.tscn",
	"3 Ghorrad": "res://scenes/enemies/vein_eater.tscn",
	"4 Veyra": "res://scenes/enemies/bell_saint.tscn",
	"5 Vharoth": "res://scenes/enemies/ashen_wyrm.tscn",
	"6 First Risen": "res://scenes/enemies/first_risen.tscn",
}

var _player: PlayerController
var _horde: HordeSim
var _is_open: bool = false
var _class_tier: int = 0
## The school whose abilities and passives are shown.
var _school: int = Schools.School.BLADE if CardDealer.only_school == -1 else CardDealer.only_school
var _tabs: HFlowContainer
var _rows: VBoxContainer
var _extras: VBoxContainer
var _note: Label
## What each ability is set to, by id: {tier, form, epic}. `epic` is the id of
## a transformation, or empty.
var _settings: Dictionary = {}


func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()
	_connect.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("training_menu") or (_is_open and event.is_action_pressed("pause")):
		if _is_open:
			_close()
		elif not get_tree().paused:
			_open()
		else:
			return
		get_viewport().set_input_as_handled()


func _open() -> void:
	_is_open = true
	visible = true
	GamePause.push()
	_refresh()


func _close() -> void:
	_is_open = false
	visible = false
	GamePause.pop()


func _connect() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)


func _refresh() -> void:
	for child in _tabs.get_children() + _rows.get_children() + _extras.get_children():
		child.queue_free()
	_note.text = "%d of %d ability slots used   ·   %s" % [_player.loadout.get_abilities().size(), AbilityLoadout.MAX_SLOTS + _player.loadout.extra_slots, _player.classes.get_title()]
	for school in _get_schools():
		var tab: Button = _button(Schools.name_of(school), _show_school.bind(school), 110.0)
		tab.add_theme_color_override("font_color", Schools.color_of(school))
		tab.disabled = school == _school
		_tabs.add_child(tab)
	for definition in _get_abilities():
		_rows.add_child(_make_ability_row(definition))
	_fill_extras()


func _get_abilities() -> Array[AbilityDefinition]:
	var result: Array[AbilityDefinition] = []
	for definition in _player.ability_pool.abilities:
		if definition.kind != AbilityDefinition.Kind.AUTO:
			continue
		if definition.fusion == &"":
			if definition.school == _school:
				result.append(definition)
		elif _player.fusions.has(definition.fusion) and _school in Fusions.find_definition(definition.fusion).schools:
			result.append(definition)
	return result


## Every school, also those a run does not deal yet.
func _get_schools() -> Array:
	if CardDealer.only_school != -1:
		return [CardDealer.only_school]
	return range(Schools.NAMES.size())


func _show_school(school: int) -> void:
	_school = school
	_refresh()


func _get_setting(id: StringName) -> Dictionary:
	if not _settings.has(id):
		var owned: Ability = _player.loadout.find(_player.ability_pool.find(id))
		var tier: int = _OFF
		if owned != null:
			tier = owned.tier
		_settings[id] = {"tier": tier, "form": 0, "epic": &""}
	return _settings[id]


func _make_ability_row(definition: AbilityDefinition) -> Control:
	var setting: Dictionary = _get_setting(definition.id)
	var row: HBoxContainer = HBoxContainer.new()
	var title: Label = UiKit.label(definition.display_name, 17, Schools.color_of(definition.school))
	title.custom_minimum_size.x = 190.0
	row.add_child(title)
	row.add_child(_button("-", _shift_tier.bind(definition.id, -1), 34.0))
	var tier_name: String = "off"
	var tier_color: Color = UiKit.MUTED
	if setting["tier"] != _OFF:
		tier_name = AbilityTier.NAMES[setting["tier"]]
		tier_color = AbilityTier.COLORS[setting["tier"]]
	var tier_label: Label = UiKit.label(tier_name, 16, tier_color)
	tier_label.custom_minimum_size.x = 100.0
	tier_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(tier_label)
	row.add_child(_button("+", _shift_tier.bind(definition.id, 1), 34.0))
	var forms: Array[AbilityMilestone] = definition.get_options(AbilityTier.Tier.RARE, [])
	if forms.size() > 1:
		row.add_child(_button("Form: " + forms[setting["form"]].title, _switch_form.bind(definition.id), 190.0))
	if _get_transformations(definition).size() > 1:
		var text: String = "Epic: own"
		if setting["epic"] != &"":
			text = "Epic: " + definition.find_milestone(setting["epic"]).title
		row.add_child(_button(text, _switch_epic.bind(definition.id), 190.0))
	return row


## The ids of the transformations that can be tried. The first is empty: only
## the school's own Epic.
func _get_transformations(definition: AbilityDefinition) -> Array[StringName]:
	var result: Array[StringName] = [&""]
	for form in definition.milestones:
		if form.fusion != &"" and (form.mixes or _player.fusions.has(form.fusion)):
			result.append(form.id)
	return result


func _shift_tier(id: StringName, step: int) -> void:
	var setting: Dictionary = _get_setting(id)
	var definition: AbilityDefinition = _player.ability_pool.find(id)
	var tier: int = setting["tier"] + step
	# Skip tiers that give this ability nothing, such as most Mythics.
	var chosen: Array[AbilityMilestone] = definition.get_options(AbilityTier.Tier.RARE, []).slice(setting["form"], setting["form"] + 1)
	while tier > 0 and tier < AbilityTier.COUNT and definition.get_options(tier, _player.fusions.get_held(), [], chosen).is_empty():
		tier += step
	if tier < _OFF or tier >= AbilityTier.COUNT:
		return
	if setting["tier"] == _OFF and not _player.loadout.has_free_slot():
		_note.text = "All six slots are full. Turn an ability off first."
		return
	setting["tier"] = tier
	_give(id)


func _switch_form(id: StringName) -> void:
	var forms: int = _player.ability_pool.find(id).get_options(AbilityTier.Tier.RARE, []).size()
	_get_setting(id)["form"] = (int(_get_setting(id)["form"]) + 1) % forms
	_give(id)


func _switch_epic(id: StringName) -> void:
	var choices: Array[StringName] = _get_transformations(_player.ability_pool.find(id))
	var next: int = choices.find(_get_setting(id)["epic"]) + 1
	_get_setting(id)["epic"] = choices[next % choices.size()]
	_give(id)


func _give(id: StringName) -> void:
	var setting: Dictionary = _get_setting(id)
	if setting["tier"] == _OFF:
		TrainingBuild.remove_ability(_player, id)
	else:
		TrainingBuild.set_ability(_player, id, setting["tier"], setting["form"], 0, false, setting["epic"])
	_refresh()


func _fill_extras() -> void:
	_heading("CLASS  ·  tier for the next pick: " + AbilityTier.NAMES[_class_tier])
	var tiers: HFlowContainer = _flow()
	for tier in AbilityTier.COUNT:
		tiers.add_child(_button(AbilityTier.NAMES[tier], _set_class_tier.bind(tier), 90.0))
	var classes: HFlowContainer = _flow()
	for definition in _player.classes.catalog.classes:
		if (definition.schools.is_empty() or _school in definition.schools) and definition.schools.all(func(id: int) -> bool: return id in _get_schools()):
			classes.add_child(_button(definition.display_name, _set_class.bind(definition), 130.0))

	_heading("FUSIONS")
	var fusions: HFlowContainer = _flow()
	for fusion in Fusions.ALL:
		if _school not in fusion.schools:
			continue
		var text: String = fusion.display_name
		if _player.fusions.has(fusion.id):
			text += "  ✓"
		fusions.add_child(_button(text, _unlock.bind(fusion.id), 130.0))

	_heading("PASSIVES  ·  once to take, twice to upgrade")
	var simple: HFlowContainer = _flow()
	for passive in PlayerPassives.POOL.passives:
		var button: Button = _button(passive.title + _get_passive_mark(passive.id), _step_passive.bind(passive.id), 110.0)
		button.tooltip_text = passive.get_text(_player.passives.has(passive.id))
		simple.add_child(button)

	_heading(PlayerTrophies.PLURAL.to_upper() + "  ·  each click adds one")
	var trophies: HFlowContainer = _flow()
	for trophy in PlayerTrophies.get_pool().trophies:
		var button: Button = _button("%s  %d" % [trophy.title, _player.trophies.get_count(trophy.id)], _add_trophy.bind(trophy.id), 150.0)
		button.tooltip_text = trophy.text
		trophies.add_child(button)
	trophies.add_child(_button("Drop all", _drop_trophies, 110.0))

	_heading("OLD PASSIVES  ·  not in runs for now")
	var passives: HFlowContainer = _flow()
	for definition in _player.ability_pool.abilities:
		if definition.kind == AbilityDefinition.Kind.PASSIVE and definition.school == _school:
			var text: String = definition.display_name
			if _player.traits.has(definition.id):
				text += "  ✓"
			var button: Button = _button(text, _toggle_passive.bind(definition.id), 130.0)
			button.tooltip_text = definition.summary
			passives.add_child(button)

	var points: PackedStringArray = PackedStringArray()
	for attribute in PlayerStats.ATTRIBUTE_COUNT:
		points.append("%s %d" % [PlayerStats.NAMES[attribute], _player.stats.points[attribute]])
	_heading("ATTRIBUTES  ·  " + ", ".join(points))
	var attributes: HFlowContainer = _flow()
	attributes.add_child(_button("+20 to all", _add_points.bind(20), 130.0))
	attributes.add_child(_button("Reset", _add_points.bind(0), 130.0))
	attributes.add_child(_button("God mode: %s" % _on_off(_player.health.invulnerable), _toggle_god, 130.0))

	_heading("ENEMIES  ·  crowd of %d" % _horde.get_node("Spawner").target_count)
	var counts: HFlowContainer = _flow()
	for count: int in [0, 50, 150, 300, 500]:
		counts.add_child(_button(str(count), _set_crowd.bind(count), 60.0))
	var floors: HFlowContainer = _flow()
	for depth in range(1, 7):
		floors.add_child(_button("Floor %d" % depth, _set_floor.bind(depth), 90.0))
	var spawns: HFlowContainer = _flow()
	for boss: String in _BOSSES:
		spawns.add_child(_button(boss, _spawn_boss.bind(_BOSSES[boss]), 130.0))
	spawns.add_child(_button("10 Brutes", _spawn_brutes, 130.0))


func _set_class_tier(tier: int) -> void:
	_class_tier = tier
	_refresh()


func _set_class(definition: ClassDefinition) -> void:
	var starter: StringName = &""
	if _player.classes.starter != null and _player.classes.starter.schools[0] in definition.schools:
		starter = _player.classes.starter.id
	TrainingBuild.set_class(_player, definition.id, _class_tier, starter)
	_refresh()


func _unlock(id: StringName) -> void:
	TrainingBuild.unlock_fusion(_player, id)
	_refresh()


func _get_passive_mark(id: StringName) -> String:
	if _player.passives.is_upgraded(id):
		return "  ✓✓"
	if _player.passives.has(id):
		return "  ✓"
	return ""


## Off, then held, then upgraded, then off again.
func _step_passive(id: StringName) -> void:
	if _player.passives.is_upgraded(id):
		_player.passives.drop(id)
	else:
		_player.passives.take(id)
	_refresh()


func _add_trophy(id: StringName) -> void:
	_player.trophies.take(id)
	_refresh()


func _drop_trophies() -> void:
	_player.trophies.clear()
	_refresh()


func _toggle_passive(id: StringName) -> void:
	if _player.traits.has(id):
		_player.traits.remove(id)
	else:
		_player.traits.add(id)
	_refresh()


func _add_points(amount: int) -> void:
	for attribute in PlayerStats.ATTRIBUTE_COUNT:
		if amount == 0:
			_player.stats.add_points(attribute, -_player.stats.points[attribute])
		else:
			_player.stats.add_points(attribute, amount)
	_refresh()


func _toggle_god() -> void:
	_player.health.invulnerable = not _player.health.invulnerable
	_refresh()


func _set_crowd(count: int) -> void:
	_horde.get_node("Spawner").target_count = count
	_refresh()


## The mixed crowd of one floor, as it is late in the raid. The old one falls.
func _set_floor(depth: int) -> void:
	Ascent.depth = depth
	var spawner: Node = _horde.get_node("Spawner")
	spawner.mix.resize(_horde.enemy_types.size())
	FloorCast.current().fill_mix(spawner.mix, 600.0, 600.0)
	var hit: HitInfo = HitInfo.new()
	hit.damage = 1000000.0
	_horde.damage_circle(_player.global_position, 500.0, hit)
	if spawner.target_count == 0:
		spawner.target_count = 50
	_close()


func _spawn_boss(path: String) -> void:
	var boss: BigEnemy = (load(path) as PackedScene).instantiate() as BigEnemy
	Level.of(_player).add_child(boss)
	boss.global_position = _player.global_position + SkillAim.get_flat_direction(_player) * 10.0
	GameEvents.boss_awakened.emit(boss)
	_close()


func _spawn_brutes() -> void:
	for n in 10:
		_horde.spawn(1, _player.global_position + Vector3.FORWARD.rotated(Vector3.UP, TAU * n / 10.0) * 9.0)
	_close()


func _on_off(value: bool) -> String:
	if value:
		return "on"
	return "off"


func _heading(text: String) -> void:
	_extras.add_child(UiKit.label(text, 17, UiKit.COLD))


func _flow() -> HFlowContainer:
	var flow: HFlowContainer = HFlowContainer.new()
	_extras.add_child(flow)
	return flow


func _button(text: String, action: Callable, width: float) -> Button:
	var button: Button = UiKit.button(text, 15)
	button.custom_minimum_size = Vector2(width, 32.0)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	return button


func _build() -> void:
	add_child(UiKit.shade(0.7))
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel())
	center.add_child(panel)
	var page: VBoxContainer = VBoxContainer.new()
	panel.add_child(page)
	page.add_child(UiKit.label("TRAINING  ·  [T] or [Esc] close", 24))
	_note = UiKit.label("", 16, UiKit.MUTED)
	page.add_child(_note)
	_tabs = HFlowContainer.new()
	page.add_child(_tabs)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 30)
	page.add_child(columns)
	_rows = VBoxContainer.new()
	_rows.custom_minimum_size = Vector2(840.0, 0.0)
	columns.add_child(_scroll(_rows, 860.0))
	_extras = VBoxContainer.new()
	_extras.custom_minimum_size = Vector2(760.0, 0.0)
	columns.add_child(_scroll(_extras, 780.0))


func _scroll(content: Control, width: float) -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(width, 700.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(content)
	return scroll
