class_name ForestDealer
extends RefCounted
## Deals the places of the forest over its spots. The same seed always gives
## the same forest.
##
## What makes every forest fair:
## - One shrine and one chest are close to the first path.
## - One shrine is on the other side of the river.
## - The Heart Tree is always across the river.
## - The first boulder is always beside the start of the first path.
## - Three parties bring a key, any key opens any gate, and the crypt has a
##   weak wall at its back. So the long chain can always be finished.

const SHRINES: Array[String] = ["Shrine1", "Shrine2", "Shrine3"]
const CHESTS: Array[String] = ["Chest1", "Chest2", "Chest3", "Chest4"]
const ROOM_CONTENTS: Array[String] = ["CryptGrave", "SchoolAltar", "RoomChest1", "RoomChest2"]
const ROOM_GATES: Array[String] = ["CryptDoor", "Thorns", "Boulder", "BloodSeal"]
const MOODS: int = 3
const BOULDERS: int = 10
const RUINS: int = 5
const ROCKS: int = 8
const STONES: int = 4
const _GLADES: int = 5
const _ENTRIES: int = 6
## Close to the first path: this far from the line it runs along.
const _NEAR_PATH: float = 34.0

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _plan: ForestPlan = ForestPlan.new()


static func deal(luck: int, spots: ForestSpots) -> ForestPlan:
	var dealer: ForestDealer = ForestDealer.new()
	dealer._dice.seed = luck
	dealer._deal_large(spots)
	dealer._deal_small(spots)
	dealer._plan.room_contents = dealer._shuffle(ROOM_CONTENTS)
	dealer._plan.room_gates = dealer._shuffle(ROOM_GATES)
	for n in dealer._shuffle_numbers(spots.entries.size()).slice(0, _ENTRIES):
		dealer._plan.entries.append(spots.entries[n])
	dealer._plan.boulders.append(spots.boulders[0])
	for n in dealer._shuffle_numbers(spots.boulders.size() - 1).slice(0, BOULDERS - 1):
		dealer._plan.boulders.append(spots.boulders[n + 1])
	for n in dealer._shuffle_numbers(spots.rocks.size()).slice(0, ROCKS + STONES):
		dealer._plan.rocks.append(spots.rocks[n])
		dealer._open(spots.rocks[n], spots.rock_width)
	dealer._deal_glades()
	dealer._plan.mood = dealer._dice.randi_range(0, MOODS - 1)
	return dealer._plan


## True for a spot south of the river that the first path runs close to.
static func is_near_first_path(spot: Vector3) -> bool:
	return absf(spot.x) < _NEAR_PATH and spot.z > RiverLine.get_middle(spot.x)


static func is_across(spot: Vector3) -> bool:
	return spot.z < RiverLine.get_middle(spot.x)


func _deal_large(spots: ForestSpots) -> void:
	var free: Array[Vector3] = _shuffle_spots(spots.large)
	_put("HeartTree", _take(free, is_across), spots.large_width)
	_put(SHRINES[0], _take(free, is_near_first_path), spots.large_width)
	_put(SHRINES[1], _take(free, is_across), spots.large_width)
	for place: String in [SHRINES[2], "OpenGrave", "Forge"]:
		_put(place, free.pop_back(), spots.large_width)
	# Ruins stand on what is left.
	for spot in free.slice(0, RUINS):
		_plan.ruins.append(spot)
		_open(spot, spots.large_width)


func _deal_small(spots: ForestSpots) -> void:
	var free: Array[Vector3] = _shuffle_spots(spots.small)
	_put(CHESTS[0], _take(free, is_near_first_path), spots.small_width)
	_put(CHESTS[1], _take(free, is_across), spots.small_width)
	for n in range(2, CHESTS.size()):
		_put(CHESTS[n], free.pop_back(), spots.small_width)


## They stay away from the hill of the arrival, which always looks the same.
func _deal_glades() -> void:
	for n in _GLADES:
		_plan.glades.append(Vector4(_dice.randf_range(-95.0, 95.0), 0.0, _dice.randf_range(-95.0, 65.0), _dice.randf_range(13.0, 21.0)))


func _put(place: String, spot: Vector3, width: float) -> void:
	_plan.places[place] = spot
	_open(spot, width)


func _open(spot: Vector3, width: float) -> void:
	_plan.open_spots.append(Vector4(spot.x, 0.0, spot.z, width))


## Takes the first spot that fits out of `free`.
func _take(free: Array[Vector3], fits: Callable) -> Vector3:
	for n in free.size():
		if fits.call(free[n]):
			return free.pop_at(n)
	return free.pop_back()


func _shuffle_spots(spots: PackedVector3Array) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for n in _shuffle_numbers(spots.size()):
		result.append(spots[n])
	return result


func _shuffle(names: Array[String]) -> Array[String]:
	var result: Array[String] = []
	for n in _shuffle_numbers(names.size()):
		result.append(names[n])
	return result


## The numbers from 0 to `count` - 1 in a random order. Array.shuffle() would
## not follow the seed.
func _shuffle_numbers(count: int) -> Array[int]:
	var numbers: Array[int] = []
	for n in count:
		numbers.insert(_dice.randi_range(0, n), n)
	return numbers
