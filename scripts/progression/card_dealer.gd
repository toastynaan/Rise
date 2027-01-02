class_name CardDealer
extends RefCounted
## Decides which cards a level-up offers.
##
## A card is one of: a new automatic ability, one more rank for an owned
## ability, a tier-up, or a transformation. There are no plain stat
## cards. Passives, hand-fired and movement skills come from classes.
##
## Only a school's basic abilities are dealt at first. Its big moves join
## them at `_BIG_MOVE_LEVEL`, once the player has `_BIG_MOVE_CARDS` cards in
## the school. Merged abilities are never dealt, and neither are the two that
## went into one.
##
## An ability at its tier's highest rank is offered a tier-up, and one card
## of the three is always a tier-up while any ability waits for one. A maxed
## ability is still dealt, less often, for a little damage. So a build never
## runs out of cards.
##
## Cards from schools the player already uses are `_OWNED_WEIGHT` times as
## likely, and at least one card is always from such a school when one
## exists. Cards of a Fusion the player's class specializes in are twice
## as likely again. That lets a build be steered without being forced.
##
## On deeper floors a new ability is offered at a higher tier
## (FloorPlan.new_ability_tier), so a late pick is still worth taking.
##
## A run uses at most `max_schools` schools, and one more for each merge. Once the player holds cards
## from that many, cards from every other school stop appearing.
##
## A banished card is never dealt again in this run.

const _OWNED_WEIGHT: float = 3.0
const _FUSION_CLASS_WEIGHT: float = 2.0
const _MAXED_WEIGHT: float = 0.35
const _BIG_MOVE_LEVEL: int = 25
const _BIG_MOVE_CARDS: int = 8

## For a scene that tests one school, such as schools/blade/play_blade.tscn: every
## card, altar and training tab shows only this school, and its big moves come
## from the start. -1 deals all the open schools. Leave it at -1 here, or real
## runs change too. To try single moves, open the practice yard.
static var only_school: int = -1

## How many schools one run can draw from. Set by LevelUpFlow.
var max_schools: int = 3
## The schools cards come from. Empty means all of them.
var open_schools: Array[int] = []

var _pool: AbilityPool
var _player: PlayerController
## The ids of banished cards.
var _banished: Array[StringName] = []


func _init(pool: AbilityPool, player: PlayerController) -> void:
	_pool = pool
	_player = player


## Up to `count` different cards.
func deal(count: int) -> Array[ChoiceOption]:
	var candidates: Array[AbilityDefinition] = _get_candidates()
	var picked: Array[AbilityDefinition] = []
	var waiting: Array[AbilityDefinition] = candidates.filter(_awaits_tier)
	var owned: Array[AbilityDefinition] = candidates.filter(_is_owned_school)
	if not waiting.is_empty():
		picked.append(_take_weighted(waiting))
	elif not owned.is_empty():
		picked.append(_take_weighted(owned))
	for definition in picked:
		candidates.erase(definition)
	while picked.size() < count and not candidates.is_empty():
		picked.append(_take_weighted(candidates))
	picked.shuffle()

	var options: Array[ChoiceOption] = []
	for definition in picked:
		options.append(_make_card(definition))
	return options


## The cards of a core's gift: tier-ups for owned abilities,
## whatever their rank. Ordinary cards fill the empty places.
func deal_treasure(count: int) -> Array[ChoiceOption]:
	var owned: Array[Ability] = []
	for ability in _player.loadout.get_abilities():
		if ability.get_next_tier() != -1:
			owned.append(ability)
	owned.shuffle()
	var options: Array[ChoiceOption] = []
	var used: Array = []
	for ability: Ability in owned.slice(0, count):
		options.append(ChoiceOption.for_tier_up(ability))
		used.append(ability.definition)
	for card in deal(count):
		if options.size() < count and card.payload not in used:
			options.append(card)
	return options


## The first pick of a run: one random automatic ability from each of
## `count` random schools. Only abilities marked `can_start_run` are
## offered. The school of the chosen character is always among them.
func deal_first_abilities(count: int) -> Array[ChoiceOption]:
	var by_school: Dictionary = {}
	for definition in _pool.abilities:
		if definition.kind != AbilityDefinition.Kind.AUTO or definition.is_merged or definition.fusion != &"":
			continue
		if only_school == -1 and (not definition.can_start_run or definition.is_big_move):
			continue
		if not _is_open(definition.school):
			continue
		if not by_school.has(definition.school):
			by_school[definition.school] = []
		by_school[definition.school].append(definition)
	var schools: Array = by_school.keys()
	schools.shuffle()
	var options: Array[ChoiceOption] = []
	if only_school != -1 and not schools.is_empty():
		var moves: Array = by_school[schools[0]]
		moves.shuffle()
		for definition: AbilityDefinition in moves.slice(0, count):
			options.append(ChoiceOption.for_new(definition))
		return options
	if Heroes.current.school in schools:
		schools.erase(Heroes.current.school)
		schools.insert(randi_range(0, mini(count - 1, schools.size())), Heroes.current.school)
	for school: int in schools.slice(0, count):
		var choices: Array = by_school[school]
		options.append(ChoiceOption.for_new(choices.pick_random()))
	return options


## One random starting move from each of up to `count` schools the player
## holds nothing of, open or not. For a school altar.
func deal_new_schools(count: int) -> Array[ChoiceOption]:
	if only_school != -1:
		return _deal_more_moves(count)
	var by_school: Dictionary = {}
	for definition in _pool.abilities:
		if definition.kind == AbilityDefinition.Kind.AUTO and definition.can_start_run and not definition.is_big_move and definition.fusion == &"" and not _is_owned_school(definition):
			if not by_school.has(definition.school):
				by_school[definition.school] = []
			by_school[definition.school].append(definition)
	var schools: Array = by_school.keys()
	schools.shuffle()
	var options: Array[ChoiceOption] = []
	for school: int in schools.slice(0, count):
		options.append(ChoiceOption.for_new(by_school[school].pick_random()))
	return options


## Moves of the one school that is being tested, which the player lacks.
func _deal_more_moves(count: int) -> Array[ChoiceOption]:
	var moves: Array[AbilityDefinition] = _get_candidates().filter(func(definition: AbilityDefinition) -> bool: return _player.loadout.find(definition) == null)
	moves.shuffle()
	var options: Array[ChoiceOption] = []
	for definition in moves.slice(0, count):
		options.append(ChoiceOption.for_new(definition))
	return options


## Lets the run draw from `school` too, on top of the usual limit.
func open_school(school: int) -> void:
	max_schools += 1
	if not _is_open(school):
		open_schools = open_schools.duplicate()
		open_schools.append(school)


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
	var definition: AbilityDefinition = option.payload as AbilityDefinition
	match option.action:
		ChoiceOption.Action.RANK:
			_player.loadout.upgrade(definition, option.rolls)
		ChoiceOption.Action.EXTRA_RANK:
			_player.loadout.add_extra_rank(definition)
		ChoiceOption.Action.TIER_UP:
			_player.loadout.raise_tier(definition, option.tier)
		ChoiceOption.Action.TRANSFORM:
			_player.loadout.find(definition).choose_milestone(option.form)
			_player.loadout.count_card(definition.school)
		_:
			grant(definition, option.tier)


## Gives an ability, passive or skill directly. An automatic ability the
## player already owns gains a rank.
func grant(definition: AbilityDefinition, tier: int = AbilityTier.Tier.COMMON) -> void:
	match definition.kind:
		AbilityDefinition.Kind.AUTO:
			var owned: Ability = _player.loadout.find(definition)
			if owned == null:
				_player.loadout.add(definition, tier)
			else:
				_player.loadout.upgrade(definition, UpgradeRoll.roll(definition, owned.get_steps()))
		AbilityDefinition.Kind.PASSIVE:
			_player.traits.add(definition.id)
			_player.loadout.count_card(definition.school)
		AbilityDefinition.Kind.MOVEMENT:
			_player.skills.equip(SkillSlots.Slot.MOVEMENT, definition)
		AbilityDefinition.Kind.MANUAL:
			_player.skills.equip(SkillSlots.Slot.PRIMARY, definition)


func _make_card(definition: AbilityDefinition) -> ChoiceOption:
	var owned: Ability = _player.loadout.find(definition)
	if owned == null:
		return ChoiceOption.for_new(definition, _get_new_tier(definition))
	if owned.get_open_transformation() != null:
		return ChoiceOption.for_transformation(owned, owned.get_open_transformation())
	if owned.is_maxed():
		return ChoiceOption.for_extra_rank(owned)
	if owned.is_capped():
		return ChoiceOption.for_tier_up(owned)
	return ChoiceOption.for_rank(owned, _roll_ranks(owned))


## With luck a rank card gives two ranks, if there is room for them.
func _roll_ranks(owned: Ability) -> int:
	if owned.rank + 2 <= owned.get_max_rank() and randf() < _player.stats.get_luck_chance():
		return 2
	return 1


## The tier a new ability is offered at. Only as high as it has content.
func _get_new_tier(definition: AbilityDefinition) -> int:
	if definition.kind != AbilityDefinition.Kind.AUTO:
		return AbilityTier.Tier.COMMON
	var result: int = AbilityTier.Tier.COMMON
	for tier in range(1, Ascent.plan.new_ability_tier + 1):
		if not definition.get_options(tier, _player.fusions.get_held()).is_empty():
			result = tier
	return result


func _get_candidates() -> Array[AbilityDefinition]:
	var result: Array[AbilityDefinition] = []
	for definition in _pool.abilities:
		if _can_offer(definition):
			result.append(definition)
	return result


func _can_offer(definition: AbilityDefinition) -> bool:
	if definition.id in _banished:
		return false
	if definition.id in _player.loadout.merged_away:
		return false
	if definition.is_merged or (definition.fusion != &"" and not _player.fusions.has(definition.fusion)):
		return false
	if not _is_open(definition.school):
		return false
	if not _is_owned_school(definition) and _count_schools() >= max_schools + _player.loadout.merge_count:
		return false
	match definition.kind:
		AbilityDefinition.Kind.AUTO:
			var owned: Ability = _player.loadout.find(definition)
			if owned == null:
				return _player.loadout.has_free_slot() and _is_open_yet(definition)
			return true
	return false


## False for a big move that is still too early to deal.
func _is_open_yet(definition: AbilityDefinition) -> bool:
	if not definition.is_big_move or only_school != -1:
		return true
	return _player.experience.level >= _BIG_MOVE_LEVEL and _player.loadout.get_school_cards(definition.school) >= _BIG_MOVE_CARDS


func _is_open(school: int) -> bool:
	if only_school != -1:
		return school == only_school
	return open_schools.is_empty() or school in open_schools


## True for an owned ability whose next card is a tier-up or a
## transformation.
func _awaits_tier(definition: AbilityDefinition) -> bool:
	var owned: Ability = _player.loadout.find(definition)
	if owned == null:
		return false
	return owned.get_open_transformation() != null or (owned.is_capped() and not owned.is_maxed())


func _is_owned_school(definition: AbilityDefinition) -> bool:
	return _player.loadout.get_school_cards(definition.school) > 0


## How many schools the player holds cards from.
func _count_schools() -> int:
	var count: int = 0
	var cards: Dictionary = _player.loadout.get_all_school_cards()
	for school: int in cards:
		if cards[school] > 0:
			count += 1
	return count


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
	var weight: float = 1.0
	if _is_owned_school(definition):
		weight = _OWNED_WEIGHT
	var current: ClassDefinition = _player.classes.current
	if definition.fusion != &"" and current != null and current.fusion == definition.fusion:
		weight *= _FUSION_CLASS_WEIGHT
	var owned: Ability = _player.loadout.find(definition)
	if owned != null and owned.is_maxed():
		weight *= _MAXED_WEIGHT
	return weight
