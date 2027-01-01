class_name FireballTrail
extends Node3D
## Everything that comes off the fireballs of a level. It is left behind in
## the world: it keeps flying, slows down, falls and burns out by itself.
## Visual only.
##
##   FireballTrail
##   ├── Cinders   lumps that turn to smoke      cinder.gdshader
##   ├── Ropes     burning chunks with a rope    ember_rope.gdshader
##   └── Flecks    small flakes                  fleck.gdshader
##
## How long each lives, its drag and its weight are on the three nodes of
## fireball_trail.tscn. FireballLook sheds while it flies, FireballImpact when
## it bursts:
##
##   FireballTrail.of(self).flecks.add(place, velocity, size)

const _GROUP: String = "fireball_trail"
const _SCENE_PATH: String = "res://schools/fire/fireball/look/fireball_trail.tscn"

@onready var cinders: ShedBatch = $Cinders
@onready var ropes: ShedBatch = $Ropes
@onready var flecks: ShedBatch = $Flecks


## The one trail that all fireballs of the level share.
static func of(source: Node) -> FireballTrail:
	var trail: FireballTrail = source.get_tree().get_first_node_in_group(_GROUP) as FireballTrail
	if trail == null:
		trail = (load(_SCENE_PATH) as PackedScene).instantiate() as FireballTrail
		Level.of(source).add_child(trail)
	return trail


func _enter_tree() -> void:
	add_to_group(_GROUP)
