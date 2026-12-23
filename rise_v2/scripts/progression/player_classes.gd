class_name PlayerClasses
extends Node
## The player's class: which one they hold, at which tier, what they can
## evolve into and what holding it gives.
##
## Add as a child of Player, named "Classes". It expects siblings named
## "Abilities", "Stats", "Traits", "Skills", "Fusions" and "Experience".
##
## A new run starts with no class, shown as "Core-Touched". LevelUpFlow
## asks get_offers() on every level and calls take() with the choice.
##
## Tiers are earned one at a time, by level and by mastery (cards spent in
## the class's schools). Nothing is rolled. A missed tier is offered again
## on the next level-up after it is earned.
##
## `starter` is the first class. Its steps keep coming for the whole run.
## `current` is the same class, or the Fusion class the player took.

signal changed

const NO_CLASS_NAME: String = "Core-Touched"
const LEVELS: Array[int] = [10, 25, 50, 75, 100, 125]
## Mastery a class of one school needs for each tier.
const MASTERY: Array[int] = [5, 14, 30, 50, 70, 90]
## A first class is offered at Uncommon to a player with this much mastery
## of its school. Its first two steps then arrive together.
const _EARLY_MASTERY: int = 8
## Attribute points per level, by class tier.
const FIXED_POINTS: Array[int] = [2, 2, 2, 3, 3, 4]
const FREE_POINTS: Array[int] = [0, 1, 2, 2, 3, 3]

@export var catalog: ClassCatalog

var current: ClassDefinition
var starter: ClassDefinition
var tier: int = 0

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


## The class's name with its tier, for example "Severer  ·  Rare".
func get_title() -> String:
	if current == null:
		return NO_CLASS_NAME
	return "%s  ·  %s" % [get_display_name(), AbilityTier.NAMES[tier]]


## What the player could become right now. Empty most of the time.
func get_offers() -> Array[ClassOffer]:
	var offers: Array[ClassOffer] = []
	if current == null:
		if _experience.level < LEVELS[0]:
			return offers
		for definition in catalog.classes:
			if definition.is_fusion_class():
				continue
			var mastery: int = _loadout.get_school_cards(definition.schools[0])
			if mastery >= _EARLY_MASTERY:
				offers.append(_make_offer(definition, AbilityTier.Tier.UNCOMMON))
			elif mastery >= MASTERY[0]:
				offers.append(_make_offer(definition, AbilityTier.Tier.COMMON))
		return offers

	var next: int = tier + 1
	if next < AbilityTier.COUNT and _experience.level >= LEVELS[next] and _get_mastery(current) >= MASTERY[next]:
		offers.append(_make_offer(current, next))
	if not current.is_fusion_class() and _experience.level >= LEVELS[1]:
		for definition in catalog.classes:
			if definition.is_fusion_class() and _fusions.has(definition.fusion) and starter.schools[0] in definition.schools:
				var fusion_tier: int = maxi(tier, AbilityTier.Tier.UNCOMMON)
				if not offers.is_empty():
					fusion_tier = next
				offers.append(_make_offer(definition, fusion_tier))
	return offers


func take(offer: ClassOffer) -> void:
	adopt(offer.definition, offer.tier)


## Makes the player a `definition` of `new_tier`, with every step up to it.
func adopt(definition: ClassDefinition, new_tier: int = 0) -> void:
	if not definition.is_fusion_class():
		starter = definition
	var is_new: bool = current != definition
	current = definition
	tier = maxi(tier, new_tier)
	for line in _get_lines():
		for step in line.steps:
			if step.tier <= tier and step.trait_name != &"":
				_traits.add(step.trait_name)
	if is_new:
		_equip(SkillSlots.Slot.PRIMARY, definition.primary_skill)
		_equip(SkillSlots.Slot.MOVEMENT, definition.movement_skill)
	Codex.discover(definition.id)
	changed.emit()


## Puts back a class carried over from the floor below. Its traits and
## skills are carried separately. See PlayerSnapshot.
func restore(definition: ClassDefinition, first: ClassDefinition, carried_tier: int) -> void:
	current = definition
	starter = first
	tier = carried_tier
	changed.emit()


## Forgets the class. Its traits stay. For the training menu.
func clear() -> void:
	current = null
	starter = null
	tier = 0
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


## The steps the player has, lowest tier first, for the status window.
func get_steps() -> Array[ClassStep]:
	var result: Array[ClassStep] = []
	for wanted in tier + 1:
		for line in _get_lines():
			var step: ClassStep = line.get_step(wanted)
			if step != null:
				result.append(step)
	return result


## The class lines the player draws steps from.
func _get_lines() -> Array[ClassDefinition]:
	var lines: Array[ClassDefinition] = []
	if starter != null:
		lines.append(starter)
	if current != null and current != starter:
		lines.append(current)
	return lines


func _get_mastery(definition: ClassDefinition) -> int:
	var total: int = 0
	for school in definition.schools:
		total += _loadout.get_school_cards(school)
	return total


## Writes down what the player would gain that they do not have yet.
func _make_offer(definition: ClassDefinition, new_tier: int) -> ClassOffer:
	var parts: PackedStringArray = PackedStringArray()
	if definition != current:
		parts.append(definition.summary)
		var skill: AbilityDefinition = _player.ability_pool.find(definition.primary_skill)
		if skill != null:
			parts.append("LEFT MOUSE  %s: %s" % [skill.display_name, skill.summary])
	var lines: Array[ClassDefinition] = [definition]
	if starter != null and starter != definition:
		lines.append(starter)
	for line in lines:
		for step in line.steps:
			if step.tier <= new_tier and not _traits.has(step.trait_name):
				parts.append("%s: %s" % [step.title, step.text])
	return ClassOffer.make(definition, new_tier, "\n\n".join(parts))


func _equip(slot: SkillSlots.Slot, id: StringName) -> void:
	var skill: AbilityDefinition = _player.ability_pool.find(id)
	if skill != null and not _skills.has_equipped(skill):
		_skills.equip(slot, skill)
