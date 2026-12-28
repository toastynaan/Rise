class_name IslandDeal
extends RefCounted
## Deals the pieces of the Astral Sanctum over its islands. Used by the plan.
##
## Every island on the flanks gets one large piece and one small one, the hub
## near the arrival always a shrine. Which ones, and on which side of the
## island, comes from the seed.

const _FLANKS: Array[StringName] = [&"high_near", &"high_far", &"high_end", &"low_near", &"low_far", &"low_end"]
const _TURNS: int = 36
const _SCHOOLS: Array[int] = [Schools.School.FIRE, Schools.School.FROST, Schools.School.BLOOD, Schools.School.BLADE, Schools.School.FORCE]
## From where to where the rings throw the player.
const _RINGS: Array[Array] = [[&"prize", &"high_near"], [&"high_end", &"prize"], [&"low_end", &"hub"], [&"hub", &"high_far"]]
const _RING_ROOM: float = 3.6

## Where the launch rings go: from and to, as places.
var rings: Array[Array] = []

var _world: WorldFloor
var _chart: IslandChart


func _init(world: WorldFloor, chart: IslandChart) -> void:
	_world = world
	_chart = chart


func deal() -> void:
	var dice: RandomNumberGenerator = _world.dice
	var school: int = _SCHOOLS[dice.randi_range(0, _SCHOOLS.size() - 1)]
	var large: Array = _world.shuffled([LibraryPiece.new(), MirrorHallPiece.new(), StoneGardenPiece.new(), ObservatoryPiece.new(), PlanetariumPiece.new()])
	var for_hub: WorldPiece = large.pop_back()
	if dice.randf() < 0.6:
		for_hub = SkyStairPiece.new()
	large.append(AstralVaultPiece.new("Vault of the Lost Star"))
	large.append(AstralVaultPiece.new("%s Seal" % Schools.name_of(school), school))
	large = _world.shuffled(large)
	var small: Array = _world.shuffled([
		AstralTemplePiece.new("shrine", "Shrine of the Pole Star", Color(1.0, 0.82, 0.46)), AstralTemplePiece.new("shrine", "Shrine of the Evening", Color(1.0, 0.82, 0.46)),
		AstralTemplePiece.new("master_grave", "Grave of the Astronomer", Color(0.62, 0.80, 1.0)), AstralTemplePiece.new("forge", "Forge of the Fallen Star", Color(1.0, 0.56, 0.28)),
		AstralTemplePiece.new("school_altar", "Altar of Many Skies", Color(0.80, 0.62, 1.0)), ConstellationPiece.new()])
	_place(for_hub, _chart.isles[&"hub"])
	_place(AstralTemplePiece.new("shrine", "Shrine of the Dawn", Color(1.0, 0.82, 0.46)), _chart.isles[&"hub"])
	for n in _FLANKS.size():
		_place(large[n], _chart.isles[_FLANKS[n]])
		_place(small[n], _chart.isles[_FLANKS[n]])
	_place(ConstellationPiece.new(), _chart.isles[&"middle"])
	for row in _RINGS:
		_place_ring(_chart.isles[row[0]], _chart.isles[row[1]])


## Puts a piece where it is furthest from the ways over the island and touches
## no other. It looks to the middle of the island.
func _place(piece: WorldPiece, isle: IslandChart.Isle) -> void:
	var out: float = maxf(isle.radius * 0.93 - piece.radius, 0.0)
	var best: Vector2 = isle.at
	var best_score: float = -INF
	var start: float = _world.dice.randf() * TAU
	for n in _TURNS:
		var at: Vector2 = isle.at + Vector2.from_angle(start + TAU * n / _TURNS) * out
		var score: float = minf(_get_room(at, isle), piece.radius) + 4.0 * minf(_get_gap(at, piece.radius), 0.0)
		if score > best_score + 0.3:
			best_score = score
			best = at
	var inward: Vector2 = isle.at - best
	_world.stand(piece, best, atan2(-inward.x, -inward.y))


## A ring at the edge that looks to its goal, and open ground to land on.
func _place_ring(from: IslandChart.Isle, to: IslandChart.Isle) -> void:
	var way: float = (to.at - from.at).angle()
	var best: Vector2 = from.at
	var best_score: float = -INF
	for n in _TURNS:
		var angle: float = TAU * n / _TURNS
		var at: Vector2 = from.at + Vector2.from_angle(angle) * (from.radius * 0.93 - _RING_ROOM)
		var score: float = 3.0 * minf(_get_gap(at, _RING_ROOM), 0.0) + minf(_get_room(at, from), 5.0) - 4.0 * absf(angle_difference(angle, way))
		if score > best_score:
			best_score = score
			best = at
	var land: Vector2 = to.at
	var most: float = -INF
	for n in _TURNS:
		var at: Vector2 = to.at + Vector2.from_angle(TAU * n / _TURNS) * to.radius * 0.12 * (n % 5)
		if _get_gap(at, 2.0) > most:
			most = _get_gap(at, 2.0)
			land = at
	_world.claim(best, _RING_ROOM)
	rings.append([best, land])


## The distance to the nearest way that leaves the island.
func _get_room(at: Vector2, isle: IslandChart.Isle) -> float:
	var room: float = INF
	for way in isle.ways:
		room = minf(room, at.distance_to(Geometry2D.get_closest_point_to_segment(at, isle.at, isle.at + way * isle.radius * 1.2)))
	return room


## The distance to the nearest thing that is there. Below 0 they overlap.
func _get_gap(at: Vector2, radius: float) -> float:
	var gap: float = INF
	for taken in _world.claims:
		gap = minf(gap, at.distance_to(Vector2(taken.x, taken.y)) - taken.z - radius)
	return gap
