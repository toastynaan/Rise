class_name ChunkFlight
extends Node
## Follows a wall chunk that Force has thrown. The chunk hits what it meets,
## bosses too, and breaks the first marked wall in its way.
##
## Made in code with ChunkFlight.hurl(). It lives on the chunk.

const _REACH: float = 1.3
const _HIT_RADIUS: float = 1.7
const _MAX_HITS: int = 3
const _HIT_GAP: float = 0.15
const _MAX_AGE: float = 1.6
const _WALL_REACH: float = 1.3
const _WALL_FORCE: float = 22.0
## Slower than this the chunk has come to rest, in m/s.
const _MIN_SPEED: float = 7.0

var _hit: HitInfo
var _chunk: WallChunk
var _age: float = 0.0
var _wait: float = 0.0
var _hits_left: int = _MAX_HITS


## Throws `chunk` at `velocity`. `hit` is what it does to those it meets.
static func hurl(chunk: WallChunk, velocity: Vector3, hit: HitInfo) -> void:
	for child in chunk.get_children():
		if child is ChunkFlight:
			child.queue_free()
	chunk.freeze = false
	chunk.gravity_scale = 1.0
	chunk.lifetime += 1.5
	chunk.linear_velocity = velocity
	var flight: ChunkFlight = ChunkFlight.new()
	flight._chunk = chunk
	flight._hit = hit
	chunk.add_child(flight)


## The loose chunks within `reach` of `center`, nearest first.
static func find_loose(node: Node, center: Vector3, reach: float) -> Array[WallChunk]:
	var found: Array[WallChunk] = []
	for member in node.get_tree().get_nodes_in_group(WallChunk.GROUP):
		var chunk: WallChunk = member as WallChunk
		if chunk != null and not chunk.freeze and chunk.global_position.distance_to(center) <= reach:
			found.append(chunk)
	found.sort_custom(func(a: WallChunk, b: WallChunk) -> bool:
		return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	return found


func _physics_process(delta: float) -> void:
	_age += delta
	_wait -= delta
	var place: Vector3 = _chunk.global_position
	if Destruction.blast(get_tree(), place, _WALL_REACH, _WALL_FORCE) > 0:
		queue_free()
		return
	if _wait <= 0.0 and Targeting.found(Targeting.nearest_touching(self, place, _REACH)):
		_wait = _HIT_GAP
		_hits_left -= 1
		Hits.circle(self, place, _HIT_RADIUS, _hit)
		ForceFx.burst(self, place, _HIT_RADIUS)
		Sfx.play(&"impact")
	if _hits_left <= 0 or _age > _MAX_AGE or (_age > 0.2 and _chunk.linear_velocity.length() < _MIN_SPEED):
		queue_free()
