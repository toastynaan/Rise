class_name AbilityDefinition
extends Resource
## The data for one thing a level-up card can give: an automatic ability, a
## passive, a manual class skill or a movement skill.
##
## Make one .tres file per ability in resources/abilities/ and add it to
## resources/abilities/ability_pool.tres.
##
## `base_values` holds the ability's numbers when it is first picked, for
## example {"damage": 10.0, "cooldown": 1.3, "pierce": 1.0}. An ability
## starts weak on purpose.
##
## `upgrades` lists the numbers its cards can raise. See AbilityUpgrade.
## The script in `behaviour` reads the numbers by name.

enum Kind {
	## Fires by itself on a cooldown. Takes one of the six ability slots.
	AUTO,
	## Changes a rule. Takes no slot. Its id becomes a player trait.
	PASSIVE,
	## Fired by hand with a mouse button. Granted by a class.
	MANUAL,
	## Fired by hand from the movement slot (Shift).
	MOVEMENT,
}

@export var id: StringName = &""
@export var display_name: String = ""
@export var school: Schools.School = Schools.School.BLADE
@export var kind: Kind = Kind.AUTO
## The script that runs the ability. It extends Ability or ManualSkill.
## Leave empty for a passive that is only a trait.
@export var behaviour: Script
## False for an ability that cannot carry the first minute alone, such
## as one that only gathers enemies. The core never offers those as the
## first ability of a run.
@export var can_start_run: bool = true
## One line that says what the ability does when it is first picked.
@export_multiline var summary: String = ""
@export var base_values: Dictionary = {}
@export var upgrades: Array[AbilityUpgrade] = []


## The ability's level with every upgrade step taken.
func get_max_level() -> int:
	var level: int = 1
	for upgrade in upgrades:
		level += upgrade.max_steps
	return level


func find_upgrade(stat: String) -> AbilityUpgrade:
	for upgrade in upgrades:
		if upgrade.stat == stat:
			return upgrade
	return null


## Every number of the ability after the steps in `steps` (stat name to
## steps taken).
func get_values(steps: Dictionary) -> Dictionary:
	var values: Dictionary = base_values.duplicate()
	for upgrade in upgrades:
		var taken: int = steps.get(upgrade.stat, 0)
		if taken > 0:
			values[upgrade.stat] = upgrade.get_value(base_values.get(upgrade.stat, 0.0), taken)
	# Capstones go last so that they win over a plain step.
	for upgrade in upgrades:
		if steps.get(upgrade.stat, 0) >= upgrade.max_steps:
			values.merge(upgrade.capstone, true)
	return values


## One line per upgrade in `rolls` (stat name to steps added), for a card.
func describe_rolls(steps: Dictionary, rolls: Dictionary) -> String:
	var lines: PackedStringArray = PackedStringArray()
	for upgrade in upgrades:
		if not rolls.has(upgrade.stat):
			continue
		var from: int = steps.get(upgrade.stat, 0)
		lines.append(upgrade.describe(base_values.get(upgrade.stat, 0.0), from, from + rolls[upgrade.stat]))
	return "\n".join(lines)
