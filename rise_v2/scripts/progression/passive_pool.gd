class_name PassivePool
extends RefCounted
## Which passives a class can offer.
##
##   a class of no school    its own
##   a class of one school   its own, and the school's old passive cards
##   a class of more schools everything the classes and cards of its
##                           schools offer


static func get_passives(definition: ClassDefinition, catalog: ClassCatalog, cards: AbilityPool) -> Array[Passive]:
	var result: Array[Passive] = []
	_add_steps(result, definition)
	if definition.schools.size() > 1:
		for other in catalog.classes:
			if other.schools.size() == 1 and other.schools[0] in definition.schools:
				_add_steps(result, other)
	for card in cards.abilities:
		if card.kind == AbilityDefinition.Kind.PASSIVE and card.school in definition.schools:
			result.append(Passive.from_card(card))
	return result


## A class's steps up to Rare are passives. Those above come by themselves.
static func _add_steps(result: Array[Passive], definition: ClassDefinition) -> void:
	for step in definition.steps:
		if step.tier <= AbilityTier.Tier.RARE and step.trait_name != &"":
			result.append(Passive.from_step(step, definition))
