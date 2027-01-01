class_name PassiveUpgrade
extends Resource
## The stronger version of one passive. A class gives one upgrade at Epic,
## one at Legendary and one at Mythic, and the player picks the passive.
## Listed in resources/classes/passive_upgrades.tres.

## The trait of the passive it improves.
@export var passive: StringName = &""
@export var title: String = ""
@export_multiline var text: String = ""
## The trait it turns on. The passive's own trait stays on as well.
@export var trait_name: StringName = &""
