class_name WaterShed
extends Node3D
## Every loose piece of water in a level. It is left behind in the world: it keeps
## flying, slows down, falls and lies on the ground. Visual only.
##
##   WaterShed
##   ├── Drops       single drops                          drop.gdshader
##   ├── Jets        pointed splinters of water            jet.gdshader
##   ├── DarkDrops   the same two for dark water
##   ├── DarkJets
##   └── Splinters   ice that flies off                   splinter.gdshader
##
## How long each lives, its drag and its weight are on the nodes of water_shed.tscn.
## WaterFx has the whole splashes.

const _GROUP: String = "water_shed"
const _SCENE_PATH: String = "res://schools/water/shared/water_shed.tscn"

@onready var drops: ShedBatch = $Drops
@onready var jets: ShedBatch = $Jets
@onready var dark_drops: ShedBatch = $DarkDrops
@onready var dark_jets: ShedBatch = $DarkJets
@onready var splinters: ShedBatch = $Splinters


## The one that all water of the level shares.
static func of(source: Node) -> WaterShed:
	var shed: WaterShed = source.get_tree().get_first_node_in_group(_GROUP) as WaterShed
	if shed == null:
		shed = (load(_SCENE_PATH) as PackedScene).instantiate() as WaterShed
		Level.of(source).add_child(shed)
	return shed


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	splinters.multimesh.mesh = FrostLook.get_shard()


func get_drops(is_dark: bool) -> ShedBatch:
	return dark_drops if is_dark else drops


func get_jets(is_dark: bool) -> ShedBatch:
	return dark_jets if is_dark else jets
