class_name BloodShed
extends Node3D
## Every loose piece of blood in a level. It is left behind in the world: it keeps
## flying, slows down, falls and lies on the ground. Visual only.
##
##   BloodShed
##   ├── Drops     single drops                         drop.gdshader
##   ├── Strings   a drop with a string behind it       string.gdshader
##   ├── Jets      a thick spout that ends in a point   string.gdshader
##   └── Shards    splinters of hard blood              shard.gdshader
##
## How long each lives, its drag and its weight are on the nodes of
## blood_shed.tscn. Every Blood move sheds into the same four:
##
##   BloodShed.of(self).drops.add(place, velocity, size, delay, floor_height)
##
## BloodSplash has the whole splashes.

const _GROUP: String = "blood_shed"
const _SCENE_PATH: String = "res://schools/blood/shared/blood_shed.tscn"

@onready var drops: ShedBatch = $Drops
@onready var strings: ShedBatch = $Strings
@onready var jets: ShedBatch = $Jets
@onready var shards: ShedBatch = $Shards


## The one that all blood of the level shares.
static func of(source: Node) -> BloodShed:
	var shed: BloodShed = source.get_tree().get_first_node_in_group(_GROUP) as BloodShed
	if shed == null:
		shed = (load(_SCENE_PATH) as PackedScene).instantiate() as BloodShed
		Level.of(source).add_child(shed)
	return shed


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	shards.multimesh.mesh = BloodCrystal.get_splinter()
