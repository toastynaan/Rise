class_name ChoiceOption
extends RefCounted
## One card on a choice screen: a level-up card, a first ability or a class.
##
## The screen only shows these. Whoever asked the question decides what
## each one means, using `payload`.

## Small line above the title, for example "NEW · Blade" or "Rank 3".
var tag: String = ""
var title: String = ""
var body: String = ""
var color: Color = Color.WHITE
## Whatever the asker wants back: an AbilityDefinition, a ClassDefinition.
var payload: Variant


static func for_ability(definition: AbilityDefinition, new_rank: int) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = definition
	option.title = definition.display_name
	option.color = Schools.color_of(definition.school)
	var school: String = Schools.name_of(definition.school)
	match definition.kind:
		AbilityDefinition.Kind.PASSIVE:
			option.tag = "PASSIVE · " + school
			option.body = definition.summary
		AbilityDefinition.Kind.MOVEMENT:
			option.tag = "MOVEMENT (Shift) · " + school
			option.body = definition.summary
		_:
			if new_rank <= 1:
				option.tag = "NEW · " + school
				option.body = definition.summary
			else:
				option.tag = "RANK %d · %s" % [new_rank, school]
				option.body = definition.get_rank_text(new_rank)
	return option


static func for_class(definition: ClassDefinition) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = definition
	option.title = definition.display_name
	option.color = definition.get_color()
	option.tag = "TIER %d CLASS" % definition.tier
	option.body = definition.summary + "\n\n" + definition.get_points_text()
	return option
