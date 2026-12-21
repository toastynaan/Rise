class_name AbilityMilestone
extends Resource
## One of the forms an ability can take when it reaches a milestone level.
## The player picks one of two and keeps it for the rest of the run.
##
## Listed in AbilityDefinition.milestones. Entries with the same `level`
## are offered against each other.
##
## A form changes the ability's numbers. It is worked out after the
## upgrade steps, so later upgrades still count:
##   add     added to a number, for example {"count": 3.0}
##   scale   multiplies a number, for example {"damage": 1.6}
##   assign  sets a number outright. Used for switches the ability's
##           script reads, for example {"rear": 1.0}

@export var id: StringName = &""
## The ability level that offers this form.
@export var level: int = 6
@export var title: String = ""
@export_multiline var text: String = ""
@export var add: Dictionary = {}
@export var scale: Dictionary = {}
@export var assign: Dictionary = {}


## Changes `values` (stat name to number) in place.
func apply(values: Dictionary) -> void:
	for stat: String in add:
		values[stat] = values.get(stat, 0.0) + add[stat]
	for stat: String in scale:
		values[stat] = values.get(stat, 0.0) * scale[stat]
	values.merge(assign, true)
