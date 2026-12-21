class_name ClassDefinition
extends Resource
## The data for one class, for example Severer.
##
## Make one .tres file per class in resources/classes/ and add it to
## resources/classes/class_catalog.tres.
##
## How a class is earned:
##   Tier 1  Spend `cards_needed` cards on the class's one school.
##   Tier 2  Hold a Tier 1 class of one of the two schools, spend
##           `cards_needed` cards on the other, and reach `level_needed`.

@export var id: StringName = &""
@export var display_name: String = ""
@export_range(1, 2) var tier: int = 1
## One school for Tier 1, two for Tier 2.
@export var schools: Array[Schools.School] = []
@export var cards_needed: int = 4
@export var level_needed: int = 1
## Attribute points added on every level-up, in the order Might, Vitality,
## Agility, Spirit.
@export var auto_points: PackedInt32Array = PackedInt32Array([0, 0, 0, 0])
## Rule changes the class gives. See PlayerTraits for the list.
@export var traits: Array[StringName] = []
## What the rule changes do, in plain words. Shown to the player.
@export_multiline var summary: String = ""


func get_color() -> Color:
	if schools.is_empty():
		return Color.WHITE
	return Schools.color_of(schools[0])


## For example "+1 Might, +1 Agility per level".
func get_points_text() -> String:
	var parts: PackedStringArray = PackedStringArray()
	for attribute in PlayerStats.ATTRIBUTE_COUNT:
		if auto_points[attribute] > 0:
			parts.append("+%d %s" % [auto_points[attribute], PlayerStats.NAMES[attribute]])
	if parts.is_empty():
		return "No automatic points"
	return ", ".join(parts) + " per level"
