class_name CardDealer
extends RefCounted
## Decides which cards a level-up offers.
##
## A card is one of: a new automatic ability, the next rank of an owned
## ability, a passive, or a movement skill. There are no plain stat cards.
##
## Cards from schools the player already uses are `owned_weight` times as
## likely, and at least one card is always from such a school when one
## exists. That lets a build be steered without being forced.

const _OWNED_WEIGHT: float = 3.0

var _pool: AbilityPool
var _player: PlayerController


func _init(pool: AbilityPool, player: PlayerController) -> void:
	_pool = pool
	_player = player


## Up to `count` different cards.
func deal(count: int) -> Array[ChoiceOption]:
	var candidates: Array[AbilityDefinition] = _get_candidates()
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
		options.append(ChoiceOption.for_ability(definition, _player.loadout.get_rank(definition) + 1))
	return options


## Random automatic abilities for the first pick of a run.
func deal_first_abilities(count: int) -> Array[ChoiceOption]:
	var abilities: Array[AbilityDefinition] = []
	for definition in _pool.abilities:
		if definition.kind == AbilityDefinition.Kind.AUTO:
			abilities.append(definition)
	abilities.shuffle()
	var options: Array[ChoiceOption] = []
	for definition in abilities.slice(0, count):
		options.append(ChoiceOption.for_ability(definition, 1))
	return options


## Gives the player what a picked card promises.
func apply(definition: AbilityDefinition) -> void:
	match definition.kind:
		AbilityDefinition.Kind.AUTO:
			if _player.loadout.find(definition) == null:
				_player.loadout.add(definition)
			else:
				_player.loadout.rank_up(definition)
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
	match definition.kind:
		AbilityDefinition.Kind.AUTO:
			var rank: int = _player.loadout.get_rank(definition)
			if rank == 0:
				return _player.loadout.has_free_slot()
			return rank < definition.get_max_rank()
		AbilityDefinition.Kind.PASSIVE:
			return not _player.traits.has(definition.id)
		AbilityDefinition.Kind.MOVEMENT:
			return not _player.skills.has_equipped(definition)
	# Manual class skills come from classes, never from cards.
	return false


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
