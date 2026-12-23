class_name Experience
extends Node
## The player's experience and level.
##
## Add as a child of Player, named "Experience".
##
## Experience arrives from XpOrbs. The cost of the next level is
##   base_cost + cost_per_level x level + cost_curve x level^2
## up to level `flat_from`. From there on every level costs the same, so a
## long run keeps climbing. Tougher enemies give much more, so each floor
## scales what its enemies give (FloorPlan.xp_scale).
##
## The first levels are cheap. A floor opens with few enemies, and a new build must
## be able to level on them. The squared part makes later levels
## cost more, because a late build kills thirty times as fast. The aim is
## levels 45, 95 and 145 at the end of floors 1, 2 and 3. Check it with tests/run_bot.sh.

signal xp_changed(current: int, needed: int)
signal leveled_up(new_level: int)

@export var base_cost: int = 3
@export var cost_per_level: int = 3
@export var cost_curve: float = 0.4
@export var flat_from: int = 45

var level: int = 1
var current_xp: int = 0

## Experience below one whole point, kept for the next orb.
var _rest: float = 0.0


func get_needed_xp() -> int:
	var counted: int = mini(level, flat_from)
	return base_cost + cost_per_level * counted + roundi(cost_curve * counted * counted)


func add(amount: int) -> void:
	_rest += amount * Ascent.plan.xp_scale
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
