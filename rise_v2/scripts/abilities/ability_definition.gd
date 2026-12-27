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
## `milestones` lists what it gains at each tier. See AbilityMilestone.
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
## The Fusion that unlocks this card, for example &"sword_dominion".
## Empty for an ordinary card. See Fusions.
@export var fusion: StringName = &""
## The script that runs the ability. It extends Ability or ManualSkill.
## Leave empty for a passive that is only a trait.
@export var behaviour: Script
## False for an ability that cannot carry the first minute alone, such
## as one that only gathers enemies. The core never offers those as the
## first ability of a run.
@export var can_start_run: bool = true
## True for a school's big moves. They are not dealt early: a class turns a
## basic ability into one. See ClassDefinition.big_move and CardDealer.
@export var is_big_move: bool = false
## True for an ability made by merging two at Epic. It is never dealt, and
## it holds more ranks.
@export var is_merged: bool = false
## The status every hit of this ability leaves on its target. How long
## and how strong come from the numbers "status_time" and "status_power".
## See Status.
@export var status: Status.Kind = Status.Kind.NONE
## How well it uses hit damage, attack speed and damage over time, in that
## order. A form can change them. See AbilityGrades.
@export var grades: Array[int] = [2, 2, 2]
## One line that says what the ability does when it is first picked.
@export_multiline var summary: String = ""
@export var base_values: Dictionary = {}
@export var upgrades: Array[AbilityUpgrade] = []
@export var milestones: Array[AbilityMilestone] = []


## The ability's rank with every upgrade step taken.
func get_total_ranks() -> int:
	var rank: int = 1
	for upgrade in upgrades:
		rank += upgrade.max_steps
	return rank


func find_upgrade(stat: String) -> AbilityUpgrade:
	for upgrade in upgrades:
		if upgrade.stat == stat:
			return upgrade
	return null


func find_milestone(milestone_id: StringName) -> AbilityMilestone:
	for milestone in milestones:
		if milestone.id == milestone_id:
			return milestone
	return null


## What the ability can gain at `tier`. See AbilityMilestone.is_open().
func get_options(tier: int, held: Array[StringName], mixed: Array[StringName] = [], chosen: Array[AbilityMilestone] = []) -> Array[AbilityMilestone]:
	var options: Array[AbilityMilestone] = []
	for milestone in milestones:
		if milestone.tier == tier and milestone.is_open(held, mixed, chosen):
			options.append(milestone)
	return options


## The next tier above `tier` that gives this ability anything. -1 when
## there is none.
func get_next_tier(tier: int, held: Array[StringName], mixed: Array[StringName] = [], chosen: Array[AbilityMilestone] = []) -> int:
	for next in range(tier + 1, AbilityTier.COUNT):
		if not get_options(next, held, mixed, chosen).is_empty():
			return next
	return -1


## Every number of the ability after the steps in `steps` (stat name to
## steps taken) and the forms in `chosen`.
func get_values(steps: Dictionary, chosen: Array[AbilityMilestone] = []) -> Dictionary:
	var values: Dictionary = base_values.duplicate()
	for upgrade in upgrades:
		var taken: int = steps.get(upgrade.stat, 0)
		if taken > 0:
			values[upgrade.stat] = upgrade.get_value(base_values.get(upgrade.stat, 0.0), taken)
	for form in chosen:
		form.apply(values)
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
