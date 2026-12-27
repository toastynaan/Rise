class_name PlaceRewards
extends Node
## What the places of a floor give: one-time changes to the build that are
## not cards and not trophies.
##
## Add as a child of Player, named "Rewards". It puts its questions in line
## with the level-ups (LevelUpFlow.offer_reward), so two never overlap.

const STAT_POINTS: int = 10
const _CHOICES: int = 3

@onready var _player: PlayerController = get_parent() as PlayerController
@onready var _level_up: LevelUpFlow = $"../LevelUp"


## A shrine: +10 to one of three stats.
func offer_stat() -> void:
	_level_up.offer_reward(_ask_stat)


## A master's grave: one move evolves for free.
func offer_lesson() -> void:
	_level_up.offer_reward(_level_up.offer_evolution.bind("A MASTER'S LESSON", "One move evolves. Choose one."))


## A school altar: a move of a school the player does not hold, and room for
## one more school in this run.
func offer_school() -> void:
	_level_up.offer_reward(_ask_school)


## The forge: one move gets better at using one stat.
func offer_forge() -> void:
	_level_up.offer_reward(_ask_grade)


func has_grade_to_raise() -> bool:
	return not _get_raises().is_empty()


## The Heart Tree: one more move slot.
func open_slot() -> void:
	_player.loadout.extra_slots += 1
	GameEvents.announced.emit("A SEVENTH MOVE SLOT IS YOURS")


func _ask_stat() -> void:
	var attributes: Array = range(PlayerStats.ATTRIBUTE_COUNT)
	attributes.shuffle()
	var options: Array[ChoiceOption] = []
	for attribute: int in attributes.slice(0, _CHOICES):
		var option: ChoiceOption = ChoiceOption.new()
		option.tag = "SHRINE"
		option.title = "+%d %s" % [STAT_POINTS, PlayerStats.NAMES[attribute]]
		option.body = "A point gives:\n" + PlayerStats.DESCRIPTIONS[attribute]
		option.color = UiKit.GOLD
		option.frame = UiKit.GOLD.darkened(0.3)
		option.payload = attribute
		options.append(option)
	var index: int = await _level_up.ask("THE SHRINE ANSWERS", "Choose one. You keep it for the run.", options)
	_player.stats.add_points(options[index].payload, STAT_POINTS)


func _ask_grade() -> void:
	var raises: Array[Dictionary] = _get_raises()
	if raises.is_empty():
		return
	raises.shuffle()
	var options: Array[ChoiceOption] = []
	for raise in raises.slice(0, _CHOICES):
		options.append(ChoiceOption.for_grade(raise["ability"], raise["kind"]))
	var index: int = await _level_up.ask("THE FORGE", "One grade goes up for the rest of the run. Choose one.", options)
	var chosen: Dictionary = raises[index]
	(chosen["ability"] as Ability).raise_grade(chosen["kind"])


## Every grade that can still go up: the ability, and the kind of grade.
func _get_raises() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for ability in _player.loadout.get_abilities():
		for kind in AbilityGrades.COUNT:
			var grade: int = ability.get_grade(kind)
			if grade == AbilityGrades.Grade.C or grade == AbilityGrades.Grade.B:
				result.append({"ability": ability, "kind": kind})
	return result


func _ask_school() -> void:
	var options: Array[ChoiceOption] = _level_up.dealer.deal_new_schools(_CHOICES)
	if options.is_empty():
		return
	var index: int = await _level_up.ask("AN UNKNOWN SCHOOL", "Learn one move. Its school joins your run.", options)
	_level_up.dealer.open_school(options[index].payload.school)
	if _player.loadout.has_free_slot():
		_level_up.dealer.apply(options[index])
