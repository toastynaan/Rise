class_name DepthsShape
extends RefCounted
## The big shape of the cavern, as numbers: how high the land is at a place, and
## where the wall of the cave stands. It is the same in every run, but every
## edge runs differently with the seed.
##
## In the middle lies a lake. Around it the land rises in terraces, like a
## theatre: to LOW, to MIDDLE, and in the south to HIGH, where the player
## comes in. In the north it only rises to LOW, and there the bronze doors are.

const BASIN: float = 1.0
const LOW: float = 6.9
const MIDDLE: float = 13.2
const HIGH: float = 19.4

## Half of the cliffs' width, in meters. Narrow, so that they are steep.
const _CLIFF: float = 1.1
## How far from the middle the terraces begin.
const _LOW_FROM: float = 46.0
const _MIDDLE_FROM: float = 74.0
const _LEDGE_AT: Vector2 = Vector2(0.0, 108.0)
const _LEDGE_HALF: Vector2 = Vector2(37.0, 23.0)
const _WALL: float = 111.0

var _edges: FastNoiseLite = FastNoiseLite.new()
var _waves: FastNoiseLite = FastNoiseLite.new()


func _init(luck: int) -> void:
	_edges.seed = luck
	_edges.frequency = 1.0 / 34.0
	_edges.fractal_octaves = 2
	_waves.seed = luck + 7
	_waves.frequency = 1.0 / 22.0
	_waves.fractal_octaves = 1


func get_height(at: Vector2) -> float:
	var wobble: float = _edges.get_noise_2dv(at) * 8.0
	var away: float = Vector2(at.x * 0.92, at.y).length() + wobble
	var north: float = smoothstep(0.34, 0.60, -at.y / maxf(at.length(), 1.0))
	var height: float = BASIN
	height += (LOW - BASIN) * _rise(away - _LOW_FROM)
	height += (MIDDLE - LOW) * _rise(away - _MIDDLE_FROM - north * 90.0)
	var out: Vector2 = ((at - _LEDGE_AT).abs() - _LEDGE_HALF).max(Vector2.ZERO)
	height += (HIGH - MIDDLE) * (1.0 - _rise(out.length() - 2.5 + wobble * 0.4))
	return height + 0.45 * _waves.get_noise_2dv(at)


func is_lake(at: Vector2) -> bool:
	return Vector2(at.x / 32.0, at.y / 21.0).length() + _edges.get_noise_2dv(at * 1.7) * 0.22 < 1.0


## How far from the middle the wall of the cave stands in a direction.
func get_wall(way: Vector2) -> float:
	var round_off: float = pow(pow(absf(way.x) / _WALL, 3.0) + pow(absf(way.y) / _WALL, 3.0), -1.0 / 3.0)
	var rough: float = round_off - 3.0 - 5.0 * absf(_edges.get_noise_2dv(way * 90.0))
	# Straight behind the stair and around the doors.
	return lerpf(rough, 112.0 / maxf(absf(way.y), 0.5), smoothstep(0.955, 0.985, absf(way.y)))


func is_outside(at: Vector2) -> bool:
	return at.length() > get_wall(at.normalized())


func _rise(past: float) -> float:
	return smoothstep(-_CLIFF, _CLIFF, past)
