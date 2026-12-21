class_name AbilityLoadout
extends Node3D
## The automatic abilities the player owns. Up to six.
##
## Attach to a Node3D child of Player, named "Abilities". Each owned
## ability is a child node running its own script.
##
## It also counts how many cards the player has spent on each school.
## Classes are earned from those counts.

signal changed

const MAX_SLOTS: int = 6

var _abilities: Array[Ability] = []
var _school_cards: Dictionary = {}

@onready var _player: PlayerController = get_parent() as PlayerController


func get_abilities() -> Array[Ability]:
	return _abilities


func has_free_slot() -> bool:
	return _abilities.size() < MAX_SLOTS


## The owned ability made from `definition`, or null.
func find(definition: AbilityDefinition) -> Ability:
	for ability in _abilities:
		if ability.definition == definition:
			return ability
	return null


## 0 when the ability is not owned.
func get_level(definition: AbilityDefinition) -> int:
	var ability: Ability = find(definition)
	if ability == null:
		return 0
	return ability.level


## Adds a new ability at level 1. `rolls` are upgrade steps it starts
## with, from a rare card: stat name to steps.
func add(definition: AbilityDefinition, rolls: Dictionary = {}) -> Ability:
	var ability: Ability = (definition.behaviour as GDScript).new() as Ability
	ability.setup(definition, _player)
	add_child(ability)
	ability.upgrade(rolls)
	_abilities.append(ability)
	count_card(definition.school)
	changed.emit()
	return ability


## Raises an owned ability. `rolls` maps a stat name to the steps to add.
## However many steps, it counts as one card toward a class.
func upgrade(definition: AbilityDefinition, rolls: Dictionary) -> void:
	var ability: Ability = find(definition)
	if ability == null:
		return
	ability.upgrade(rolls)
	count_card(definition.school)
	changed.emit()


## Records one card spent on a school. Passives and movement skills call
## this too, because every card counts toward a class.
func count_card(school: int) -> void:
	_school_cards[school] = get_school_cards(school) + 1


func get_school_cards(school: int) -> int:
	return _school_cards.get(school, 0)


## Every school's card count, for carrying the build to the next floor.
func get_all_school_cards() -> Dictionary:
	return _school_cards.duplicate()


func set_all_school_cards(cards: Dictionary) -> void:
	_school_cards = cards.duplicate()
	changed.emit()
