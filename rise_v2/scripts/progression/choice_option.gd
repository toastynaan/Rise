class_name ChoiceOption
extends RefCounted
## One card on a choice screen: a level-up card, a first ability, a class
## or an ability's form.
##
## The screen only shows these. Whoever asked the question decides what
## each one means, using `payload`.

## Small line above the title, for example "NEW · Blade" or "LEVEL 3".
var tag: String = ""
var title: String = ""
var body: String = ""
var color: Color = Color.WHITE
## The colour of the card's border. Rare cards use their rarity's colour.
var frame: Color = Color.WHITE
var rarity: CardRarity.Tier = CardRarity.Tier.COMMON
## What an ability card raises: stat name to steps added. Empty for a
## new ability at Common rarity, and for anything that is not an ability.
var rolls: Dictionary = {}
## Whatever the asker wants back: an AbilityDefinition, a ClassDefinition
## or an AbilityMilestone.
var payload: Variant


## A card for an ability, passive or movement skill. `owned` is the
## player's copy of the ability, or null if they do not have it. A rarer
## card gives more upgrade steps.
static func for_ability(definition: AbilityDefinition, owned: Ability, tier: CardRarity.Tier = CardRarity.Tier.COMMON) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = definition
	option.title = definition.display_name
	option.color = Schools.color_of(definition.school)
	option.frame = option.color.darkened(0.35)
	var school: String = Schools.name_of(definition.school)
	match definition.kind:
		AbilityDefinition.Kind.PASSIVE:
			option.tag = "PASSIVE · " + school
			option.body = definition.summary
		AbilityDefinition.Kind.MOVEMENT:
			option.tag = "MOVEMENT (Shift) · " + school
			option.body = definition.summary
		_:
			option._fill_upgrade(definition, owned, tier, school)
	return option


func _fill_upgrade(definition: AbilityDefinition, owned: Ability, tier: CardRarity.Tier, school: String) -> void:
	rarity = tier
	var steps: Dictionary = {}
	var budget: int = CardRarity.STEPS[tier]
	if owned == null:
		# The first step of a new ability's card is the ability itself.
		budget -= 1
		tag = "NEW · " + school
		body = definition.summary
	else:
		steps = owned.get_steps()
	rolls = UpgradeRoll.roll(definition, steps, budget)
	var gained: int = 0
	for stat: String in rolls:
		gained += rolls[stat]
	var level_before: int = 1
	if owned != null:
		level_before = owned.level
		tag = "LEVEL %d · %s" % [owned.level + gained, school]
	if not rolls.is_empty():
		if not body.is_empty():
			body += "\n\n"
		body += definition.describe_rolls(steps, rolls)
	if definition.crosses_milestone(level_before, level_before + gained):
		body += "\n\nMILESTONE: choose a new form"
	if tier != CardRarity.Tier.COMMON:
		tag = "%s · %s" % [CardRarity.NAMES[tier].to_upper(), tag]
		frame = CardRarity.COLORS[tier]


## A card for one of the forms an ability can take at a milestone.
static func for_milestone(definition: AbilityDefinition, form: AbilityMilestone) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = form
	option.title = form.title
	option.color = Schools.color_of(definition.school)
	option.frame = option.color
	option.tag = "FORM · " + definition.display_name
	option.body = form.text
	return option


static func for_class(definition: ClassDefinition) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = definition
	option.title = definition.display_name
	option.color = definition.get_color()
	option.frame = option.color.darkened(0.35)
	option.tag = "TIER %d CLASS" % definition.tier
	option.body = definition.summary + "\n\n" + definition.get_points_text()
	return option
