class_name LevelUpFlow
extends Node
## What happens when the player gains a level, in order:
##
##   1. The class's attribute points. With no class yet, one free point on
##      every `levels_per_free_point`th level.
##   2. At an evolution level: the new class. See EvolutionFlow.
##   3. Three cards. The player picks one, rerolls all three, or banishes
##      one for the rest of the run. After `card_every_level_until` only
##      every second level has cards. The others give attribute points and
##      do not stop the game.
##   4. If an ability has reached a tier with a choice: that choice. At most
##      one a level.
##
## A chest asks one more question: which of three trophies to take. Chests
## opened during a level-up wait their turn. The core of a deeper floor gives
## three treasure cards on arrival, which raise an ability's tier early.
##
## Add as a child of Player, named "LevelUp". It expects siblings named
## "Experience", "Stats", "Classes" and "Trophies".
##
## Questions are put to the ChoiceScreen in the HUD. Without one (in a
## test) the first option is taken, or whatever `picker` returns.
##
## Several levels gained at once are handled one after another.
##
## They wait until a slide or a jump is over. See LandingWait. The first power
## of a run and the gift of a deeper floor do not wait. What still waits when
## the player leaves the floor comes along: get_owed() and set_owed().

signal level_finished(level: int)

const CARD_COUNT: int = 3

## Before the first class, a free attribute point comes on every level that
## divides by this.
@export var levels_per_free_point: int = 2
@export var start_rerolls: int = 2
@export var start_banishes: int = 1
## How many schools one run can draw cards from. See CardDealer.
@export var max_schools: int = 3
## The last level with cards on every level.
@export var card_every_level_until: int = 100
## Extra free points on a level without cards, or with none left to deal.
@export var quiet_level_points: int = 2
## The schools a run deals. Only these follow the build system so far. The
## others can be played in the training arena. Empty deals every school.
@export var open_schools: Array[int] = [Schools.School.FIRE, Schools.School.BLOOD, Schools.School.FROST, Schools.School.BLADE, Schools.School.FORCE]

## Optional. A function that takes the options and returns the index to
## pick, used by tests and the balance bot instead of the screen.
var picker: Callable

var dealer: CardDealer
## How many times the player can still ask for three new cards, and
## remove a card from the run.
var rerolls: int = 0
var banishes: int = 0

var _pending: int = 0
## Chests waiting to be opened.
var _chests: int = 0
## Questions from places on the floor, oldest first. See offer_reward().
var _rewards: Array[Callable] = []
var _is_busy: bool = false
var _landing: LandingWait = LandingWait.new()
var _evolution: EvolutionFlow

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _experience: Experience = $"../Experience"
@onready var _stats: PlayerStats = $"../Stats"
@onready var _classes: PlayerClasses = $"../Classes"
@onready var _trophies: PlayerTrophies = $"../Trophies"


func _ready() -> void:
	add_child(_landing)
	dealer = CardDealer.new(_player.ability_pool, _player)
	dealer.max_schools = max_schools
	dealer.open_schools = open_schools
	_evolution = EvolutionFlow.new(_player, _ask)
	rerolls = start_rerolls
	banishes = start_banishes
	_experience.leveled_up.connect(_on_leveled_up)


## Asks the first question of a run: which ability the core gives.
func offer_first_ability() -> void:
	var options: Array[ChoiceOption] = dealer.deal_first_abilities(CARD_COUNT)
	var index: int = await _ask("THE DUNGEON HAS TAKEN YOU", "Choose a power. Reach the core before the others do.", options)
	dealer.apply(options[index])


## Asks the first question of a deeper floor: three treasure cards. It
## also hands out the floor's rerolls.
func offer_core_gift(plan: FloorPlan) -> void:
	rerolls += plan.rerolls_gained
	_is_busy = true
	await _offer_cards("THE DUNGEON FEEDS YOU", "A power for the floor ahead. Choose one.", true)
	_is_busy = false
	if _pending > 0 or _chests > 0 or not _rewards.is_empty():
		_run_pending()


func _on_leveled_up(_level: int) -> void:
	if _player.health.is_dead():
		return
	_pending += 1
	Sfx.play(&"level_up")
	if not _is_busy:
		_run_pending()


## Opens a chest: three trophies, take one.
func offer_chest() -> void:
	_chests += 1
	if not _is_busy:
		_run_pending()


## Puts a question of a place in line. `reward` asks it and applies the
## answer. See PlaceRewards.
func offer_reward(reward: Callable) -> void:
	_rewards.append(reward)
	if not _is_busy:
		_run_pending()


## Asks which of three moves evolves for free.
func offer_evolution(title: String, subtitle: String) -> void:
	await _offer_cards(title, subtitle, true)


## The questions the player has earned and not seen yet, for PlayerSnapshot.
## A place's question is kept as the name of its node and function, because
## the next floor has a new player.
func get_owed() -> Dictionary:
	var rewards: Array[Dictionary] = []
	for reward in _rewards:
		rewards.append({
			"node": (reward.get_object() as Node).name,
			"method": reward.get_method(),
			"values": reward.get_bound_arguments(),
		})
	return {"levels": _pending, "chests": _chests, "rewards": rewards}


## They are asked after the gift of the new floor.
func set_owed(owed: Dictionary) -> void:
	_pending = owed["levels"]
	_chests = owed["chests"]
	_rewards.clear()
	for reward: Dictionary in owed["rewards"]:
		var node: Node = _player.get_node(NodePath(reward["node"]))
		_rewards.append(Callable(node, reward["method"]).bindv(reward["values"]))


func _run_pending() -> void:
	_is_busy = true
	if not picker.is_valid() and _get_screen() != null:
		await _landing.finish()
	while _pending > 0 or _chests > 0 or not _rewards.is_empty():
		if _pending > 0:
			_pending -= 1
			await _run_one_level()
		elif not _rewards.is_empty():
			var reward: Callable = _rewards.pop_front()
			await reward.call()
		else:
			_chests -= 1
			await _open_chest()
	_is_busy = false


func _open_chest() -> void:
	var dealt: Array[TrophyDefinition] = _trophies.deal(CARD_COUNT)
	var options: Array[ChoiceOption] = []
	for trophy in dealt:
		options.append(ChoiceOption.for_trophy(trophy, _trophies.get_count(trophy.id)))
	var chosen: int = await _ask("CHEST", "Take one. It works for the rest of the run.", options)
	_trophies.take(dealt[chosen].id)
	Sfx.play(&"level_up")


func _run_one_level() -> void:
	# Several levels can arrive at once. This is the one being worked on.
	var level: int = _experience.level - _pending
	if _classes.current == null and level % levels_per_free_point == 0:
		_stats.grant_free_points(1)
	_classes.grant_level_points(level)

	await _evolution.run()

	if not _has_cards(level) or not await _offer_cards("LEVEL %d" % level, "Choose one.", false):
		_stats.grant_free_points(quiet_level_points)
	level_finished.emit(level)


func _has_cards(level: int) -> bool:
	return level <= card_every_level_until or level % 2 == 0


## Deals three cards until the player takes one. A reroll deals again. A
## banish removes a card from the run and deals again. Returns false when
## there was nothing left to deal.
func _offer_cards(title: String, subtitle: String, is_treasure: bool) -> bool:
	while true:
		var cards: Array[ChoiceOption] = dealer.deal(CARD_COUNT)
		if is_treasure:
			cards = dealer.deal_treasure(CARD_COUNT)
		if cards.is_empty():
			return false
		var answer: ChoiceAnswer = await _ask_cards(title, subtitle, cards)
		match answer.action:
			ChoiceAnswer.Action.REROLL:
				rerolls -= 1
			ChoiceAnswer.Action.BANISH:
				banishes -= 1
				dealer.banish(cards[answer.index].payload as AbilityDefinition)
			_:
				dealer.apply(cards[answer.index])
				ClassPowers.lift(_player)
				await _offer_form(cards[answer.index].payload as AbilityDefinition)
				return true
	return false


## Asks about one choice that an ability's tier has left open: one of the
## ability just picked, or else of any other. A class can lift several
## abilities at once, and one question a level is enough.
func _offer_form(picked: AbilityDefinition) -> void:
	var waiting: Array[Ability] = _player.loadout.get_abilities().filter(func(owned: Ability) -> bool: return not owned.get_owed_options().is_empty())
	if waiting.is_empty():
		return
	var ability: Ability = waiting[0]
	if _player.loadout.find(picked) in waiting:
		ability = _player.loadout.find(picked)
	var forms: Array[AbilityMilestone] = ability.get_owed_options()
	var options: Array[ChoiceOption] = []
	for form in forms:
		options.append(ChoiceOption.for_milestone(ability, form))
	var title: String = "%s  ·  %s" % [ability.get_display_name().to_upper(), AbilityTier.NAMES[forms[0].tier].to_upper()]
	var chosen: int = await _ask(title, "It takes a new form. Choose one. You keep it for the run.", options)
	ability.choose_milestone(forms[chosen])
	Sfx.play(&"level_up")


## The same as _ask(), for PlaceRewards.
func ask(title: String, subtitle: String, options: Array[ChoiceOption]) -> int:
	return await _ask(title, subtitle, options)


## A question with one answer: the index of the option picked.
func _ask(title: String, subtitle: String, options: Array[ChoiceOption]) -> int:
	if picker.is_valid():
		return picker.call(options)
	var screen: ChoiceScreen = _get_screen()
	if screen == null:
		return 0
	var answer: ChoiceAnswer = await screen.ask(title, subtitle, options)
	return answer.index


## A question about cards, which can also be rerolled or banished.
func _ask_cards(title: String, subtitle: String, cards: Array[ChoiceOption]) -> ChoiceAnswer:
	var screen: ChoiceScreen = _get_screen()
	if picker.is_valid() or screen == null:
		return ChoiceAnswer.pick(await _ask(title, subtitle, cards))
	return await screen.ask(title, subtitle, cards, rerolls, banishes)


func _get_screen() -> ChoiceScreen:
	return get_tree().get_first_node_in_group(ChoiceScreen.GROUP) as ChoiceScreen
