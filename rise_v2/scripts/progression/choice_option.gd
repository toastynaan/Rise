class_name ChoiceOption
extends RefCounted
## One card on a choice screen: a level-up card, a first ability, a class
## or an ability's form.
##
## The screen only shows these. Whoever asked the question decides what
## each one means, using `payload` and `action`.

## What picking an ability card does.
enum Action {
	## Adds a new ability or passive.
	GAIN,
	## Adds one rank to an owned ability.
	RANK,
	## Raises an owned ability to `tier`.
	TIER_UP,
	## Gives an owned ability the Fusion transformation in `form`.
	TRANSFORM,
}

## Small line above the title, for example "NEW · Blade" or "RANK 3".
var tag: String = ""
var title: String = ""
var body: String = ""
var color: Color = Color.WHITE
## The colour of the card's border.
var frame: Color = Color.WHITE
## Tier-ups, transformations and classes get a thicker border.
var is_special: bool = false
var action: Action = Action.GAIN
## The tier a new ability starts at, or a tier-up leads to.
var tier: int = AbilityTier.Tier.COMMON
## What a RANK card raises: stat name to steps added.
var rolls: Dictionary = {}
var form: AbilityMilestone
## Whatever the asker wants back: an AbilityDefinition, a ClassOffer or an
## AbilityMilestone.
var payload: Variant


## A card for an ability or passive the player does not have.
static func for_new(definition: AbilityDefinition, new_tier: int = AbilityTier.Tier.COMMON) -> ChoiceOption:
	var option: ChoiceOption = _make(definition)
	var school: String = Schools.name_of(definition.school)
	option.body = definition.summary
	option.tag = "NEW · " + school
	if definition.kind == AbilityDefinition.Kind.PASSIVE:
		option.tag = "PASSIVE · " + school
	else:
		option.tier = new_tier
		if new_tier > AbilityTier.Tier.COMMON:
			option.tag = "NEW · %s · %s" % [AbilityTier.NAMES[new_tier].to_upper(), school]
			option._mark_tier(new_tier)
	if definition.fusion != &"":
		option.tag = "FUSION · " + Fusions.find_definition(definition.fusion).display_name
		option.is_special = true
	return option


## A card that adds one rank to an owned ability.
static func for_rank(owned: Ability) -> ChoiceOption:
	var option: ChoiceOption = _make(owned.definition)
	option.action = Action.RANK
	option.rolls = UpgradeRoll.roll(owned.definition, owned.get_steps())
	option.tag = "RANK %d · %s" % [owned.rank + 1, Schools.name_of(owned.definition.school)]
	option.body = owned.definition.describe_rolls(owned.get_steps(), option.rolls)
	return option


## A card that raises an owned ability to its next tier.
static func for_tier_up(owned: Ability) -> ChoiceOption:
	var option: ChoiceOption = _make(owned.definition)
	var next: int = owned.get_next_tier()
	option.action = Action.TIER_UP
	option.tier = next
	option.tag = "TIER UP · " + AbilityTier.NAMES[next].to_upper()
	option._mark_tier(next)
	var gains: Array[AbilityMilestone] = owned.definition.get_options(next, owned.player.fusions.get_held())
	var parts: PackedStringArray = PackedStringArray()
	if gains.size() > 1:
		parts.append("Choose one:")
	for gain in gains:
		parts.append(gain.title + ": " + gain.text)
	option.body = "\n\n".join(parts)
	return option


## A card for a Fusion transformation of an ability that is already Epic.
static func for_transformation(owned: Ability, transformation: AbilityMilestone) -> ChoiceOption:
	var option: ChoiceOption = _make(owned.definition)
	option.action = Action.TRANSFORM
	option.form = transformation
	option.title = transformation.title
	option.tag = "FUSION · %s · changes %s" % [Fusions.find_definition(transformation.fusion).display_name, owned.definition.display_name]
	option.body = transformation.text
	option._mark_tier(AbilityTier.Tier.EPIC)
	return option


## A card for one of the things an ability can gain at a tier.
static func for_milestone(definition: AbilityDefinition, gained: AbilityMilestone) -> ChoiceOption:
	var option: ChoiceOption = _make(definition)
	option.payload = gained
	option.title = gained.title
	option.tag = "%s · %s" % [AbilityTier.NAMES[gained.tier].to_upper(), definition.display_name]
	if gained.fusion != &"":
		option.tag = "FUSION · " + Fusions.find_definition(gained.fusion).display_name
	option.body = gained.text
	option._mark_tier(gained.tier)
	return option


static func for_class(offer: ClassOffer) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	var definition: ClassDefinition = offer.definition
	option.payload = offer
	option.title = definition.get_name_at(offer.tier)
	option.color = definition.get_color()
	option.tag = "%s · %s" % [AbilityTier.NAMES[offer.tier].to_upper(), definition.archetype]
	option.body = offer.text + "\n\n" + definition.get_points_text()
	option._mark_tier(offer.tier)
	return option


static func _make(definition: AbilityDefinition) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = definition
	option.title = definition.display_name
	option.color = Schools.color_of(definition.school)
	option.frame = option.color.darkened(0.35)
	return option


func _mark_tier(marked: int) -> void:
	frame = AbilityTier.COLORS[marked]
	is_special = true
