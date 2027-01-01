class_name SteamCloud
extends RefCounted
## One cloud of steam. Made by SteamClouds.lay().

var position: Vector3 = Vector3.ZERO
var radius: float = 2.0
var time_left: float = 3.0
var age: float = 0.0
## Puffs owed to the view, as a fraction of one.
var owed: float = 0.0


func covers(place: Vector3, margin: float = 0.0) -> bool:
	return absf(place.y - position.y) < 3.0 and Vector2(place.x - position.x, place.z - position.z).length() <= radius + margin
