class_name AbilityGrades
extends RefCounted
## How well an ability uses the player's damage, attack speed and damage
## over time. The design is in Rise_Prototype_Spec/11_BUILD_SYSTEM.md.
##
## A grade is a letter. A uses 150% of a bonus, B all of it and C half of
## it. A dash means the ability has no use for it.
##
## Three grades always come as a list in the order of Kind. The first ones
## are in AbilityDefinition.grades, and a form can change them
## (AbilityMilestone.grades). Ability puts them together.

enum Kind { HIT, SPEED, OVER_TIME }
enum Grade { NONE, C, B, A }

const COUNT: int = 3
## What a bonus is multiplied by for each Grade.
const SCALES: Array[float] = [0.0, 0.5, 1.0, 1.5]
const LETTERS: Array[String] = ["–", "C", "B", "A"]
## The attribute behind each Kind.
const ATTRIBUTES: Array[PlayerStats.Attribute] = [
	PlayerStats.Attribute.MIGHT,
	PlayerStats.Attribute.DEXTERITY,
	PlayerStats.Attribute.INTELLIGENCE,
]


## The grades of an ability with the forms in `milestones`. The last form
## that changes them decides.
static func of(definition: AbilityDefinition, milestones: Array[AbilityMilestone]) -> Array[int]:
	var result: Array[int] = definition.grades.duplicate()
	for form in milestones:
		if not form.grades.is_empty():
			result = form.grades.duplicate()
	return result


## The better grade of the two in each place. For a merged ability.
static func best_of(first: Array[int], second: Array[int]) -> Array[int]:
	var result: Array[int] = []
	for kind in COUNT:
		result.append(maxi(first[kind], second[kind]))
	return result


## What a form does to the grades, one line for each, for example
## "Might B → C". A grade that stays is written as in describe().
static func describe_change(from: Array[int], to: Array[int]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for kind in COUNT:
		var text: String = "%s %s" % [PlayerStats.NAMES[ATTRIBUTES[kind]], LETTERS[from[kind]]]
		if from[kind] != to[kind]:
			text += " → " + LETTERS[to[kind]]
		parts.append(text)
	return "\n".join(parts)


## For example "Might B  ·  Dexterity A  ·  Intelligence C".
static func describe(grades: Array[int]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for kind in COUNT:
		parts.append("%s %s" % [PlayerStats.NAMES[ATTRIBUTES[kind]], LETTERS[grades[kind]]])
	return "  ·  ".join(parts)
