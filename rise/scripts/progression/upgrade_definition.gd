class_name UpgradeDefinition
extends Resource
## Describes one upgrade the player can pick on level-up.
##
## Each upgrade is a .tres file in resources/upgrades/. To make it appear in
## the game, add it to resources/upgrades/upgrade_pool.tres.
##
## This is a definition. It never changes while the game runs. How many
## times the player has taken it is tracked by UpgradeManager.

enum Rarity { COMMON, UNCOMMON, RARE, EPIC, LEGENDARY }

## Unique name used in code and save data. Example: "sharpened_steel".
@export var id: StringName
@export var display_name: String = ""
## Short text shown on the level-up card.
@export_multiline var description: String = ""
@export var rarity: Rarity = Rarity.COMMON
## Build themes this upgrade belongs to. Example: ["martial"].
@export var tags: Array[StringName] = []
## How many times the player can take this upgrade in one run.
@export var max_stacks: int = 1
## The ids of upgrades the player must own before this one is offered.
## Usually empty. Example: ["second_blade"].
## (These are ids, not files. A script that lists its own type leaks memory
## when Godot closes.)
@export var required_upgrade_ids: Array[StringName] = []
## What the upgrade does. Every effect is applied each time it is taken.
@export var effects: Array[UpgradeEffect] = []
