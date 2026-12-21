class_name Experience
extends Node
## The player's experience and level.
##
## Add as a child of Player, named "Experience".
##
## Experience arrives from XpOrbs. The cost of the next level is
##   base_cost + cost_per_level x level + cost_growth x level^3
## The first levels come every few seconds. The cubic part makes later
## levels cost far more, because a late build kills twenty times as fast.

signal xp_changed(current: int, needed: int)
signal leveled_up(new_level: int)

@export var base_cost: int = 6
@export var cost_per_level: int = 5
@export var cost_growth: float = 0.25

var level: int = 1
var current_xp: int = 0


func get_needed_xp() -> int:
	return base_cost + cost_per_level * level + roundi(cost_growth * level * level * level)


func add(amount: int) -> void:
	current_xp += amount
	while current_xp >= get_needed_xp():
		current_xp -= get_needed_xp()
		level += 1
		leveled_up.emit(level)
	xp_changed.emit(current_xp, get_needed_xp())
