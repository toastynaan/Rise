class_name BuildSummaryScreen
extends CanvasLayer
## The build summary: the player's upgrades, tags, synergies and evolution.
##
## Scene: scenes/ui/build_summary_screen.tscn. It reads the player's
## Upgrades, Synergies and Evolution nodes, found through PlayerParts.
##
## The build_summary action (Tab) opens and closes it. The game is paused
## while it is open. It will not open while something else has paused the
## game, such as the level-up screen.
##
## This node keeps running while the game is paused (Process Mode: Always).

@export var heading_color: Color = Color("#e8dfc8")
@export var active_color: Color = Color("#ffd98a")
@export var muted_color: Color = Color("#8f9bb8")

var _upgrades: UpgradeManager
var _synergies: SynergyManager
var _evolution: EvolutionComponent

@onready var _panel: Control = %Panel
@onready var _upgrade_list: Container = %UpgradeList
@onready var _tag_list: Container = %TagList
@onready var _synergy_list: Container = %SynergyList
@onready var _evolution_list: Container = %EvolutionList


func _ready() -> void:
	_panel.hide()
	_upgrades = PlayerParts.find_upgrades(get_tree())
	_synergies = PlayerParts.find_synergies(get_tree())
	_evolution = PlayerParts.find_evolution(get_tree())


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("build_summary"):
		return

	if is_open():
		close()
	elif not get_tree().paused:
		open()


func is_open() -> bool:
	return _panel.visible


func open() -> void:
	if _upgrades == null or _synergies == null or _evolution == null:
		return
	_fill_upgrades()
	_fill_tags()
	_fill_synergies()
	_fill_evolution()
	_panel.show()
	get_tree().paused = true


func close() -> void:
	_panel.hide()
	get_tree().paused = false


func _fill_upgrades() -> void:
	_clear(_upgrade_list)
	for upgrade: UpgradeDefinition in _upgrades.get_owned_upgrades():
		var title: String = "%s  x%d" % [upgrade.display_name, _upgrades.get_stacks(upgrade)]
		_add_line(_upgrade_list, title, BuildStyle.get_rarity_color(upgrade.rarity))
		_add_line(_upgrade_list, upgrade.description, muted_color, true)
	if _upgrade_list.get_child_count() == 0:
		_add_line(_upgrade_list, "No upgrades yet.", muted_color)


func _fill_tags() -> void:
	_clear(_tag_list)
	var counts: Dictionary[StringName, int] = _upgrades.get_tag_counts()
	for tag: StringName in counts:
		_add_line(_tag_list, "%s  %d" % [BuildStyle.get_tag_name(tag), counts[tag]], heading_color)
	if counts.is_empty():
		_add_line(_tag_list, "No tags yet.", muted_color)


func _fill_synergies() -> void:
	_clear(_synergy_list)
	for synergy: SynergyDefinition in _synergies.synergies:
		if _synergies.is_active(synergy):
			_add_line(_synergy_list, "%s  ·  ACTIVE" % synergy.display_name, active_color)
		else:
			_add_line(_synergy_list, synergy.display_name, heading_color)
			_add_line(_synergy_list, _get_progress_text(synergy), muted_color, true)
		_add_line(_synergy_list, synergy.description, muted_color, true)


func _fill_evolution() -> void:
	_clear(_evolution_list)
	for piece: EvolutionDefinition in _evolution.get_all_shown():
		_add_line(_evolution_list, piece.display_name, heading_color)
	if _evolution_list.get_child_count() == 0:
		_add_line(_evolution_list, "Awakens at level %d." % _evolution.get_first_level(), muted_color)


## What a synergy still needs. Example: "Martial 2 / 2  ·  Blood 1 / 2".
func _get_progress_text(synergy: SynergyDefinition) -> String:
	var parts: PackedStringArray = []
	for tag: StringName in synergy.required_tags:
		var needed: int = synergy.required_tags[tag]
		var owned: int = mini(_upgrades.get_tag_count(tag), needed)
		parts.append("%s %d / %d" % [BuildStyle.get_tag_name(tag), owned, needed])
	return "  ·  ".join(parts)


func _add_line(list: Container, text: String, color: Color, small: bool = false) -> void:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", color)
	if small:
		label.add_theme_font_size_override("font_size", 18)
	else:
		label.add_theme_font_size_override("font_size", 26)
	list.add_child(label)


func _clear(list: Container) -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
