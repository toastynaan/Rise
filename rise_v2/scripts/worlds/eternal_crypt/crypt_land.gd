class_name CryptLand
extends RefCounted
## The ground of the Eternal Crypt: a high plateau in the south, a monumental
## stair, the processional avenue that falls in terraces to the court of the
## vault door, a canal of souls across the middle with an island, and two
## roads that leave the plateau at its flanks.
##
## Nothing but the canal may lie below LOWEST, or the player would drown on dry
## land: the canal's surface is one height for the whole world.
##
## `side` is 1 or -1: the flank with the broken causeway, the hard slide line.
## The other flank has the wide ramp that everyone can walk. EternalCrypt calls
## shape_land() before the pieces and shape_cliffs() after them.

const LOWEST: float = 2.3
## The surface of the canal.
const SOULS: float = 1.6
const PLATEAU: float = 17.0
const PLATEAU_EDGE: float = 81.0
const PLATEAU_HALF: float = 24.0
const STAIR_FOOT: float = 47.0
const STAIR_HALF: float = 11.0
const CANAL_Z: float = -10.5
const ISLAND: float = 9.0
const MOAT: float = 15.0
const AVENUE_HALF: float = 13.0
const TREASURY: Vector2 = Vector2(97.0, 57.0)
const TREASURY_RADIUS: float = 10.0
const TREASURY_HEIGHT: float = 5.4
## The pool of souls under the last jump, from end to end on the +x flank. It
## keeps everyone out who comes on foot.
const POOL: Array[Vector2] = [Vector2(83.4, 60.9), Vector2(88.1, 68.0), Vector2(96.0, 71.1)]
const POOL_HALF: float = 2.2
const CAUSEWAY_HALF: float = 3.2
const RAMP_HALF: float = 5.0
const COURT_Z: float = -76.0
const COURT_HEIGHT: float = 2.4
## The causeway from the plateau to the treasury, on the +x flank. The gaps
## come after the lips: 5, 9 and 6 m. The last one has no lip: it takes the speed of the slope.
const CAUSEWAY: Array[Vector3] = [
	Vector3(23.0, 17.0, 96.0), Vector3(36.6, 13.6, 92.7), Vector3(39.5, 13.8, 92.0),
	Vector3(44.4, 13.0, 90.8), Vector3(56.0, 10.8, 88.0), Vector3(58.9, 11.0, 87.2),
	Vector3(67.6, 10.3, 85.1), Vector3(75.0, 8.8, 81.5), Vector3(81.5, 7.3, 75.2), Vector3(86.0, 6.1, 70.4),
	Vector3(91.0, 5.4, 65.0)]
const _GAPS_AFTER: Array[int] = [2, 5, 9]
## The wide ramp on the other flank, as if it were on the +x flank too.
const RAMP: Array[Vector3] = [
	Vector3(23.0, 17.0, 96.0), Vector3(38.0, 11.6, 89.0), Vector3(42.0, 11.8, 86.0), Vector3(50.0, 7.8, 74.0), Vector3(50.0, 4.3, 56.0), Vector3(50.0, 4.2, 44.0)]
const _CANAL_HALF: float = 1.6

var side: float = 1.0


func shape_land(shape: WorldShape, dice: RandomNumberGenerator) -> void:
	var steps: FastNoiseLite = FastNoiseLite.new()
	steps.seed = dice.randi()
	steps.noise_type = FastNoiseLite.TYPE_CELLULAR
	steps.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	steps.cellular_distance_function = FastNoiseLite.DISTANCE_MANHATTAN
	steps.frequency = 0.022
	shape.fill(func(at: Vector2) -> float:
		var out: float = smoothstep(AVENUE_HALF + 2.0, AVENUE_HALF + 9.0, absf(at.x))
		var flank: float = _get_flank(at.y) + steps.get_noise_2d(at.x, at.y) * 0.9
		return maxf(lerpf(get_avenue_height(at.y), flank, out), LOWEST))
	shape.smooth(5)
	shape.limit_grade(0.5)
	shape.dig_line(PackedVector2Array([Vector2(-125.0, CANAL_Z), Vector2(125.0, CANAL_Z)]), _CANAL_HALF)
	shape.dig_disc(Vector2(0.0, CANAL_Z), MOAT)
	shape.fill_disc(Vector2(0.0, CANAL_Z), ISLAND)
	shape.fill_line(Vector2(0.0, 14.0), Vector2(0.0, -36.0), 4.6)
	shape.dig_line(get_pool(), POOL_HALF)


## Bridges over the canal, besides the avenue.
func add_bridge(shape: WorldShape, x: float, half_width: float) -> void:
	shape.fill_line(Vector2(x, CANAL_Z + 5.0), Vector2(x, CANAL_Z - 5.0), half_width)


## What is too steep to walk on. Comes last, so nothing smooths it away.
func shape_cliffs(shape: WorldShape) -> void:
	shape.level_box(Vector2(0.0, 101.0), Vector2(PLATEAU_HALF * 2.0, 40.0), 1.4, PLATEAU)
	shape.ramp(Vector3(0.0, PLATEAU, PLATEAU_EDGE), Vector3(0.0, get_avenue_height(STAIR_FOOT), STAIR_FOOT), STAIR_HALF, 1.4)
	for n in RAMP.size() - 1:
		shape.ramp(to_side(RAMP[n], -side), to_side(RAMP[n + 1], -side), RAMP_HALF, 5.0)
	for part in get_causeway_parts():
		shape.ramp(part[0], part[1], CAUSEWAY_HALF + 1.2, 1.4)
	shape.level(get_treasury(), TREASURY_RADIUS + 1.0, 1.4, TREASURY_HEIGHT)
	var gate: Vector2 = get_treasury_foot()
	shape.ramp(Vector3(get_treasury().x - side * 7.0, TREASURY_HEIGHT, get_treasury().y - 8.0), Vector3(gate.x, get_flank_height(gate), gate.y), 3.2, 1.4)


## The parts of the causeway between its gaps, each as two places.
func get_causeway_parts() -> Array[Array]:
	var parts: Array[Array] = []
	for n in CAUSEWAY.size() - 1:
		if n not in _GAPS_AFTER:
			parts.append([to_side(CAUSEWAY[n], side), to_side(CAUSEWAY[n + 1], side)])
	return parts


## True where the causeway ends in the air.
func is_broken_end(place: Vector3) -> bool:
	var n: int = CAUSEWAY.find(to_side(place, side))
	return n in _GAPS_AFTER or n - 1 in _GAPS_AFTER


func get_treasury() -> Vector2:
	return Vector2(TREASURY.x * side, TREASURY.y)


func get_pool() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for point in POOL:
		points.append(Vector2(point.x * side, point.y))
	return points


## Where the ramp up to the treasury begins, behind its gate.
func get_treasury_foot() -> Vector2:
	return get_treasury() + Vector2(-side * 14.0, -18.0)


func get_flank_height(at: Vector2) -> float:
	return _get_flank(at.y)


func get_avenue_height(z: float) -> float:
	var upper: float = lerpf(3.8, 7.2, smoothstep(5.0, 21.0, z))
	return lerpf(COURT_HEIGHT, upper, smoothstep(-46.0, -31.0, z))


func to_side(place: Vector3, flank: float) -> Vector3:
	return Vector3(place.x * flank, place.y, place.z)


func _get_flank(z: float) -> float:
	var south: float = lerpf(3.8, 4.3, smoothstep(0.0, 40.0, z))
	return lerpf(3.0, south, smoothstep(-60.0, -24.0, z))
