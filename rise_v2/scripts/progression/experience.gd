class_name Experience
extends Node
## The player's experience and level.
##
## Add as a child of Player, named "Experience".
##
## Experience arrives from XpOrbs. The cost of the next level is
##   base_cost + cost_per_level x level + cost_curve x level^2
##     + cost_growth x level^3
## The first levels are cheap: 6 experience for level 2, 12 for level 3,
## 21 for level 4. A floor opens with few enemies, and a new build must
## be able to level on them. The squared and cubed parts make later
## levels cost far more, because a late build kills thirty times as fast.

signal xp_changed(current: int, needed: int)
signal leveled_up(new_level: int)

@export var base_cost: int = 2
@export var cost_per_level: int = 3
@export var cost_curve: float = 0.5
@export var cost_growth: float = 0.2

var level: int = 1
var current_xp: int = 0


func get_needed_xp() -> int:
	return base_cost + cost_per_level * level + roundi(cost_curve * level * level + cost_growth * level * level * level)


func add(amount: int) -> void:
	current_xp += amount
	while current_xp >= get_needed_xp():
		current_xp -= get_needed_xp()
		level += 1
		leveled_up.emit(level)
	xp_changed.emit(current_xp, get_needed_xp())


## Puts back a level carried over from the floor below.
func restore(carried_level: int, carried_xp: int) -> void:
	level = carried_level
	current_xp = carried_xp
	xp_changed.emit(current_xp, get_needed_xp())
