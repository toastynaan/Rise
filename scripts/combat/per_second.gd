class_name PerSecond
extends RefCounted
## A limit on how often something happens in any one second.
##
##   var limit: PerSecond = PerSecond.new(20)
##   if limit.claim(): do_it()

var most: int = 20

## The ticks of the last second in which it happened, oldest first.
var _ticks: PackedInt32Array = PackedInt32Array()


func _init(count: int) -> void:
	most = count


## True if it may happen now. It is then counted.
func claim() -> bool:
	if count() >= most:
		return false
	_ticks.append(Engine.get_physics_frames())
	return true


## How often it happened in the last second.
func count() -> int:
	var oldest: int = Engine.get_physics_frames() - Engine.physics_ticks_per_second
	while not _ticks.is_empty() and _ticks[0] <= oldest:
		_ticks.remove_at(0)
	return _ticks.size()
