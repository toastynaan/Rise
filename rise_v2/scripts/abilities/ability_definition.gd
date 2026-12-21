class_name AbilityDefinition
extends Resource
## The data for one thing a level-up card can give: an automatic ability, a
## passive, a manual class skill or a movement skill.
##
## Make one .tres file per ability in resources/abilities/ and add it to
## resources/abilities/ability_pool.tres.
##
## Numbers live in `rank_values`: one dictionary per rank, for example
##   rank 1: {"damage": 12.0, "cooldown": 1.1, "waves": 1.0}
##   rank 2: {"damage": 18.0}
## A rank only lists what changes. Anything it leaves out keeps the value
## from the rank below. The script in `behaviour` reads them by name.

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
## One line that says what the ability does.
@export_multiline var summary: String = ""
## What each rank adds, shown on the card for that rank.
@export var rank_texts: PackedStringArray = PackedStringArray()
@export var rank_values: Array[Dictionary] = []


func get_max_rank() -> int:
	return maxi(rank_values.size(), 1)


## The number called `key` at `rank` (1 is the first rank).
func get_value(rank: int, key: String, fallback: float = 0.0) -> float:
	for index in range(mini(rank, rank_values.size()) - 1, -1, -1):
		if rank_values[index].has(key):
			return rank_values[index][key]
	return fallback


func get_rank_text(rank: int) -> String:
	if rank >= 1 and rank <= rank_texts.size():
		return rank_texts[rank - 1]
	return summary
