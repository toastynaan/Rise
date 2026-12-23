class_name AbilityLoadout
extends Node3D
## The automatic abilities the player owns. Up to six.
##
## Attach to a Node3D child of Player, named "Abilities". Each owned
## ability is a child node running its own script.
##
## It also counts how many cards the player has spent on each school. That
## count is the player's mastery of the school. Classes and Fusions are
## earned with it.

signal changed
## A card was spent on a school.
signal mastery_changed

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
func get_rank(definition: AbilityDefinition) -> int:
	var ability: Ability = find(definition)
	if ability == null:
		return 0
	return ability.rank


## Adds a new ability at rank 1 and the given tier.
func add(definition: AbilityDefinition, tier: int = AbilityTier.Tier.COMMON) -> Ability:
	var ability: Ability = (definition.behaviour as GDScript).new() as Ability
	ability.setup(definition, _player)
	add_child(ability)
	ability.set_tier(tier)
	_abilities.append(ability)
	count_card(definition.school)
	changed.emit()
	return ability


## Takes an ability away. The cards spent on its school stay counted.
func remove(ability: Ability) -> void:
	_abilities.erase(ability)
	ability.queue_free()
	changed.emit()


## Raises an owned ability. `rolls` maps a stat name to the steps to add.
func upgrade(definition: AbilityDefinition, rolls: Dictionary) -> void:
	var ability: Ability = find(definition)
	if ability == null:
		return
	ability.upgrade(rolls)
	count_card(definition.school)
	changed.emit()


## Raises an owned ability's tier by a card.
func raise_tier(definition: AbilityDefinition, tier: int) -> void:
	var ability: Ability = find(definition)
	if ability == null:
		return
	ability.set_tier(tier)
	count_card(definition.school)
	changed.emit()


## Records one card spent on a school. Passives and movement skills call
## this too, because every card counts toward a class.
func count_card(school: int) -> void:
	_school_cards[school] = get_school_cards(school) + 1
	mastery_changed.emit()


func get_school_cards(school: int) -> int:
	return _school_cards.get(school, 0)


## Every school's card count, for carrying the build to the next floor.
func get_all_school_cards() -> Dictionary:
	return _school_cards.duplicate()


func set_all_school_cards(cards: Dictionary) -> void:
	_school_cards = cards.duplicate()
	mastery_changed.emit()
	changed.emit()
