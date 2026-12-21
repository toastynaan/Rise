extends RefCounted
## How the balance bot chooses a level-up card. A person reads the card.
## This is the bot's stand-in.
##
## Used by tests/test_bot.gd. A card is worth its upgrade steps, each
## counted by how much the ability wants that number (the upgrade's
## weight). A new ability is worth most while the build has few.

var _player: PlayerController
## The schools the build wants cards from.
var _schools: Array = []


func _init(player: PlayerController, schools: Array) -> void:
	_player = player
	_schools = schools


## The index of the card to take. With two schools the bot leans to
## whichever has fewer cards so far.
func pick(options: Array[ChoiceOption]) -> int:
	var wanted: int = _schools[0]
	for school: int in _schools:
		if _player.loadout.get_school_cards(school) < _player.loadout.get_school_cards(wanted):
			wanted = school
	var best: int = 0
	var best_score: float = -INF
	for index in options.size():
		var score: float = _score(options[index], wanted)
		if score > best_score:
			best_score = score
			best = index
	return best


func _score(option: ChoiceOption, wanted: int) -> float:
	var definition: AbilityDefinition = option.payload as AbilityDefinition
	if definition == null or definition.school not in _schools:
		return 0.0
	var score: float = 1.0
	if definition.school == wanted:
		score += 0.5
	if definition.kind == AbilityDefinition.Kind.AUTO and _player.loadout.find(definition) == null:
		score += 3.0 - _player.loadout.get_abilities().size()
	for stat: String in option.rolls:
		score += option.rolls[stat] * definition.find_upgrade(stat).weight
	return score
