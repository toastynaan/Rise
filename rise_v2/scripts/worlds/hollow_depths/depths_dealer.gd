class_name DepthsDealer
extends RefCounted
## Finds a place for each piece on the terraces. It asks only for a level and
## for room, so any piece can be dealt. For each piece it tries many places and
## keeps the one that is most level and farthest from the pieces dealt before.
##
##   dealer.deal(MinePiece.new(), DepthsShape.LOW)

const _TRIES: int = 340
## A place may be this far from level. The piece levels the rest itself.
const _MOST_UNEVEN: float = 4.0
## Meters of distance that one meter of unevenness is worth.
const _UNEVEN_COST: float = 9.0

var _world: WorldFloor
var _cavern: DepthsShape
var _dealt: PackedVector2Array = PackedVector2Array()


func _init(world: WorldFloor, cavern: DepthsShape) -> void:
	_world = world
	_cavern = cavern


## Deals a piece onto one of the terraces. With `near` it goes as close to that
## place as it can. Returns where it stands, or Vector2.INF if there was no room.
func deal(piece: WorldPiece, level: float, near: Vector2 = Vector2.INF) -> Vector2:
	var best: Vector2 = _find(piece, level, near)
	if not best.is_finite():
		# Any terrace is better than none.
		best = _find(piece, DepthsShape.LOW + DepthsShape.MIDDLE - level, near)
	if not best.is_finite():
		print("  INFO  no room for ", piece.get_script().get_global_name())
		return best
	_world.stand(piece, best, _get_front(best))
	_dealt.append(best)
	return best


func _find(piece: WorldPiece, level: float, near: Vector2) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_score: float = -INF
	for attempt in _TRIES:
		var at: Vector2 = Vector2.from_angle(_world.dice.randf() * TAU) * sqrt(_world.dice.randf_range(0.15, 1.0)) * 114.0
		if absf(_world.shape.get_height(at) - level) > 1.2 or not _has_room(at, piece.radius):
			continue
		var score: float = _get_score(at, piece.radius, near)
		if score > best_score:
			best_score = score
			best = at
	return best


func _has_room(at: Vector2, radius: float) -> bool:
	return at.length() + radius < _cavern.get_wall(at.normalized()) - 1.0 and _world.is_free(at, radius * 0.94)


func _get_score(at: Vector2, radius: float, near: Vector2) -> float:
	var uneven: float = 0.0
	var height: float = _world.shape.get_height(at)
	for n in 8:
		uneven += absf(_world.shape.get_height(at + Vector2.from_angle(TAU * n / 8.0) * radius * 0.8) - height) / 8.0
	if uneven > _MOST_UNEVEN:
		return -INF
	var apart: float = 60.0
	for other in _dealt:
		apart = minf(apart, other.distance_to(at))
	if near.is_finite():
		apart = 60.0 - near.distance_to(at)
	return apart - uneven * _UNEVEN_COST


## The front looks to the lake, more or less, because that is where the player
## comes from and where the ground falls away.
func _get_front(at: Vector2) -> float:
	var way: Vector2 = -at.normalized()
	return -(way.angle() + PI * 0.5) + _world.dice.randf_range(-0.5, 0.5)
