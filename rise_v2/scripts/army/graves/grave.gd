class_name Grave
extends RefCounted
## One open grave. Graves makes them and closes them.

const OPEN_TIME: float = 0.35
const CLOSE_TIME: float = 0.6

var position: Vector3
var yaw: float = 0.0
## The kind of summon that fell here, an ArmySim.Unit. -1 if none did.
var unit: int = -1
## A great grave: the next warrior from it rises as an Undead Knight.
var is_great: bool = false
## The next summon out of it is a wraith. See OpenMouths.
var is_haunted: bool = false
## Seconds until it closes by itself. INF never.
var time_left: float = 10.0
## The status the grave gives to whoever steps on it. See TaintedGround.
var taint: Status.Kind = Status.Kind.NONE
var taint_time: float = 0.0
var taint_power: float = 0.0
## Seconds since it opened, and since it began to close. Below 0 while
## it is open.
var age: float = 0.0
var closing: float = -1.0


func is_open() -> bool:
	return closing < 0.0


## From 0 (closed) to 1 (open), for drawing it.
func get_openness() -> float:
	var openness: float = ease(clampf(age / OPEN_TIME, 0.0, 1.0), 0.4)
	if closing >= 0.0:
		openness *= 1.0 - smoothstep(0.0, 1.0, closing / CLOSE_TIME)
	return openness
