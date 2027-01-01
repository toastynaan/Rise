class_name ArmorSides
extends RefCounted
## The four sides of armor on a heavy enemy or boss, and the rules that
## open them.
##
## A cut that leaves it under 70% health opens the side that was cut. Under
## 40% the opposite side goes as well. A cut that lands on an open side
## deals half again as much, so it pays to circle a boss.
##
## Open sides are a set of bits, one per Side. HordeBodies keeps them for
## the swarm's heavy enemies, BigEnemy for bosses. The mannequin shader
## draws an open side raw.

enum Side { FRONT, RIGHT, BACK, LEFT }

const SIDE_COUNT: int = 4
const OPEN_DAMAGE: float = 1.5
const _FIRST_BELOW: float = 0.7
const _SECOND_BELOW: float = 0.4


## The side a hit lands on. `direction` is the way the hit travels and
## `yaw` the way the body faces.
static func side_of(direction: Vector3, yaw: float) -> int:
	var local: Vector3 = (-direction).rotated(Vector3.UP, -yaw)
	if absf(local.z) >= absf(local.x):
		if local.z <= 0.0:
			return Side.FRONT
		return Side.BACK
	if local.x > 0.0:
		return Side.RIGHT
	return Side.LEFT


## The way a hit must travel to land on `side`.
static func way_onto(side: int, yaw: float) -> Vector3:
	var turn: float = yaw - side * PI * 0.5
	return -Vector3.FORWARD.rotated(Vector3.UP, turn)


static func is_open(openings: int, direction: Vector3, yaw: float) -> bool:
	return openings != 0 and openings & (1 << side_of(direction, yaw)) != 0


## The open sides after a cut that left the enemy with `share` of its
## health.
static func open(openings: int, hit: HitInfo, direction: Vector3, yaw: float, share: float) -> int:
	if share < _FIRST_BELOW and openings == 0:
		openings = 1 << side_of(direction, yaw)
	if share < _SECOND_BELOW:
		for side in SIDE_COUNT:
			if openings & (1 << side):
				openings |= 1 << _opposite(side)
				break
	if hit.opens_both and share < _FIRST_BELOW:
		var side: int = side_of(direction, yaw)
		openings |= 1 << side | 1 << _opposite(side)
	if hit.finds_gap:
		openings = _open_one_more(openings, side_of(direction, yaw))
	return openings


## Opens `side`, or the next one round that still has armor.
static func _open_one_more(openings: int, side: int) -> int:
	for step in SIDE_COUNT:
		var bit: int = 1 << ((side + step) % SIDE_COUNT)
		if openings & bit == 0:
			return openings | bit
	return openings


static func _opposite(side: int) -> int:
	return (side + 2) % SIDE_COUNT
