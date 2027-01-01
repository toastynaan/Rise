class_name Experience
extends Node
## The player's experience and level.
##
## Add as a child of Player, named "Experience".
##
## Experience arrives from XpOrbs. The cost of the next level is
##   base_cost + cost_per_level x level + cost_curve x level^2
## up to level `bend_at`. From there on it only grows with the square root of
## the level, and there is no highest level, so a long run keeps climbing.
## Tougher enemies give much more, so each floor scales what its enemies give
## (FloorPlan.xp_scale). Passives and finds can raise what the player gets.
##
## The first levels are cheap. A floor opens with few enemies, and a new
## build must be able to level on them. The squared part makes later levels
## cost more, because a late build kills thirty times as fast. The aim is
## levels 45, 95 and 160 at the end of floors 1, 2 and 3. Check it with
## tests/run_bot.sh.

signal xp_changed(current: int, needed: int)
signal leveled_up(new_level: int)

@export var base_cost: int = 3
@export var cost_per_level: int = 3
@export var cost_curve: float = 0.4
@export var bend_at: int = 45

var level: int = 1
var current_xp: int = 0

## Experience below one whole point, kept for the next orb.
var _rest: float = 0.0

@onready var _stats: PlayerStats = $"../Stats"


func get_needed_xp() -> int:
	return get_cost(level)


## What the level after `from_level` costs.
func get_cost(from_level: int) -> int:
	var counted: int = mini(from_level, bend_at)
	var cost: float = base_cost + cost_per_level * counted + cost_curve * counted * counted
	return roundi(cost * sqrt(maxf(float(from_level) / bend_at, 1.0)))


func add(amount: int) -> void:
	_rest += amount * Ascent.plan.xp_scale * _stats.get_experience_multiplier()
	var whole: int = floori(_rest + 0.0001)
	_rest -= whole
	current_xp += whole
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
