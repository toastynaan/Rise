class_name Experience
extends Node
## The player's XP and level for the current run.
##
## Add as a child of Player, named "Experience". XP orbs call add_xp().
## The level-up screen and the HUD listen to the signals.

signal xp_changed(current: int, needed: int)
signal leveled_up(new_level: int)

## XP needed to go from level 1 to level 2.
@export var first_level_xp: int = 4
## Extra XP each later level needs on top of the one before.
@export var xp_growth_per_level: int = 3

var _level: int = 1
var _xp: int = 0


func get_level() -> int:
	return _level


func get_xp() -> int:
	return _xp


## XP needed to finish the current level.
func get_xp_needed() -> int:
	return first_level_xp + xp_growth_per_level * (_level - 1)


func add_xp(amount: int) -> void:
	_xp += amount
	# One big pickup can be worth more than one level.
	while _xp >= get_xp_needed():
		_xp -= get_xp_needed()
		_level += 1
		leveled_up.emit(_level)
	xp_changed.emit(_xp, get_xp_needed())
