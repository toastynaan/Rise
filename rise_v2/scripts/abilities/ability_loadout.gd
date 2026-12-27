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

## How many times the player has merged two abilities. Each merge opens the
## build to one more school. See CardDealer.
var merge_count: int = 0
## Slots gained beyond MAX_SLOTS, from the Heart Tree.
var extra_slots: int = 0
## The ids of the abilities that went into a merged one.
var merged_away: Array[StringName] = []

var _abilities: Array[Ability] = []
var _school_cards: Dictionary = {}

@onready var _player: PlayerController = get_parent() as PlayerController


func get_abilities() -> Array[Ability]:
	return _abilities


func has_free_slot() -> bool:
	return _abilities.size() < MAX_SLOTS + extra_slots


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


## Gives an owned ability that is maxed one card more.
func add_extra_rank(definition: AbilityDefinition) -> void:
	var ability: Ability = find(definition)
	if ability == null:
		return
	ability.add_extra_rank()
	count_card(definition.school)
	changed.emit()


## Raises an owned ability's tier by a card.
func raise_tier(definition: AbilityDefinition, tier: int) -> void:
	var ability: Ability = find(definition)
	if ability == null:
		return
	ability.set_tier(tier)
	ability.bought_tiers += 1
	count_card(definition.school)
	changed.emit()


## Turns an owned ability into another one. It stays in its slot and keeps
## its tier and its number of ranks. No card is counted.
func swap(old: Ability, definition: AbilityDefinition) -> Ability:
	var fresh: Ability = (definition.behaviour as GDScript).new() as Ability
	fresh.setup(definition, _player)
	add_child(fresh)
	fresh.set_tier(old.tier)
	fresh.bought_tiers = old.bought_tiers
	fresh.extra_ranks = old.extra_ranks
	fresh.set_grades(old.get_raises(), [])
	fresh.upgrade_evenly(old.rank - 1)
	_abilities[_abilities.find(old)] = fresh
	old.queue_free()
	changed.emit()
	return fresh


## Makes one ability out of two. It takes the first one's slot, and the
## second one's slot is free again. It starts with the ranks of both, and
## with the better grade of the two in each place.
func merge(first: Ability, second: Ability, definition: AbilityDefinition) -> Ability:
	var ranks: int = first.rank + second.rank
	var highest: int = maxi(first.tier, second.tier)
	var grades: Array[int] = AbilityGrades.best_of(first.get_grades(), second.get_grades())
	var merged: Ability = swap(first, definition)
	merged.set_grades([0, 0, 0], grades)
	merged.set_tier(highest)
	merged.upgrade_evenly(mini(ranks, merged.get_max_rank()) - merged.rank)
	merged.extra_ranks += second.extra_ranks
	remove(second)
	merge_count += 1
	merged_away.append_array([first.definition.id, second.definition.id])
	return merged


## The owned abilities of a school, highest rank first.
func get_school_abilities(school: int) -> Array[Ability]:
	var result: Array[Ability] = _abilities.filter(func(ability: Ability) -> bool: return ability.definition.school == school)
	result.sort_custom(func(a: Ability, b: Ability) -> bool: return a.rank > b.rank)
	return result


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
