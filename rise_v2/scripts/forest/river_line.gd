class_name RiverLine
extends RefCounted
## Where the river runs. The same line is in shaders/river_line.gdshaderinc
## for the ground and the grass. Change both together.

const HALF_WIDTH: float = 5.2
const DEPTH: float = 3.0
const SURFACE: float = -0.55
## How wide the sloping bank is, inside HALF_WIDTH.
const BANK: float = 1.3


## The z of the middle of the river at `x`.
static func get_middle(x: float) -> float:
	return 6.0 + 8.0 * sin(x / 34.0)


## How far a place is from the middle of the river, along z.
static func get_gap(place: Vector3) -> float:
	return absf(place.z - get_middle(place.x))


static func is_in(place: Vector3, margin: float = 0.0) -> bool:
	return get_gap(place) < HALF_WIDTH + margin


## The height of the ground: 0 on land, -DEPTH in the bed.
static func get_height(place: Vector3) -> float:
	var share: float = clampf((HALF_WIDTH - get_gap(place)) / BANK, 0.0, 1.0)
	return -DEPTH * share
