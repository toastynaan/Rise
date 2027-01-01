class_name FireShed
extends Node3D
## Everything that comes off the fires of a level. It is left behind in
## the world: it keeps flying, slows down, falls and burns out by itself.
## Visual only.
##
##   FireShed
##   ├── Cinders   lumps that turn to smoke      cinder.gdshader
##   ├── Ropes     burning chunks with a rope    ember_rope.gdshader
##   └── Flecks    small flakes                  fleck.gdshader
##
## How long each lives, its drag and its weight are on the three nodes of
## fire_shed.tscn. Every Fire move sheds into the same three:
##
##   FireShed.of(self).flecks.add(place, velocity, size)

const _GROUP: String = "fire_shed"
const _SCENE_PATH: String = "res://schools/fire/shared/fire_shed.tscn"

@onready var cinders: ShedBatch = $Cinders
@onready var ropes: ShedBatch = $Ropes
@onready var flecks: ShedBatch = $Flecks


## The one that all fires of the level share.
static func of(source: Node) -> FireShed:
	var trail: FireShed = source.get_tree().get_first_node_in_group(_GROUP) as FireShed
	if trail == null:
		trail = (load(_SCENE_PATH) as PackedScene).instantiate() as FireShed
		Level.of(source).add_child(trail)
	return trail


func _enter_tree() -> void:
	add_to_group(_GROUP)
