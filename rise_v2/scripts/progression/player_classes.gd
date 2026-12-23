class_name PlayerClasses
extends Node
## The player's class: which one they hold, at which tier, and what they
## can become next.
##
## Add as a child of Player, named "Classes". It expects siblings named
## "Abilities", "Stats", "Traits", "Skills", "Fusions" and "Experience".
##
## A new run starts with no class, shown as "Core-Touched". At each level in
## EvolutionRules.LEVELS there is always an evolution. The player's cards
## decide how rare the offers are, never whether there are any. An earlier
## class never limits a later one.
##
## This script makes the offers and holds the class. EvolutionFlow asks the
## player, ClassPowers changes abilities, and PlayerPassives holds passives.

signal changed

const NO_CLASS_NAME: String = "Core-Touched"
## Attribute points per level, by class tier.
const FIXED_POINTS: Array[int] = [2, 2, 2, 3, 3, 4]
const FREE_POINTS: Array[int] = [1, 1, 2, 2, 3, 3]
## Points the first class puts in each of its two attributes at once.
const FIRST_POINTS: int = 5
## Cards needed in each school of a class of three.
const TRIPLE_CARDS: int = 30

@export var catalog: ClassCatalog

var current: ClassDefinition
## The last class of a single school the player held.
var starter: ClassDefinition
var tier: int = EvolutionRules.NO_CLASS
## How many evolutions the player has taken.
var evolutions: int = 0

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _loadout: AbilityLoadout = $"../Abilities"
@onready var _stats: PlayerStats = $"../Stats"
@onready var _traits: PlayerTraits = $"../Traits"
@onready var _skills: SkillSlots = $"../Skills"
@onready var _fusions: Fusions = $"../Fusions"
@onready var _experience: Experience = $"../Experience"


func get_display_name() -> String:
	if current == null:
		return NO_CLASS_NAME
	return current.get_name_at(tier)


## The class's name with its tier, for example "Pyromancer  ·  Uncommon".
func get_title() -> String:
	if current == null:
		return NO_CLASS_NAME
	return "%s  ·  %s" % [get_display_name(), AbilityTier.NAMES[tier]]


## What the player could become right now. Empty between evolutions.
func get_offers() -> Array[ClassOffer]:
	var offers: Array[ClassOffer] = []
	if not EvolutionRules.is_due(_experience.level, evolutions):
		return offers
	var cards: Dictionary = _loadout.get_all_school_cards()
	var schools: Array = []
	if current != null:
		schools = current.schools
	var is_strong: bool = EvolutionRules.is_strong(evolutions, cards, schools)
	var next: int = EvolutionRules.get_next_tier(evolutions, tier, is_strong)
	for definition in catalog.classes:
		if evolutions == 0 and definition.get_lowest_tier() == AbilityTier.Tier.COMMON:
			offers.append(_make_offer(definition, AbilityTier.Tier.COMMON))
		elif _can_become(definition, next, cards):
			offers.append(_make_offer(definition, next))
	return offers


## Takes an offer: one evolution is spent.
func take(offer: ClassOffer) -> void:
	if evolutions == 0:
		for attribute in offer.definition.fixed_attributes:
			_stats.add_points(attribute, FIRST_POINTS)
	evolutions += 1
	adopt(offer.definition, offer.tier)


## Makes the player a `definition` of `new_tier`.
func adopt(definition: ClassDefinition, new_tier: int = 0) -> void:
	if definition.schools.size() == 1:
		starter = definition
	var is_new: bool = current != definition
	current = definition
	tier = maxi(tier, new_tier)
	for fusion in definition.get_fusions():
		_fusions.unlock(Fusions.find_definition(fusion))
	for step in definition.steps:
		if step.tier <= tier and comes_by_itself(step):
			_traits.add(step.trait_name)
	if is_new:
		_equip(SkillSlots.Slot.PRIMARY, definition.primary_skill)
		_equip(SkillSlots.Slot.MOVEMENT, definition.movement_skill)
	Codex.discover(definition.id)
	changed.emit()


## Puts back a class carried over from the floor below. Its traits and
## skills are carried separately. See PlayerSnapshot.
func restore(definition: ClassDefinition, first: ClassDefinition, carried_tier: int, taken: int) -> void:
	current = definition
	starter = first
	tier = carried_tier
	evolutions = taken
	changed.emit()


## Forgets the class. Its traits stay. For the training menu.
func clear() -> void:
	current = null
	starter = null
	tier = EvolutionRules.NO_CLASS
	evolutions = 0
	changed.emit()


## Adds the class's attribute points for one level. The fixed ones go to
## the class's two attributes and the rest are the player's to spend.
func grant_level_points() -> void:
	if current == null:
		return
	var fixed: int = FIXED_POINTS[tier]
	_stats.add_points(current.fixed_attributes[0], ceili(fixed * 0.5))
	_stats.add_points(current.fixed_attributes[1], floori(fixed * 0.5))
	_stats.grant_free_points(FREE_POINTS[tier])


## What the class gives by itself, lowest tier first. Its passives are in
## PlayerPassives.
func get_steps() -> Array[ClassStep]:
	var result: Array[ClassStep] = []
	if current == null:
		return result
	for wanted in tier + 1:
		var step: ClassStep = current.get_step(wanted)
		if step != null and comes_by_itself(step):
			result.append(step)
	return result


## Steps up to Rare are passives to pick from, and some Epic ones are the
## upgrade of a passive. All others come with the tier.
static func comes_by_itself(step: ClassStep) -> bool:
	return step.tier > AbilityTier.Tier.RARE and not PlayerPassives.UPGRADES.has_trait(step.trait_name)


## True when `definition` exists at `next` and the player's cards fit it.
func _can_become(definition: ClassDefinition, next: int, cards: Dictionary) -> bool:
	if definition.schools.is_empty() or definition.get_lowest_tier() > next:
		return false
	var needed: int = 1
	if evolutions == 0:
		needed = EvolutionRules.FIRST_CARDS
	elif definition.schools.size() > 2:
		needed = TRIPLE_CARDS
	for school in definition.schools:
		if cards.get(school, 0) < needed:
			return false
	return true


func _make_offer(definition: ClassDefinition, new_tier: int) -> ClassOffer:
	return ClassOffer.make(definition, new_tier, ClassOfferText.write(_player, definition, new_tier))


func _equip(slot: SkillSlots.Slot, id: StringName) -> void:
	var skill: AbilityDefinition = _player.ability_pool.find(id)
	if skill != null and not _skills.has_equipped(skill):
		_skills.equip(slot, skill)
