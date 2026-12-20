class_name EvolutionDefinition
extends Resource
## Describes one visual change to the character, such as shoulder plates or
## an aura, and when the build earns it.
##
## Each one is a .tres file in resources/evolutions/. To make it appear in
## the game, add it to the `evolutions` list on the Player's Evolution node.
##
## An evolution is looks only. It never changes gameplay. The piece it adds
## is a scene with meshes, lights or particles and no collision.

## Unique name used in code and save data. Example: "martial_pauldrons".
@export var id: StringName
## Shown to the player when the piece appears. Example: "Steel Pauldrons".
@export var display_name: String = ""

@export_group("When it appears")
## The player's level must be at least this.
@export var required_level: int = 5
## How many upgrades of each tag the build needs. Leave empty for a piece
## that any build can show. Example: { "martial": 2 }.
@export var required_tags: Dictionary[StringName, int] = {}

@export_group("What it shows")
## The place on the character this piece goes. It must match the slot_name
## of an EvolutionSlot in the player scene. Example: "shoulders".
@export var slot: StringName
## The scene that is added to the slot.
@export var piece_scene: PackedScene
## When several evolutions want the same slot, the highest priority wins.
## On equal priority, the one whose tags the build has more of wins.
@export var priority: int = 0
