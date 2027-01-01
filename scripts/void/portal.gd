class_name Portal
extends RefCounted
## One pair of mouths. Made by Portals.open(), which returns it so that the
## caller can change the values below at once. Portals does all the work.

const LONGEST: float = 12.0
## The far mouth of a portal in the air opens this high.
const DROP_HEIGHT: float = 3.0
const _BODY_REACH: float = 0.35

## The two mouths, on the floor. Neither moves, but see `is_carried`.
var near: Vector3
var far: Vector3
## Flat. The way things go into the near mouth, and out of the far one.
var near_way: Vector3 = Vector3.FORWARD
var far_way: Vector3 = Vector3.FORWARD
## Width of both mouths in meters.
var width: float = 2.0
## How wide the far mouth looks, if not as wide as the near one. 0 is the
## same, below 0 is not drawn at all.
var far_look: float = 0.0
var time_left: float = 5.0
## A Fusion may set this: it never runs out and lets 20 more through every
## ten seconds. It still counts as one of the two pairs.
var is_permanent: bool = false
## The near mouth lies on the floor (Pitfall).
var is_flat: bool = false
## The near mouth goes along with the player (Shield Door). Whoever sets this
## moves `near` and `near_way` every tick.
var is_carried: bool = false
## How high above the floor the far mouth hangs. 0 stands upright on it.
var height: float = 0.0

## How many normal enemies may still pass, and how many a second.
var enemies_left: int = 20
var pace: float = 8.0
## What it leaves on enemies that pass or touch it.
var corrupt_time: float = 4.0
var corrupt_share: float = 0.15
## Damage of the fall out of a mouth in the air, on the one that falls and
## on what it lands on.
var landing: float = 0.0
## One shot goes in and this many come out, each with this share of the
## damage (Gunport).
var shot_copies: int = 1
var shot_share: float = 1.0
## Dealt to whoever stands in a mouth when it closes. Kills normal enemies.
var snap_hit: HitInfo
## Every kind of player attack passes, not only shots (Worldgate).
var passes_all: bool = false
## What its damage is counted under.
var source: StringName = &"rift_portal"
## Called with the index of every enemy that has just come out, if set.
var on_enemy: Callable

## Enemies that have passed so far.
var passed: int = 0
var age: float = 0.0
var allowance: float = 1.0
var is_closed: bool = false
## Shots that have been through it, by instance id.
var trips: Dictionary = {}


## True if a body of this radius touches the near mouth.
func is_touched_by(place: Vector3, radius: float) -> bool:
	return is_at(near, near_way, is_flat, place, radius)


## The same for either mouth.
func is_at(mouth: Vector3, way: Vector3, lies_flat: bool, place: Vector3, radius: float) -> bool:
	if absf(place.y - mouth.y) > 2.2:
		return false
	if lies_flat:
		return RiftSpots.flat_distance(place, mouth) <= width * 0.5
	var half: Vector3 = way.cross(Vector3.UP) * width * 0.5
	return Hits.distance_to_line(place, mouth - half, mouth + half) <= radius + _BODY_REACH


## True if a shot that went from `from` to `to` in this tick went in.
func is_entered(from: Vector3, to: Vector3) -> bool:
	if is_flat:
		return RiftSpots.flat_distance(to, near) <= width * 0.4
	var side: Vector3 = near_way.cross(Vector3.UP)
	var before: float = (from - near).dot(near_way)
	var after: float = (to - near).dot(near_way)
	if (before > 0.0) == (after > 0.0) and absf(after) > 0.15:
		return false
	return absf((to - near).dot(side)) <= width * 0.5 + 0.15


## A place in front of the far mouth where the `n`th body steps out.
func get_exit(n: int) -> Vector3:
	if height > 0.0:
		return far + RiftSpots.slot(n % 12, 0.3 * maxf(width * 0.5, 1.0))
	var side: Vector3 = far_way.cross(Vector3.UP) * (float(n % 5) - 2.0) * width * 0.2
	return far + far_way * (0.6 + 0.4 * (n % 3)) + side
