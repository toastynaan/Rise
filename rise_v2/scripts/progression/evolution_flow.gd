class_name EvolutionFlow
extends RefCounted
## Everything a class evolution asks the player, in order:
##
##   1. Which class.
##   2. Which basic ability becomes the school's big move.
##   3. New passives, one pick at a time, then passive upgrades.
##   4. From Epic on: merge the class's two abilities, or keep both. Asked
##      again at every later evolution until they are merged.
##
## Made and run by LevelUpFlow, which lends it the question screen.

const _FIRST_TITLE: String = "CHOOSE YOUR CLASS"
const _TITLE: String = "CLASS EVOLUTION"

var _player: PlayerController
## Puts a question to the player: (title, subtitle, options) -> index.
var _ask: Callable


func _init(player: PlayerController, ask: Callable) -> void:
	_player = player
	_ask = ask


func run() -> void:
	var offers: Array[ClassOffer] = _player.classes.get_offers()
	if offers.is_empty():
		return
	await _pick_class(offers)
	await _pick_big_moves()
	ClassPowers.remake(_player)
	ClassPowers.lift(_player)
	await _pick_passives()
	await _pick_upgrades()
	await _offer_merge()


func _pick_class(offers: Array[ClassOffer]) -> void:
	var options: Array[ChoiceOption] = []
	for offer in offers:
		options.append(ChoiceOption.for_class(offer))
	var title: String = _TITLE
	if _player.classes.current == null:
		title = _FIRST_TITLE
	var chosen: int = await _ask.call(title, "Your powers have taken a shape.", options)
	_player.classes.take(offers[chosen])


func _pick_big_moves() -> void:
	var big_move: AbilityDefinition = ClassPowers.get_owed_big_move(_player)
	while big_move != null:
		var basics: Array[Ability] = ClassPowers.get_basics(_player, big_move.school)
		if basics.is_empty():
			if not _player.loadout.has_free_slot():
				return
			_player.loadout.add(big_move)
		else:
			await _turn_into(big_move, basics)
		big_move = ClassPowers.get_owed_big_move(_player)


func _turn_into(big_move: AbilityDefinition, basics: Array[Ability]) -> void:
	var options: Array[ChoiceOption] = []
	for ability in basics:
		options.append(ChoiceOption.for_big_move(ability, big_move))
	var chosen: int = await _ask.call(big_move.display_name.to_upper(), big_move.summary + "\nWhich ability becomes it? It keeps its ranks.", options)
	_player.loadout.swap(basics[chosen], big_move)


func _pick_passives() -> void:
	while _player.passives.count_owed() > 0:
		var dealt: Array[Passive] = _player.passives.deal()
		if dealt.is_empty():
			return
		var options: Array[ChoiceOption] = []
		for passive in dealt:
			options.append(ChoiceOption.for_passive(passive))
		var chosen: int = await _ask.call("PASSIVE", "Choose one. You keep it for the run.", options)
		_player.passives.take(dealt[chosen])


func _pick_upgrades() -> void:
	while _player.passives.count_owed_upgrades() > 0:
		var dealt: Array[PassiveUpgrade] = _player.passives.deal_upgrades()
		if dealt.is_empty():
			return
		var options: Array[ChoiceOption] = []
		for upgrade in dealt:
			options.append(ChoiceOption.for_passive_upgrade(upgrade))
		var chosen: int = await _ask.call("PASSIVE UPGRADE", "Choose one passive to improve.", options)
		_player.passives.upgrade(dealt[chosen])


func _offer_merge() -> void:
	var parts: Array[Ability] = ClassPowers.get_merge_parts(_player)
	if parts.is_empty():
		return
	var options: Array[ChoiceOption] = [ChoiceOption.for_merge(parts, ClassPowers.get_merged(_player)), ChoiceOption.for_keeping(parts)]
	var chosen: int = await _ask.call("MERGE", "Make them one, or keep both. You are asked again at your next evolution.", options)
	if chosen == 0:
		ClassPowers.merge(_player)
