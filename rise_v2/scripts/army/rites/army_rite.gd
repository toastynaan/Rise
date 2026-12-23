class_name ArmyRite
extends RefCounted
## Base script for one passive or class step of Necromancy. ArmyRites
## owns them and calls the functions below. Each rite checks its own
## trait.

var army: ArmySim


func _init(owner_army: ArmySim) -> void:
	army = owner_army


## Override: called every physics tick.
func step(_delta: float) -> void:
	pass


## Override: a swarm enemy died.
func on_kill(_death: DeathInfo) -> void:
	pass


## Override: a summon of the standing army fell. `grave` may be null.
func on_fall(_summon: Summon, _grave: Grave) -> void:
	pass
