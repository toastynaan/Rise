class_name ClassDefinition
extends Resource
## The data for one class line, for example the one that starts as Severer.
##
## Make one .tres file per class in resources/classes/ and add it to
## resources/classes/class_catalog.tres.
##
## There are two kinds:
##   A starter class has one school. It is taken at level 10 and its line
##   runs through all six tiers, one ClassStep each.
##   A Fusion class has two schools and a `fusion`. It is taken from level
##   25 by a player whose starter class is of one of them. The player keeps
##   every step of their starter line, and goes on earning them. The
##   Fusion class brings its name, its hand-fired skill and its own steps.
##
## What each tier asks for is in PlayerClasses.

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
## The ids of its skills in the ability pool. An empty one changes nothing.
@export var primary_skill: StringName = &""
@export var movement_skill: StringName = &""
@export var steps: Array[ClassStep] = []


func is_fusion_class() -> bool:
	return fusion != &""


func get_color() -> Color:
	if schools.is_empty():
		return Color.WHITE
	return Schools.color_of(schools[0])


func get_step(tier: int) -> ClassStep:
	for step in steps:
		if step.tier == tier:
			return step
	return null


## The class's name at `tier`.
func get_name_at(tier: int) -> String:
	var found: String = display_name
	for step in steps:
		if step.tier <= tier and not step.display_name.is_empty():
			found = step.display_name
	return found


## For example "Might and Agility rise each level".
func get_points_text() -> String:
	return "%s and %s rise with each level" % [PlayerStats.NAMES[fixed_attributes[0]], PlayerStats.NAMES[fixed_attributes[1]]]
