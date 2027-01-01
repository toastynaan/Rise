class_name FirePatch
extends RefCounted
## One patch of burning floor. Made by FirePatches.light().
##
## Its owner may change `position`, `radius` and `time_left` while it burns.

enum Look {
	## Flames over scorched stone.
	FLAMES,
	## Glowing melted stone with small flames.
	MOLTEN,
	## A circle of flames over a little soot. Drawn by RoundFires.
	ROUND,
}

var position: Vector3 = Vector3.ZERO
var radius: float = 1.0
var time_left: float = 2.0
var age: float = 0.0
## Dealt to everything on it on every beat.
var hit: HitInfo
var look: Look = Look.FLAMES
## How tall its flames are. 1 is normal, 0 draws none.
var flame_height: float = 1.0
## True for a fire that goes where something else goes, such as the one
## around the player. Wells and Firelift leave it alone.
var is_carried: bool = false
## True for fire that has been through a rift. See FireCrossing.
var has_crossed: bool = false
## Above 0 for a moment after flare_up().
var flare: float = 0.0
var flame_seed: float = randf()
## How the ground lies under it.
var tilt: Basis = Basis.IDENTITY

## True for the weaker fire of an extra projectile. See FirePatches.
var is_extra: bool = false

## Seconds until it next hurts what stands on it.
var wait: float = 0.0
var _is_out: bool = false


## False once it has burned out or was put out.
func is_burning() -> bool:
	return not _is_out and time_left > 0.0


## Makes the flames leap for a moment. For the look only.
func flare_up() -> void:
	flare = 1.0


## Lets it die down at once. FirePatches.put_out() calls this.
func die_down() -> void:
	_is_out = true
	time_left = minf(time_left, 0.35)


## True if `place` is on it.
func covers(place: Vector3, margin: float = 0.0) -> bool:
	return Vector2(place.x - position.x, place.z - position.z).length() <= radius + margin
