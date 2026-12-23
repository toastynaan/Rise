class_name LineVolley
extends RefCounted
## Hanging lines that ignite together, and whom their flash has hurt.
## See SearingEdgeRule.

var lines: Array[HangingLine] = []
## Seconds until they ignite.
var fuse: float = 1.5
var fuse_length: float = 1.5
## How many of the lines have ignited.
var lit: int = 0
## How many lines have hurt each enemy, by serial. A boss counts under the
## negative of its instance id.
var touched: Dictionary = {}
## True for the lines the cuts themselves left, not for copies of them.
var is_first: bool = false
## The Sun's Edge: the lines as they hung, while this volley turns away
## from them.
var turns_from: Array[HangingLine] = []


func _init(seconds: float) -> void:
	fuse = seconds
	fuse_length = seconds


## From 0 when they were drawn to 1 when they ignite.
func get_heat() -> float:
	return 1.0 - clampf(fuse / fuse_length, 0.0, 1.0)


func is_lit() -> bool:
	return fuse <= 0.0
