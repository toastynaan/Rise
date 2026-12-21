class_name LevelUpFlow
extends Node
## What happens when the player gains a level, in order:
##
##   1. The class's automatic attribute points, and one free point on
##      every `levels_per_free_point`th level.
##   2. If a class can be earned: the Class Evolution screen.
##   3. Three cards. The player picks one, rerolls all three, or banishes
##      one for the rest of the run.
##   4. If the card took an ability to a milestone level: a choice of two
##      forms for it.
##
## A chest asks one more question: three cards of a higher rarity. Chests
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

## A free attribute point comes on every level that divides by this.
@export var levels_per_free_point: int = 2
@export var start_rerolls: int = 2
@export var start_banishes: int = 1

## Optional. A function that takes the options and returns the index to
## pick, used by tests and the balance bot instead of the screen.
var picker: Callable

var dealer: CardDealer
## How many times the player can still ask for three new cards, and
## remove a card from the run.
var rerolls: int = 0
var banishes: int = 0

var _pending: int = 0
## The lowest rarity of each chest waiting to be opened.
var _chests: Array[CardRarity.Tier] = []
var _is_busy: bool = false

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _experience: Experience = $"../Experience"
@onready var _stats: PlayerStats = $"../Stats"
@onready var _classes: PlayerClasses = $"../Classes"


func _ready() -> void:
	dealer = CardDealer.new(_player.ability_pool, _player)
	rerolls = start_rerolls
	banishes = start_banishes
	_experience.leveled_up.connect(_on_leveled_up)


## Asks the first question of a run: which ability the core gives.
func offer_first_ability() -> void:
	var options: Array[ChoiceOption] = dealer.deal_first_abilities(CARD_COUNT)
	var index: int = await _ask("THE CORE HAS CLAIMED YOU", "Take a power. Climb out before the raiders break the core.", options)
	dealer.apply(options[index])


## Asks the first question of a deeper floor: three cards of the rarity
## in the floor's plan. It also hands out the floor's rerolls.
func offer_core_gift(plan: FloorPlan) -> void:
	rerolls += plan.rerolls_gained
	_is_busy = true
	await _offer_cards("THE CORE FEEDS YOU", "A power for the floor ahead. Choose one.", plan.core_gift)
	_is_busy = false
	if _pending > 0 or not _chests.is_empty():
		_run_pending()


func _on_leveled_up(_level: int) -> void:
	_pending += 1
	if not _is_busy:
		_run_pending()


## Opens a chest: three cards that are at least `min_rarity`.
func offer_chest(min_rarity: CardRarity.Tier) -> void:
	_chests.append(min_rarity)
	if not _is_busy:
		_run_pending()


func _run_pending() -> void:
	_is_busy = true
	while _pending > 0 or not _chests.is_empty():
		if _pending > 0:
			_pending -= 1
			await _run_one_level()
		else:
			await _open_chest(_chests.pop_front())
	_is_busy = false


func _open_chest(min_rarity: CardRarity.Tier) -> void:
	if not await _offer_cards("CHEST", "The dungeon's hoard. Choose one.", min_rarity):
		# Nothing left to offer. Pay out in attribute points.
		_stats.grant_free_points(_EMPTY_CHEST_POINTS)


func _run_one_level() -> void:
	if _experience.level % levels_per_free_point == 0:
		_stats.grant_free_points(1)
	_classes.grant_level_points()
	Sfx.play(&"level_up")

	var evolutions: Array[ClassDefinition] = _classes.get_available()
	if not evolutions.is_empty():
		var class_options: Array[ChoiceOption] = []
		for definition in evolutions:
			class_options.append(ChoiceOption.for_class(definition))
		var chosen: int = await _ask("CLASS EVOLUTION", "Your powers have taken a shape.", class_options)
		_classes.adopt(class_options[chosen].payload as ClassDefinition)

	await _offer_cards("LEVEL %d" % _experience.level, "Choose one.", CardRarity.Tier.COMMON)
	level_finished.emit(_experience.level)


## Deals three cards until the player takes one. A reroll deals again. A
## banish removes a card from the run and deals again. Returns false when
## there was nothing left to deal.
func _offer_cards(title: String, subtitle: String, min_rarity: CardRarity.Tier) -> bool:
	while true:
		var cards: Array[ChoiceOption] = dealer.deal(CARD_COUNT, min_rarity)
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


## Asks for a form for every milestone the ability has just reached.
func _offer_forms(definition: AbilityDefinition) -> void:
	var ability: Ability = _player.loadout.find(definition)
	while ability != null and ability.get_owed_milestone() > 0:
		var forms: Array[AbilityMilestone] = definition.get_milestone_options(ability.get_owed_milestone())
		var options: Array[ChoiceOption] = []
		for form in forms:
			options.append(ChoiceOption.for_milestone(definition, form))
		var title: String = "%s  ·  LEVEL %d" % [definition.display_name.to_upper(), ability.get_owed_milestone()]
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
