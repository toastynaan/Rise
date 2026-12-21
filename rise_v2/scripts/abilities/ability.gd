class_name Ability
extends Node3D
## Base script for an automatic ability. One node per ability the player
## owns, made by AbilityLoadout as a child of Player/Abilities.
##
## This base runs the cooldown. When it runs out, _activate() is called.
## A new ability extends this script and overrides _activate().
##
## Numbers come from the ability's data file through value(), for example
## value("damage"). Upgrade cards raise them. See AbilityDefinition.

var definition: AbilityDefinition
var player: PlayerController
## 1 when first picked, plus one for every upgrade step taken.
var level: int = 1

var _cooldown_left: float = 0.6
## Steps taken of each upgrade, by stat name.
var _steps: Dictionary = {}
var _values: Dictionary = {}
## The forms picked at milestone levels, oldest first.
var _milestones: Array[AbilityMilestone] = []


## Called by AbilityLoadout before the node enters the scene.
func setup(ability_definition: AbilityDefinition, owner_player: PlayerController) -> void:
	definition = ability_definition
	player = owner_player
	name = String(ability_definition.id).to_pascal_case()
	_values = definition.get_values(_steps, _milestones)


## The number called `key` at the ability's current upgrades.
func value(key: String, fallback: float = 0.0) -> float:
	return _values.get(key, fallback)


func get_steps() -> Dictionary:
	return _steps


func get_milestones() -> Array[AbilityMilestone]:
	return _milestones


## The names of the forms picked so far, for example "  ·  Crosscut".
## Empty when there are none.
func get_form_text() -> String:
	var text: String = ""
	for form in _milestones:
		text += "  ·  " + form.title
	return text


func is_maxed() -> bool:
	return level >= definition.get_max_level()


## The milestone level the ability has reached and not yet picked a form
## for. 0 when it owes no choice.
func get_owed_milestone() -> int:
	return definition.get_owed_milestone(level, _milestones)


func choose_milestone(form: AbilityMilestone) -> void:
	_milestones.append(form)
	refresh()


## Puts back upgrades and forms carried over from the floor below.
func restore(steps: Dictionary, milestones: Array[AbilityMilestone]) -> void:
	_steps = steps.duplicate()
	_milestones = milestones.duplicate()
	refresh()


## Adds upgrade steps. `rolls` maps a stat name to the steps to add.
func upgrade(rolls: Dictionary) -> void:
	for stat: String in rolls:
		var entry: AbilityUpgrade = definition.find_upgrade(stat)
		if entry != null:
			_steps[stat] = mini(_steps.get(stat, 0) + int(rolls[stat]), entry.max_steps)
	refresh()


## Adds `count` steps, one to each upgrade in turn. For the sandbox and
## tests, where the result should not depend on luck.
func upgrade_evenly(count: int) -> void:
	var left: int = count
	while left > 0 and not is_maxed():
		for entry in definition.upgrades:
			if left > 0 and _steps.get(entry.stat, 0) < entry.max_steps:
				_steps[entry.stat] = _steps.get(entry.stat, 0) + 1
				left -= 1
		level = _count_level()
	refresh()


## Works the numbers out again. Called after every upgrade, and once by
## AbilityLoadout when the ability has entered the scene.
func refresh() -> void:
	_values = definition.get_values(_steps, _milestones)
	level = _count_level()
	_on_upgraded()


## 0 when the ability is about to fire, 1 just after it fired.
func get_cooldown_ratio() -> float:
	var cooldown: float = value("cooldown", 1.0)
	return clampf(_cooldown_left / cooldown, 0.0, 1.0)


func _physics_process(delta: float) -> void:
	_cooldown_left -= delta * player.stats.get_cooldown_rate()
	if _cooldown_left > 0.0:
		return
	if _activate():
		_cooldown_left = value("cooldown", 1.0)
	else:
		# Nothing to aim at. Look again shortly.
		_cooldown_left = 0.15


## Override: do the ability's effect. Return false if there was no target.
func _activate() -> bool:
	return false


## Override to react to an upgrade, for example to add blades.
func _on_upgraded() -> void:
	pass


## Shorthand for abilities: a finished hit with the player's bonuses,
## marked as dealt by this ability.
func make_hit(kind: HitInfo.Kind, damage: float, force: float) -> HitInfo:
	var hit: HitInfo = player.offense.make_hit(kind, damage, force)
	hit.source = definition.id
	return hit


## A radius or size with the player's area bonus.
func scaled_area(size: float) -> float:
	return size * player.stats.get_area_multiplier()


func _count_level() -> int:
	var total: int = 1
	for stat: String in _steps:
		total += _steps[stat]
	return total
