class_name SlideWear
extends RefCounted
## How far a gift to the slide has worn off. The longer the player lives off
## it without a pause, the less it gives, and a pause of the same length
## brings all of it back. It is what ends a slide that something keeps
## feeding.
##
## The school that gives the gift owns one and calls step() every tick.

var _worn: float = 0.0
## Seconds until nothing is left of the gift.
var _longest: float


func _init(longest: float) -> void:
	_longest = longest


func step(is_used: bool, delta: float) -> void:
	if is_used:
		_worn = minf(_worn + delta, _longest)
	else:
		_worn = maxf(_worn - delta, 0.0)


## The share of the gift that is left, from 1 when rested down to 0.
func get_share() -> float:
	return 1.0 - _worn / _longest
