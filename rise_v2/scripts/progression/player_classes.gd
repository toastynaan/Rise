class_name PlayerClasses
extends Node
## The player's class: which one they hold, which they can evolve into,
## and what holding one gives.
##
## Add as a child of Player, named "Classes". It expects siblings named
## "Abilities", "Stats", "Traits", "Skills" and "Experience".
##
## A new run starts with no class, shown as "Core-Touched". LevelUpFlow
## asks get_available() on every level and calls adopt() with the choice.
##
## Adopting a class gives its traits, and puts a hand-fired skill on a
## mouse button: Tier 1 gives its school's skill on the left button, Tier 2
## gives the second school's skill on the right button.

signal changed

const NO_CLASS_NAME: String = "Core-Touched"

@export var catalog: ClassCatalog

var current: ClassDefinition

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _loadout: AbilityLoadout = $"../Abilities"
@onready var _stats: PlayerStats = $"../Stats"
@onready var _traits: PlayerTraits = $"../Traits"
@onready var _skills: SkillSlots = $"../Skills"
@onready var _experience: Experience = $"../Experience"


func get_display_name() -> String:
	if current == null:
		return NO_CLASS_NAME
	return current.display_name


## The classes the player could evolve into right now.
func get_available() -> Array[ClassDefinition]:
	var result: Array[ClassDefinition] = []
	for definition in catalog.classes:
		if _can_adopt(definition):
			result.append(definition)
	return result


func adopt(definition: ClassDefinition) -> void:
	var previous: ClassDefinition = current
	current = definition
	for trait_name in definition.traits:
		_traits.add(trait_name)
	_grant_skill(definition, previous)
	Codex.discover(definition.id)
	changed.emit()


## Puts back a class carried over from the floor below. Its traits and
## skills are carried separately. See PlayerSnapshot.
func restore(definition: ClassDefinition) -> void:
	current = definition
	changed.emit()


## Adds the class's automatic attribute points. Called once per level.
func grant_level_points() -> void:
	if current == null:
		return
	for attribute in PlayerStats.ATTRIBUTE_COUNT:
		_stats.add_points(attribute, current.auto_points[attribute])


func _can_adopt(definition: ClassDefinition) -> bool:
	if _experience.level < definition.level_needed:
		return false
	for school in definition.schools:
		if _loadout.get_school_cards(school) < definition.cards_needed:
			return false
	if definition.tier == 1:
		return current == null
	# Tier 2 grows out of a Tier 1 class of one of its schools.
	return current != null and current.tier == 1 and current.schools[0] in definition.schools


func _grant_skill(definition: ClassDefinition, previous: ClassDefinition) -> void:
	var school: int = definition.schools[0]
	var slot: SkillSlots.Slot = SkillSlots.Slot.PRIMARY
	if definition.tier == 2 and previous != null:
		slot = SkillSlots.Slot.SECONDARY
		for candidate in definition.schools:
			if candidate != previous.schools[0]:
				school = candidate
	var skill: AbilityDefinition = _player.ability_pool.get_manual_skill(school)
	if skill != null:
		_skills.equip(slot, skill)
