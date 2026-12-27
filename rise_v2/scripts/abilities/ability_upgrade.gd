class_name AbilityUpgrade
extends Resource
## One number of an ability that upgrade cards can raise, for example
## "Enemies cut" on Severing Slash.
##
## Each ability lists its own upgrades in its data file. A card rolls one
## or two of them at random and adds steps to each. The number is
##   starting value + amount x steps taken
## An upgrade with all its steps taken is never rolled again.

## The name of the number in the ability's `base_values`.
@export var stat: String = ""
## What the card calls it, for example "Enemies cut".
@export var label: String = ""
## Added by each step. Negative for a number that should shrink, such as
## a cooldown.
@export var amount: float = 1.0
@export_range(1, 45) var max_steps: int = 5
## Only every so many of the ability's ranks may raise this number. 3 means
## at most every third rank. 1 is no limit.
@export_range(1, 10) var rank_gap: int = 1
## How likely a card is to roll this upgrade next to the ability's others.
@export var weight: float = 1.0
## Show the number as a percentage: 1.2 becomes "120%".
@export var as_percent: bool = false
## Written after the number, for example " s" or " m".
@export var unit: String = ""
## Optional. Words for single steps, used in place of the numbers. Entry 0
## is the first step. Leave an entry empty to show numbers for that step.
@export var step_texts: PackedStringArray = PackedStringArray()
## Optional. Numbers that are set when the last step is taken, for example
## {"pierce": 999.0, "cuts_walls": 1.0}.
@export var capstone: Dictionary = {}


func get_value(base: float, steps: int) -> float:
	return base + amount * steps


## True when one more step may be taken by an ability of `rank`.
func has_room(taken: int, rank: int) -> bool:
	return taken < max_steps and (taken + 1) * rank_gap <= rank + 1


## What a card shows for going from `from_steps` to `to_steps`, for
## example "Enemies cut  2 → 3".
func describe(base: float, from_steps: int, to_steps: int) -> String:
	if to_steps >= 1 and to_steps <= step_texts.size() and not step_texts[to_steps - 1].is_empty():
		return step_texts[to_steps - 1]
	return "%s  %s → %s" % [label, _format(get_value(base, from_steps)), _format(get_value(base, to_steps))]


func _format(number: float) -> String:
	if as_percent:
		return "%d%%" % roundi(number * 100.0)
	if is_equal_approx(number, roundf(number)):
		return "%d%s" % [roundi(number), unit]
	return "%s%s" % [("%.2f" % number).rstrip("0"), unit]
