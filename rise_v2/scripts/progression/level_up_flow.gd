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
## A chest asks one more question: three treasure cards, which raise an
## ability's tier early. Chests
## opened during a level-up wait their turn. The core of a deeper floor
## does the same on arrival.
##
## Add as a child of Player, named "LevelUp". It expects siblings named
## "Experience", "Stats" and "Classes".
##
## Questions are put to the ChoiceScreen in the HUD. Without one (in a
## test) the first option is taken, or whatever `picker` returns.
##
## Several levels gained at once are handled one after another.

signal level_finished(level: int)

const CARD_COUNT: int = 3
const _EMPTY_CHEST_POINTS: int = 3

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
## The schools a run deals. Only these follow the class ladder so far. The
## others can be played in the training arena. Empty deals every school.
@export var open_schools: Array[int] = [Schools.School.FIRE, Schools.School.BLOOD, Schools.School.FROST]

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
var _is_busy: bool = false
var _evolution: EvolutionFlow

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _experience: Experience = $"../Experience"
@onready var _stats: PlayerStats = $"../Stats"
@onready var _classes: PlayerClasses = $"../Classes"


func _ready() -> void:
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
	var index: int = await _ask("THE CORE HAS CLAIMED YOU", "Take a power. Climb out before the raiders break the core.", options)
	dealer.apply(options[index])


## Asks the first question of a deeper floor: three treasure cards. It
## also hands out the floor's rerolls.
func offer_core_gift(plan: FloorPlan) -> void:
	rerolls += plan.rerolls_gained
	_is_busy = true
	await _offer_cards("THE CORE FEEDS YOU", "A power for the floor ahead. Choose one.", true)
	_is_busy = false
	if _pending > 0 or _chests > 0:
		_run_pending()


func _on_leveled_up(_level: int) -> void:
	_pending += 1
	if not _is_busy:
		_run_pending()


## Opens a chest: three treasure cards.
func offer_chest() -> void:
	_chests += 1
	if not _is_busy:
		_run_pending()


func _run_pending() -> void:
	_is_busy = true
	while _pending > 0 or _chests > 0:
		if _pending > 0:
			_pending -= 1
			await _run_one_level()
		else:
			_chests -= 1
			await _open_chest()
	_is_busy = false


func _open_chest() -> void:
	if not await _offer_cards("CHEST", "The dungeon's hoard. Choose one.", true):
		# Nothing left to offer. Pay out in attribute points.
		_stats.grant_free_points(_EMPTY_CHEST_POINTS)


func _run_one_level() -> void:
	if _classes.current == null and _experience.level % levels_per_free_point == 0:
		_stats.grant_free_points(1)
	_classes.grant_level_points()
	Sfx.play(&"level_up")

	await _evolution.run()

	# Several levels can arrive at once. This is the one being worked on.
	var level: int = _experience.level - _pending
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
	var definition: AbilityDefinition = ability.definition
	var forms: Array[AbilityMilestone] = ability.get_owed_options()
	var options: Array[ChoiceOption] = []
	for form in forms:
		options.append(ChoiceOption.for_milestone(definition, form))
	var title: String = "%s  ·  %s" % [ability.get_display_name().to_upper(), AbilityTier.NAMES[forms[0].tier].to_upper()]
	var chosen: int = await _ask(title, "It takes a new form. Choose one. You keep it for the run.", options)
	ability.choose_milestone(forms[chosen])
	Sfx.play(&"level_up")


## A question with one answer: the index of the option picked.
func _ask(title: String, subtitle: String, options: Array[ChoiceOption]) -> int:
	if picker.is_valid():
		return picker.call(options)
	var screen: ChoiceScreen = get_tree().get_first_node_in_group(ChoiceScreen.GROUP) as ChoiceScreen
	if screen == null:
		return 0
	var answer: ChoiceAnswer = await screen.ask(title, subtitle, options)
	return answer.index


## A question about cards, which can also be rerolled or banished.
func _ask_cards(title: String, subtitle: String, cards: Array[ChoiceOption]) -> ChoiceAnswer:
	var screen: ChoiceScreen = get_tree().get_first_node_in_group(ChoiceScreen.GROUP) as ChoiceScreen
	if picker.is_valid() or screen == null:
		return ChoiceAnswer.pick(await _ask(title, subtitle, cards))
	return await screen.ask(title, subtitle, cards, rerolls, banishes)
