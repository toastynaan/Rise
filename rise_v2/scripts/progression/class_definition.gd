class_name ClassDefinition
extends Resource
## The data for one class line, for example the one that starts as Severer.
##
## Make one .tres file per class in resources/classes/ and add it to
## resources/classes/class_catalog.tres.
##
## The number of schools decides how rare a class is at least:
##   none    Common: Warrior, Mage and so on. Works with any school.
##   one     Uncommon. Brings the big move of its school.
##   two     Rare. Brings a Fusion and remakes one ability of each school.
##   three   Mythic. Brings the Fusions between all three.
##
## A class gives simple passives to pick from, and rules that come with its
## tier. The classes of Fire, Frost, Blood, Blade and Force have one rule from
## Rare on. For a class of two schools that is its Fusion's. The other classes
## still have a rule at every tier. When a class can evolve is in
## EvolutionRules.

@export var id: StringName = &""
@export var display_name: String = ""
## A label and nothing more: Warrior, Mage, Summoner and so on.
@export var archetype: String = ""
@export var schools: Array[Schools.School] = []
@export var fusion: StringName = &""
@export_multiline var summary: String = ""
## The two attributes the class raises by itself on every level. The first
## one gets the odd point.
@export var fixed_attributes: Array[PlayerStats.Attribute] = [PlayerStats.Attribute.MIGHT, PlayerStats.Attribute.VITALITY]
## The ids of the three simple passives it offers. See PlayerPassives.
@export var passives: Array[StringName] = []
## The ids of its skills in the ability pool. An empty one changes nothing.
@export var primary_skill: StringName = &""
@export var movement_skill: StringName = &""
@export var steps: Array[ClassStep] = []
## One school: the ability in the pool that a basic turns into.
@export var big_move: StringName = &""
## Two schools: ability id to the id of the form it is remade into.
@export var replaces: Dictionary = {}
## The ability its two abilities can merge into from Epic on.
@export var merged_ability: StringName = &""
## Three schools: the Fusions it brings.
@export var more_fusions: Array[StringName] = []


func get_lowest_tier() -> int:
	match schools.size():
		0:
			return AbilityTier.Tier.COMMON
		1:
			return AbilityTier.Tier.UNCOMMON
		2:
			return AbilityTier.Tier.RARE
	return AbilityTier.Tier.MYTHIC


func get_fusions() -> Array[StringName]:
	var result: Array[StringName] = more_fusions.duplicate()
	if fusion != &"":
		result.append(fusion)
	return result


## The schools it needs, for example "Fire + Blood".
func get_school_text() -> String:
	var names: PackedStringArray = PackedStringArray()
	for school in schools:
		names.append(Schools.name_of(school))
	if names.is_empty():
		return "Any school"
	return " + ".join(names)


func is_fusion_class() -> bool:
	return fusion != &""


func get_color() -> Color:
	if schools.is_empty():
		return Color.WHITE
	return Schools.color_of(schools[0])


## The rules it gives up to `tier`, lowest first.
func get_rules(tier: int) -> Array[ClassStep]:
	var result: Array[ClassStep] = steps.filter(func(step: ClassStep) -> bool: return step.tier <= tier and not step.is_resting)
	result.sort_custom(func(a: ClassStep, b: ClassStep) -> bool: return a.tier < b.tier)
	return result


## The class's name at `tier`.
func get_name_at(tier: int) -> String:
	var found: String = display_name
	for step in steps:
		if step.tier <= tier and not step.display_name.is_empty():
			found = step.display_name
	return found


## For example "Might and Agility rise each level".
func get_points_text() -> String:
	return "+ %s, + %s every level" % [PlayerStats.NAMES[fixed_attributes[0]], PlayerStats.NAMES[fixed_attributes[1]]]
