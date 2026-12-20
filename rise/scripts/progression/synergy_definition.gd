class_name SynergyDefinition
extends Resource
## Describes one synergy: a bonus that unlocks when the build has enough
## upgrades of certain tags.
##
## Each synergy is a .tres file in resources/synergies/. To make it appear in
## the game, add it to the `synergies` list on the Player's Synergies node.
##
## This is a definition. It never changes while the game runs. Which
## synergies are active is tracked by SynergyManager.

## Unique name used in code and save data. Example: "crimson_edge".
@export var id: StringName
@export var display_name: String = ""
## Short text shown in the build summary and when the synergy unlocks.
@export_multiline var description: String = ""
## How many upgrades of each tag the build needs. Each stack of an upgrade
## counts. Example: { "martial": 2, "blood": 2 }.
@export var required_tags: Dictionary[StringName, int] = {}
## What the synergy does. Applied once, when the synergy unlocks.
@export var effects: Array[UpgradeEffect] = []
