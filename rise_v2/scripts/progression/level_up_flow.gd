class_name LevelUpFlow
extends Node
## What happens when the player gains a level, in order:
##
##   1. The class's attribute points. With no class yet, one free point on
##      every `levels_per_free_point`th level.
##   2. If a class or a class tier can be taken: the Class Evolution screen.
##   3. Three cards. The player picks one, rerolls all three, or banishes
##      one for the rest of the run.
##   4. If the card raised an ability to a tier with a choice: that choice.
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
## The schools this build of the game deals. Blade, Force, Necromancy,
## Blood, Fire, Frost, Lightning, Void and Soul are built in full. The others still wait for their full
## version. Empty this list to deal every school.
@export var open_schools: Array[int] = [Schools.School.BLADE, Schools.School.FORCE, Schools.School.NECROMANCY, Schools.School.BLOOD, Schools.School.FIRE, Schools.School.FROST, Schools.School.LIGHTNING, Schools.School.VOID, Schools.School.SOUL, Schools.School.KI, Schools.School.AEGIS]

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

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _experience: Experience = $"../Experience"
@onready var _stats: PlayerStats = $"../Stats"
@onready var _classes: PlayerClasses = $"../Classes"


func _ready() -> void:
	dealer = CardDealer.new(_player.ability_pool, _player)
	dealer.max_schools = max_schools
	dealer.open_schools = open_schools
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

	var offers: Array[ClassOffer] = _classes.get_offers()
	if not offers.is_empty():
		var class_options: Array[ChoiceOption] = []
		for offer in offers:
			class_options.append(ChoiceOption.for_class(offer))
		var chosen: int = await _ask("CLASS EVOLUTION", "Your powers have taken a shape.", class_options)
		_classes.take(class_options[chosen].payload as ClassOffer)

	await _offer_cards("LEVEL %d" % _experience.level, "Choose one.", false)
	level_finished.emit(_experience.level)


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
				await _offer_forms(cards[answer.index].payload as AbilityDefinition)
				return true
	return false


## Asks about every choice the ability's tier has left open.
func _offer_forms(definition: AbilityDefinition) -> void:
	var ability: Ability = _player.loadout.find(definition)
	while ability != null and not ability.get_owed_options().is_empty():
		var forms: Array[AbilityMilestone] = ability.get_owed_options()
		var options: Array[ChoiceOption] = []
		for form in forms:
			options.append(ChoiceOption.for_milestone(definition, form))
		var title: String = "%s  ·  %s" % [definition.display_name.to_upper(), AbilityTier.NAMES[forms[0].tier].to_upper()]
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
