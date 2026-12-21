class_name LevelUpFlow
extends Node
## What happens when the player gains a level, in order:
##
##   1. One free attribute point, plus the class's automatic points.
##   2. If a class can be earned: the Class Evolution screen.
##   3. Three cards. The player picks one.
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

@export var ability_pool: AbilityPool
@export var free_points_per_level: int = 1

## Optional. A function that takes the options and returns the index to
## pick, used by tests and the balance bot instead of the screen.
var picker: Callable

var dealer: CardDealer

var _pending: int = 0
var _is_busy: bool = false

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _experience: Experience = $"../Experience"
@onready var _stats: PlayerStats = $"../Stats"
@onready var _classes: PlayerClasses = $"../Classes"


func _ready() -> void:
	dealer = CardDealer.new(ability_pool, _player)
	_experience.leveled_up.connect(_on_leveled_up)


## Asks the first question of a run: which ability the core gives.
func offer_first_ability() -> void:
	var options: Array[ChoiceOption] = dealer.deal_first_abilities(CARD_COUNT)
	var index: int = await _ask("THE CORE HAS CLAIMED YOU", "Take a power. Climb out before the raiders break the core.", options)
	dealer.apply(options[index].payload as AbilityDefinition)


func _on_leveled_up(_level: int) -> void:
	_pending += 1
	if not _is_busy:
		_run_pending()


func _run_pending() -> void:
	_is_busy = true
	while _pending > 0:
		_pending -= 1
		await _run_one_level()
	_is_busy = false


func _run_one_level() -> void:
	_stats.grant_free_points(free_points_per_level)
	_classes.grant_level_points()
	Sfx.play(&"level_up")

	var evolutions: Array[ClassDefinition] = _classes.get_available()
	if not evolutions.is_empty():
		var class_options: Array[ChoiceOption] = []
		for definition in evolutions:
			class_options.append(ChoiceOption.for_class(definition))
		var chosen: int = await _ask("CLASS EVOLUTION", "Your powers have taken a shape.", class_options)
		_classes.adopt(class_options[chosen].payload as ClassDefinition)

	var cards: Array[ChoiceOption] = dealer.deal(CARD_COUNT)
	if not cards.is_empty():
		var picked: int = await _ask("LEVEL %d" % _experience.level, "Choose one.", cards)
		dealer.apply(cards[picked].payload as AbilityDefinition)
	level_finished.emit(_experience.level)


func _ask(title: String, subtitle: String, options: Array[ChoiceOption]) -> int:
	if picker.is_valid():
		return picker.call(options)
	var screen: ChoiceScreen = get_tree().get_first_node_in_group(ChoiceScreen.GROUP) as ChoiceScreen
	if screen == null:
		return 0
	return await screen.ask(title, subtitle, options)
