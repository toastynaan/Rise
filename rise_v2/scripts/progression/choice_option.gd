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
	## Makes an owned ability that is maxed a little stronger.
	EXTRA_RANK,
	## Raises an owned ability to `tier`.
	TIER_UP,
	## Gives an owned ability the Fusion transformation in `form`.
	TRANSFORM,
}

## Small line above the title, for example "NEW · Blade" or "RANK 3".
var tag: String = ""
var title: String = ""
var body: String = ""
## The ability's grades, at the foot of the card. Empty for other cards.
var grades: String = ""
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
		option.grades = AbilityGrades.describe(definition.grades)
		if new_tier > AbilityTier.Tier.COMMON:
			option.tag = "NEW · %s · %s" % [AbilityTier.NAMES[new_tier].to_upper(), school]
			option._mark_tier(new_tier)
	if definition.fusion != &"":
		option.tag = "FUSION · " + Fusions.find_definition(definition.fusion).display_name
		option.is_special = true
	return option


## A card that adds ranks to an owned ability: one, or two with luck.
static func for_rank(owned: Ability, ranks: int = 1) -> ChoiceOption:
	var option: ChoiceOption = _make(owned.definition)
	option.title = owned.get_display_name()
	option.action = Action.RANK
	option.rolls = UpgradeRoll.roll(owned.definition, owned.get_steps(), ranks)
	option.tag = "RANK %d · %s" % [owned.rank + ranks, Schools.name_of(owned.definition.school)]
	if ranks > 1:
		option.tag = "LUCKY · " + option.tag
		option.frame = AbilityTier.COLORS[AbilityTier.Tier.LEGENDARY]
	option.body = owned.definition.describe_rolls(owned.get_steps(), option.rolls)
	option.grades = AbilityGrades.describe(owned.get_grades())
	return option


## A card for an owned ability that is maxed.
static func for_extra_rank(owned: Ability) -> ChoiceOption:
	var option: ChoiceOption = _make(owned.definition)
	option.title = owned.get_display_name()
	option.action = Action.EXTRA_RANK
	option.tag = "RANK %d · %s" % [owned.get_shown_rank() + 1, Schools.name_of(owned.definition.school)]
	option.body = "+%d%% damage" % roundi(Ability.EXTRA_RANK_SHARE * 100.0)
	option.grades = AbilityGrades.describe(owned.get_grades())
	return option


## A card that raises an owned ability to its next tier.
static func for_tier_up(owned: Ability) -> ChoiceOption:
	var option: ChoiceOption = _make(owned.definition)
	var next: int = owned.get_next_tier()
	option.title = owned.get_display_name()
	option.action = Action.TIER_UP
	option.tier = next
	option.tag = "TIER UP · " + AbilityTier.NAMES[next].to_upper()
	option._mark_tier(next)
	option.body = _describe_gains(owned.get_tier_options(next))
	option.grades = AbilityGrades.describe(owned.get_grades())
	return option


## What a tier-up leads to. Three or more choices are only named: the next
## screen explains them.
static func _describe_gains(gains: Array[AbilityMilestone]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	if gains.size() > 1:
		parts.append("Choose one:")
	for gain in gains:
		if gains.size() > 2:
			parts.append(gain.title)
		else:
			parts.append(gain.title + ": " + gain.text)
	return "\n\n".join(parts)


## A card for a Fusion transformation of an ability that is already Epic.
static func for_transformation(owned: Ability, transformation: AbilityMilestone) -> ChoiceOption:
	var option: ChoiceOption = _make(owned.definition)
	option.action = Action.TRANSFORM
	option.form = transformation
	option.title = transformation.title
	option.tag = "%s · changes %s" % [_get_fusion_tag(transformation), owned.definition.display_name]
	option.body = transformation.text
	option.grades = AbilityGrades.describe(owned.get_grades())
	option._mark_tier(AbilityTier.Tier.EPIC)
	return option


## A card for one of the things an ability can gain at a tier.
static func for_milestone(owned: Ability, gained: AbilityMilestone) -> ChoiceOption:
	var definition: AbilityDefinition = owned.definition
	var option: ChoiceOption = _make(definition)
	option.grades = AbilityGrades.describe_change(owned.get_grades(), owned.get_grades_with(gained))
	option.payload = gained
	option.title = gained.title
	option.tag = "%s · %s" % [AbilityTier.NAMES[gained.tier].to_upper(), definition.display_name]
	if gained.fusion != &"":
		option.tag = _get_fusion_tag(gained)
	option.body = gained.text
	option._mark_tier(gained.tier)
	return option


## A card of the forge: one grade of an owned ability goes up a letter.
static func for_grade(owned: Ability, kind: int) -> ChoiceOption:
	var option: ChoiceOption = _make(owned.definition)
	var grades: Array[int] = owned.get_grades().duplicate()
	var before: int = grades[kind]
	grades[kind] += 1
	option.title = owned.get_display_name()
	option.tag = "FORGE · " + PlayerStats.NAMES[AbilityGrades.ATTRIBUTES[kind]]
	option.body = "%s %s becomes %s." % [PlayerStats.NAMES[AbilityGrades.ATTRIBUTES[kind]], AbilityGrades.LETTERS[before], AbilityGrades.LETTERS[grades[kind]]]
	option.grades = AbilityGrades.describe_change(owned.get_grades(), grades)
	return option


## A card of a chest. `held` is how many of them the player has.
static func for_trophy(trophy: TrophyDefinition, held: int) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = trophy
	option.title = trophy.title
	option.body = trophy.text
	option.tag = "%s · %s" % [AbilityTier.NAMES[trophy.rarity].to_upper(), PlayerTrophies.NAME]
	if held > 0:
		option.body += "\n\nYou have %d." % held
	option._mark_tier(trophy.rarity)
	return option


static func for_class(offer: ClassOffer) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	var definition: ClassDefinition = offer.definition
	option.payload = offer
	option.title = definition.get_name_at(offer.tier)
	option.color = definition.get_color()
	option.tag = "%s · %s" % [AbilityTier.NAMES[offer.tier].to_upper(), definition.get_school_text()]
	option.body = offer.text
	option._mark_tier(offer.tier)
	return option


## A card for a passive of the player's class, or for the upgrade of one the
## player holds.
static func for_passive(passive: SimplePassive, is_held: bool) -> ChoiceOption:
	var option: ChoiceOption = ChoiceOption.new()
	option.payload = passive
	option.title = passive.title
	option.body = passive.get_text(is_held)
	option.tag = "NEW PASSIVE"
	option.frame = Color.WHITE.darkened(0.35)
	if is_held:
		option.tag = "UPGRADE"
		option.body = "%s\nnow %s" % [passive.upgraded_text, passive.text]
		option._mark_tier(AbilityTier.Tier.EPIC)
	return option


## A card for the basic ability that turns into `big_move`.
static func for_big_move(basic: Ability, big_move: AbilityDefinition) -> ChoiceOption:
	var option: ChoiceOption = _make(big_move)
	option.payload = basic
	option.title = basic.get_display_name()
	option.tag = "RANK %d · becomes %s" % [basic.rank, big_move.display_name]
	option.body = "You give this up:\n" + basic.definition.summary
	option.grades = AbilityGrades.describe(big_move.grades)
	option.is_special = true
	return option


static func for_merge(parts: Array[Ability], merged: AbilityDefinition) -> ChoiceOption:
	var option: ChoiceOption = _make(merged)
	option.tag = "MERGE · %s + %s" % [parts[0].get_display_name(), parts[1].get_display_name()]
	option.body = merged.summary + "\n\nIt has the ranks of both. One ability slot is free again, for any school."
	option.grades = AbilityGrades.describe(AbilityGrades.best_of(parts[0].get_grades(), parts[1].get_grades()))
	option._mark_tier(AbilityTier.Tier.EPIC)
	return option


static func for_keeping(parts: Array[Ability]) -> ChoiceOption:
	var option: ChoiceOption = _make(parts[0].definition)
	option.title = "Keep both"
	option.tag = "%s · %s" % [parts[0].get_display_name(), parts[1].get_display_name()]
	option.body = "Two abilities, two slots. Both have risen with your class."
	return option


## A mixed form is named after its two schools, any other after its Fusion.
static func _get_fusion_tag(transformation: AbilityMilestone) -> String:
	var fusion: FusionDefinition = Fusions.find_definition(transformation.fusion)
	if transformation.mixes:
		return "MIX · %s + %s" % [Schools.name_of(fusion.schools[0]), Schools.name_of(fusion.schools[1])]
	return "FUSION · " + fusion.display_name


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
