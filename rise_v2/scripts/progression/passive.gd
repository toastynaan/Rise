class_name Passive
extends RefCounted
## One passive a class can give: a rule that is always on. The player
## picks which ones they want. See PlayerPassives.
##
## Passives are not written down a second time. They are read from the
## data that already holds them:
##   a class's steps up to Rare             from_step()
##   the old passive cards of each school   from_card()

## Its trait. See PlayerTraits.
var id: StringName = &""
var title: String = ""
var text: String = ""
var color: Color = Color.WHITE


static func from_step(step: ClassStep, definition: ClassDefinition) -> Passive:
	var passive: Passive = Passive.new()
	passive.id = step.trait_name
	passive.title = step.title
	passive.text = step.text
	passive.color = definition.get_color()
	return passive


static func from_card(card: AbilityDefinition) -> Passive:
	var passive: Passive = Passive.new()
	passive.id = card.id
	passive.title = card.display_name
	passive.text = card.summary
	passive.color = Schools.color_of(card.school)
	return passive
