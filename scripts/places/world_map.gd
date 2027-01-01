class_name WorldMap
extends Node
## What there is to find on this floor, and what the player knows of it:
## the places, the keys they carry, and the hint to show right now.
##
## Add to the floor as a Node named "WorldMap". Every WorldPlace and gate
## signs itself in. The small map and the hint line read from here.

signal keys_changed

const GROUP: String = "world_map"
## A hint disappears when nobody has renewed it for this many ticks.
const _HINT_TICKS: int = 4

var places: Array[WorldPlace] = []
var gates: Array[WorldGate] = []
var keys: int = 0

var _hint: String = ""
var _hint_share: float = 0.0
var _hint_tick: int = -100


static func find(node: Node) -> WorldMap:
	return node.get_tree().get_first_node_in_group(GROUP) as WorldMap


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_child(GateBreach.new())


func add_key() -> void:
	keys += 1
	keys_changed.emit()
	GameEvents.announced.emit("A KEY  ·  IT OPENS ANY ONE SEALED WAY")


## Spends a key. Returns false without one.
func use_key() -> bool:
	if keys <= 0:
		return false
	keys -= 1
	keys_changed.emit()
	return true


## Shows a line at the bottom of the screen. Call it every tick for as long
## as it should stay. `share` fills a bar under it, 0 for none.
func show_hint(text: String, share: float = 0.0) -> void:
	_hint = text
	_hint_share = share
	_hint_tick = Engine.get_physics_frames()


func get_hint() -> String:
	if Engine.get_physics_frames() - _hint_tick > _HINT_TICKS:
		return ""
	return _hint


func get_hint_share() -> float:
	return _hint_share
