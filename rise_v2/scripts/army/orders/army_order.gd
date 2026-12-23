class_name ArmyOrder
extends RefCounted
## Base script for something the army does together: a charge, a line, a
## ring. ArmySim holds them in `orders`, the most important first.
##
## A new order extends this script and overrides the functions below. An
## active order gives summons a place to stand. One without a place acts
## on its own.

var army: ArmySim


func _init(owner_army: ArmySim) -> void:
	army = owner_army


## Override: true while it gives out places.
func is_active() -> bool:
	return false


## Override: called every tick, active or not.
func step(_delta: float) -> void:
	pass


## Override: where this summon should stand, or Vector3.INF for none. It
## is asked every tick, so keep it cheap.
func get_place(_summon: Summon) -> Vector3:
	return Vector3.INF


## Override: how fast they walk to their places. 1 is normal.
func get_pace() -> float:
	return 1.0


## Override: true when they must keep their place even while they strike.
func is_strict() -> bool:
	return false


## Override: true if the order saves a summon that has just fallen.
func catches_fall(_summon: Summon) -> bool:
	return false
