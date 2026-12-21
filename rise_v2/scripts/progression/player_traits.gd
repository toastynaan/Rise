class_name PlayerTraits
extends Node
## The rule changes the player currently has, as a set of names.
##
## Add as a child of Player, named "Traits".
##
## A trait comes from a passive card (its ability id) or from a class (the
## names in ClassDefinition.traits). Systems ask has() before applying a
## rule, for example `traits.has(&"bleeding_edge")`.
##
## Trait names in use:
##   bleeding_edge, aftershock, momentum, whetstone   passives
##   execute, wave_pierce                             Severer
##   body_impacts                                     Kineticist
##   army_cap_bonus, cheap_reraise                    Necromancer
##   orbit_follows_well, thrown_slice                 Sword Emperor
##   army_seeks_well, hurl_skeletons                  Grave Warlord
##   army_blades, slash_echo                          Deathblade

signal changed

var _traits: Dictionary = {}


func add(trait_name: StringName) -> void:
	_traits[trait_name] = true
	changed.emit()


func has(trait_name: StringName) -> bool:
	return _traits.has(trait_name)


func get_all() -> Array:
	return _traits.keys()
