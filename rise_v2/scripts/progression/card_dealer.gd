class_name CardDealer
extends RefCounted
## Decides which cards a level-up offers.
##
## A card is one of: a new automatic ability, an upgrade to an owned
## ability, a passive, or a movement skill. There are no plain stat cards.
##
## Cards from schools the player already uses are `_OWNED_WEIGHT` times as
## likely, and at least one card is always from such a school when one
## exists. That lets a build be steered without being forced.
##
## Each ability card rolls a rarity, and which of the ability's numbers
## it raises. A rarer card gives more steps. See CardRarity and
## UpgradeRoll. Deeper floors deal rarer cards (FloorPlan.rarity_chances).
##
## A banished card is never dealt again in this run.

const _OWNED_WEIGHT: float = 3.0

var _pool: AbilityPool
var _player: PlayerController
## The ids of banished cards.
var _banished: Array[StringName] = []


func _init(pool: AbilityPool, player: PlayerController) -> void:
	_pool = pool
	_player = player


## Up to `count` different cards. With `min_rarity` above Common (a
## chest), only ability cards are dealt while any are left, because only
## they have a rarity.
func deal(count: int, min_rarity: CardRarity.Tier = CardRarity.Tier.COMMON) -> Array[ChoiceOption]:
	var candidates: Array[AbilityDefinition] = _get_candidates()
	if min_rarity != CardRarity.Tier.COMMON:
		var upgradable: Array[AbilityDefinition] = candidates.filter(_is_upgradable)
		if not upgradable.is_empty():
			candidates = upgradable
	var picked: Array[AbilityDefinition] = []
	var owned: Array[AbilityDefinition] = candidates.filter(_is_owned_school)
	if not owned.is_empty():
		picked.append(_take_weighted(owned))
		candidates.erase(picked[0])
	while picked.size() < count and not candidates.is_empty():
		picked.append(_take_weighted(candidates))
	picked.shuffle()

	var options: Array[ChoiceOption] = []
	for definition in picked:
		options.append(ChoiceOption.for_ability(definition, _player.loadout.find(definition), CardRarity.roll(min_rarity, Ascent.plan.rarity_chances)))
	return options


## The first pick of a run: one random automatic ability from each
## school, so every run can start down any path. Only abilities marked
## `can_start_run` are offered.
func deal_first_abilities(count: int) -> Array[ChoiceOption]:
	var by_school: Dictionary = {}
	for definition in _pool.abilities:
		if definition.kind != AbilityDefinition.Kind.AUTO or not definition.can_start_run:
			continue
		if not by_school.has(definition.school):
			by_school[definition.school] = []
		by_school[definition.school].append(definition)
	var options: Array[ChoiceOption] = []
	for school: int in by_school:
		var choices: Array = by_school[school]
		options.append(ChoiceOption.for_ability(choices.pick_random(), null))
	return options.slice(0, count)


## Takes a card out of the run for good.
func banish(definition: AbilityDefinition) -> void:
	if definition != null and definition.id not in _banished:
		_banished.append(definition.id)


func get_banished() -> Array[StringName]:
	return _banished.duplicate()


func set_banished(ids: Array[StringName]) -> void:
	_banished = ids.duplicate()


## Gives the player what a picked card promises.
func apply(option: ChoiceOption) -> void:
	grant(option.payload as AbilityDefinition, option.rolls)


## Gives an ability, passive or movement skill directly. `rolls` only
## matters for abilities: the upgrade steps to add, by stat name.
func grant(definition: AbilityDefinition, rolls: Dictionary = {}) -> void:
	match definition.kind:
		AbilityDefinition.Kind.AUTO:
			if _player.loadout.find(definition) == null:
				_player.loadout.add(definition, rolls)
			else:
				_player.loadout.upgrade(definition, rolls)
		AbilityDefinition.Kind.PASSIVE:
			_player.traits.add(definition.id)
			_player.loadout.count_card(definition.school)
		AbilityDefinition.Kind.MOVEMENT:
			_player.skills.equip(SkillSlots.Slot.MOVEMENT, definition)
			_player.loadout.count_card(definition.school)


func _get_candidates() -> Array[AbilityDefinition]:
	var result: Array[AbilityDefinition] = []
	for definition in _pool.abilities:
		if _can_offer(definition):
			result.append(definition)
	return result


func _can_offer(definition: AbilityDefinition) -> bool:
	if definition.id in _banished:
		return false
	match definition.kind:
		AbilityDefinition.Kind.AUTO:
			var owned: Ability = _player.loadout.find(definition)
			if owned == null:
				return _player.loadout.has_free_slot()
			return not owned.is_maxed()
		AbilityDefinition.Kind.PASSIVE:
			return not _player.traits.has(definition.id)
		AbilityDefinition.Kind.MOVEMENT:
			return not _player.skills.has_equipped(definition)
	# Manual class skills come from classes, never from cards.
	return false


func _is_upgradable(definition: AbilityDefinition) -> bool:
	return definition.kind == AbilityDefinition.Kind.AUTO


func _is_owned_school(definition: AbilityDefinition) -> bool:
	return _player.loadout.get_school_cards(definition.school) > 0


## Removes and returns one entry, favouring owned schools.
func _take_weighted(candidates: Array[AbilityDefinition]) -> AbilityDefinition:
	var total: float = 0.0
	for definition in candidates:
		total += _weight_of(definition)
	var roll: float = randf() * total
	for definition in candidates:
		roll -= _weight_of(definition)
		if roll <= 0.0:
			candidates.erase(definition)
			return definition
	return candidates.pop_back()


func _weight_of(definition: AbilityDefinition) -> float:
	if _is_owned_school(definition):
		return _OWNED_WEIGHT
	return 1.0
