class_name CommonRules
extends BladeRules
## Runs the passives of the six Common classes: Warrior, Mage, Rogue,
## Guardian, Berserker and Summoner.
##
## Add as a child of Player, named "CommonRules". It expects a sibling named
## "Traits". Works like BladeRules: one script for each passive. Each script
## holds its numbers, and the better ones its upgrade gives.

const COMMON_RULES: Dictionary = {
	&"front_line": preload("res://scripts/classes/common/front_line.gd"),
	&"second_wind": preload("res://scripts/classes/common/second_wind.gd"),
	&"double_cast": preload("res://scripts/classes/common/double_cast.gd"),
	&"lingering": preload("res://scripts/classes/common/lingering.gd"),
	&"first_cut": preload("res://scripts/classes/common/first_cut.gd"),
	&"light_feet": preload("res://scripts/classes/common/light_feet.gd"),
	&"brace": preload("res://scripts/classes/common/brace.gd"),
	&"hold_ground": preload("res://scripts/classes/common/hold_ground.gd"),
	&"rage": preload("res://scripts/classes/common/rage.gd"),
	&"bloodied": preload("res://scripts/classes/common/bloodied.gd"),
	&"grave_call": preload("res://scripts/classes/common/grave_call.gd"),
	&"pack_leader": preload("res://scripts/classes/common/pack_leader.gd"),
	&"ruin": preload("res://scripts/classes/common/ruin.gd"),
}


func _get_rules() -> Dictionary:
	return COMMON_RULES
