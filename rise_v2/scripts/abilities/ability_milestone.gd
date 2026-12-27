class_name AbilityMilestone
extends Resource
## One thing an ability gains when it reaches a tier.
##
## Listed in AbilityDefinition.milestones. When a tier has one entry the
## ability simply gains it. When it has more, the player picks one and
## keeps it for the rest of the run. Rare always has two: the forms.
##
## An entry with a `fusion` is a Fusion transformation. It counts once the
## player holds that Fusion. One that `mixes` needs no class: enough cards
## in the other school will do. See Fusions.get_mixed_for().
##
## An entry with `needs` carries an earlier choice on: it only counts for an
## ability that took that form.
##
## An entry changes the ability's numbers. It is worked out after the
## upgrade steps, so later ranks still count:
##   add     added to a number, for example {"count": 3.0}
##   scale   multiplies a number, for example {"damage": 1.6}
##   assign  sets a number outright. Used for switches the ability's
##           script reads, for example {"rear": 1.0}

@export var id: StringName = &""
## The tier that gives this. Rare by default.
@export var tier: AbilityTier.Tier = AbilityTier.Tier.RARE
## The Fusion this belongs to. Empty for the ability's own school.
@export var fusion: StringName = &""
## True for a transformation that works without the Fusion's rule.
@export var mixes: bool = false
## The id of the form the ability must have taken before. Empty for none.
@export var needs: StringName = &""
@export var title: String = ""
@export_multiline var text: String = ""
@export var add: Dictionary = {}
@export var scale: Dictionary = {}
@export var assign: Dictionary = {}
## The ability's grades from here on. Empty changes nothing. The forms at
## Rare set them. See AbilityGrades.
@export var grades: Array[int] = []


## True when an ability with the forms `chosen` can gain this. `held` are the
## player's Fusions, `mixed` those they can mix without a class.
func is_open(held: Array[StringName], mixed: Array[StringName], chosen: Array[AbilityMilestone]) -> bool:
	if needs != &"" and not chosen.any(func(form: AbilityMilestone) -> bool: return form.id == needs):
		return false
	return fusion == &"" or fusion in held or (mixes and fusion in mixed)


## Changes `values` (stat name to number) in place.
func apply(values: Dictionary) -> void:
	for stat: String in add:
		values[stat] = values.get(stat, 0.0) + add[stat]
	for stat: String in scale:
		values[stat] = values.get(stat, 0.0) * scale[stat]
	values.merge(assign, true)
