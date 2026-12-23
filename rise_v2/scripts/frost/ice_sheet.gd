class_name IceSheet
extends RefCounted
## One patch of frozen floor. Made by IceSheets.lay().
##
## Its owner may change `position`, `radius` and `time_left` while it lies.

enum Look {
	## A thin white crust. Frost Nova leaves it.
	RIME,
	## Clear ice with cracks. The ribbon, Glass Floor, the frozen domain.
	ICE,
	## Deep snow. Blizzard's Snowdrift.
	SNOW,
}

var position: Vector3 = Vector3.ZERO
var radius: float = 1.0
var time_left: float = 2.0
var age: float = 0.0
var look: Look = Look.RIME
## What laid it: an ability's or skill's id, or a trait's name.
var source: StringName = &""
## The share of speed that enemies on it lose. They are Chilled.
var chill_share: float = 0.35
## Above 0, enemies that step on it are Frozen for so many seconds.
var freeze_time: float = 0.0
## True if its freeze ignores how many may be Frozen at once.
var freezes_all: bool = false
var look_seed: float = randf()

## Seconds until it next touches what stands on it.
var wait: float = 0.0
var _is_melting: bool = false


## False once it has melted.
func is_solid() -> bool:
	return not _is_melting and time_left > 0.0


## Lets it melt at once. IceSheets.melt() calls this.
func melt() -> void:
	_is_melting = true
	time_left = minf(time_left, 0.4)


## True if `place` is on it, or within `margin` of its edge.
func covers(place: Vector3, margin: float = 0.0) -> bool:
	return Vector2(place.x - position.x, place.z - position.z).length() <= radius + margin
