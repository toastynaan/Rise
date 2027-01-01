class_name BloodCurrent
extends RefCounted
## The ways a current can take through the spilled blood that hangs
## together around one place. Gaps of one dry cell do not stop it.
##
##   var current: BloodCurrent = BloodCurrent.spread(self, place)
##       null if there is no blood within a step of the place
##   current.places              every wet cell it reaches, nearest first
##   current.get_way(n)          the cells from the start to number n
##   BloodCurrent.find_next(self, place, skip)
##       the nearest enemy along the blood, however far, as [foe, way].
##       Empty if there is none
##   BloodCurrent.show_way(self, way)       lightning along the floor

const TINT: Color = Color(1.0, 0.55, 0.42)
const _FIRST_STEP: float = 1.3
const _LIFT: Vector3 = Vector3(0.0, 0.16, 0.0)
const _LEDGE: float = 0.7
const _MOST_DRAWN: int = 7
const _STEPS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1),
	Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2),
]

var places: PackedVector3Array = PackedVector3Array()
var _parents: PackedInt32Array = PackedInt32Array()


static func spread(source: Node, from: Vector3, reach: float = INF) -> BloodCurrent:
	return _walk(source, from, reach, {}, [])


static func find_next(source: Node, from: Vector3, skip: Dictionary) -> Array:
	var horde: HordeSim = HordeSim.find(source)
	var blood: SpilledBlood = SpilledBlood.of(source)
	var standing: Dictionary = {}
	for index in horde.get_count():
		if horde.agents.healths[index] > 0.0 and not skip.has(horde.agents.serials[index]) and blood.is_wet(horde.agents.positions[index]):
			standing[_cell_of(horde.agents.positions[index])] = Foe.from_swarm(horde, index)
	for enemy in Hits.get_big_enemies(source):
		if not skip.has(-enemy.get_instance_id()) and blood.is_wet(enemy.global_position):
			standing[_cell_of(enemy.global_position)] = Foe.from_boss(enemy)
	if standing.is_empty():
		return []
	var found: Array = []
	var current: BloodCurrent = _walk(source, from, INF, standing, found)
	if found.is_empty():
		return []
	return [found[0], current.get_way(current.places.size() - 1)]


func get_way(n: int) -> PackedVector3Array:
	var way: PackedVector3Array = PackedVector3Array()
	while n != -1:
		way.append(places[n])
		n = _parents[n]
	way.reverse()
	return way


static func show_way(source: Node, way: PackedVector3Array, width: float = 0.3, seconds: float = 0.25) -> void:
	var step: int = maxi(ceili(float(way.size()) / _MOST_DRAWN), 1)
	var last: int = 0
	while last < way.size() - 1:
		var next: int = mini(last + step, way.size() - 1)
		LightningBolts.draw(source, way[last] + _LIFT, way[next] + _LIFT, width, seconds, 0.3, TINT)
		last = next


## Goes over the wet cells from the nearest to the farthest. Stops at the
## first one in `goals`, and puts its value in `found`.
static func _walk(source: Node, from: Vector3, reach: float, goals: Dictionary, found: Array) -> BloodCurrent:
	var blood: SpilledBlood = SpilledBlood.of(source)
	var nav: NavGrid = HordeSim.find(source).nav
	var start: Vector3 = Vector3.INF
	for place in blood.get_places(from, _FIRST_STEP):
		if place.distance_squared_to(from) < start.distance_squared_to(from):
			start = place
	if start == Vector3.INF:
		return null
	var current: BloodCurrent = BloodCurrent.new()
	var seen: Dictionary = {_cell_of(start): true}
	current.places.append(start)
	current._parents.append(-1)
	var n: int = 0
	while n < current.places.size():
		var place: Vector3 = current.places[n]
		var cell: Vector2i = _cell_of(place)
		if goals.has(cell):
			found.append(goals[cell])
			# The goal must be the last one for get_way().
			current.places.append(place)
			current._parents.append(current._parents[n])
			return current
		for step in _STEPS:
			var next: Vector3 = place + Vector3(step.x, 0.0, step.y) * SpilledBlood.CELL
			if not seen.has(cell + step) and blood.is_wet(next) and next.distance_to(from) <= reach:
				# Blood does not run up a ledge.
				next.y = nav.height_at(next)
				if absf(next.y - place.y) > _LEDGE:
					continue
				seen[cell + step] = true
				current.places.append(next)
				current._parents.append(n)
		n += 1
	return current


static func _cell_of(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / SpilledBlood.CELL), floori(place.z / SpilledBlood.CELL))
