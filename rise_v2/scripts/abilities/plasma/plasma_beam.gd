class_name PlasmaBeam
extends RefCounted
## One beam of plasma between two ends. Made by PlasmaRule.join(). An end is
## a Foe or a Callable that returns a place.
##
## Its owner may set `time_left` to keep it, or call cut_off().

## Just over the heads, or a crowd would hide the web that runs through it.
const _HEAD: Vector3 = Vector3(0.0, 1.95, 0.0)

enum Kind {
	## Between two enemies that are Burning and Shocked.
	WEB,
	## From one of the other pieces of the Fusion.
	PIECE,
	## From an enemy to the Grounding Rod.
	SPOKE,
}

var kind: Kind = Kind.WEB
var time_left: float = 1.0
var age: float = 0.0
## Which end stays when a Grounding Rod takes the other: 0, 1, or -1 for
## the one further away.
var keeps: int = -1
var from: Vector3
var to: Vector3

## Each a Foe or a Callable.
var _ends: Array = []


func _init(first: Variant, second: Variant) -> void:
	_ends = [first, second]
	refresh()


## Moves both ends. False when one of them is gone.
func refresh() -> bool:
	if not _is_there(_ends[0]) or not _is_there(_ends[1]):
		return false
	from = _find(_ends[0])
	to = _find(_ends[1])
	return true


func cut_off() -> void:
	time_left = 0.0


## The enemy at this end, or null.
func get_foe(end: int) -> Foe:
	return _ends[end] as Foe if _ends[end] is Foe else null


func has_foe(key: int) -> bool:
	for end in 2:
		if get_foe(end) != null and get_foe(end).get_key() == key:
			return true
	return false


## One end lets go and joins `place` instead.
func move_end(place: Callable, center: Vector3) -> void:
	var stays: int = keeps
	if stays == -1:
		stays = 0 if from.distance_squared_to(center) > to.distance_squared_to(center) else 1
	_ends = [_ends[stays], place]
	refresh()


func _is_there(end: Variant) -> bool:
	if end is Foe:
		return (end as Foe).is_alive()
	return (end as Callable).is_valid()


func _find(end: Variant) -> Vector3:
	if end is Foe:
		return (end as Foe).get_position() + _HEAD
	return (end as Callable).call()
