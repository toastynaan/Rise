class_name StatusRules
extends RefCounted
## The numbers of the status rules that a passive card can change.
##
## Owned by HordeStatus (`horde.status.rules`). StatusTraits, on the
## player, sets them when the player picks a passive. reset() holds the
## values they have with no passive.

## How many enemies the fire of a burning body jumps to.
var spread_count: int
## The share of its strength the fire keeps when it jumps.
var spread_keep: float
## How many enemies one shock arc strikes.
var arc_targets: int
## Added to the share of extra damage a Corrupted enemy takes.
var corrupt_bonus: float
## Damage of the burst when a Frozen enemy dies. 0 for no burst.
var shatter_damage: float
## How many enemies the burst of a Ruptured body Ruptures in turn.
var rupture_targets: int


func _init() -> void:
	reset()


## Puts every number back to its value with no passive.
func reset() -> void:
	spread_count = 2
	spread_keep = 0.6
	arc_targets = 1
	corrupt_bonus = 0.0
	shatter_damage = 0.0
	rupture_targets = 1
