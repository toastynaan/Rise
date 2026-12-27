class_name SlideTip
extends Node
## Tells the player about sliding, the first time they stand on a slope.
## Gone for good once they have slid.

## Steeper than this the tip shows. 1 is flat ground.
const _STEEP: float = 0.965

var _player: PlayerController
var _map: WorldMap


func _physics_process(_delta: float) -> void:
	if _player == null:
		_player = PlayerController.find(self)
		_map = WorldMap.find(self)
		return
	if _player.slide.has_slid:
		queue_free()
	elif _player.is_on_floor() and _player.get_floor_normal().y < _STEEP and _map.get_hint().is_empty():
		_map.show_hint("Hold C or the right mouse button to slide")
