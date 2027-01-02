class_name BloodCrystal
extends RefCounted
## The shapes of blood that has gone hard: the head of a spear, spikes and
## splinters. Every face is flat, and every face knows how far its sharp edges are,
## so that crystal.gdshader can light them.
##
##   visual.mesh = BloodCrystal.get_spear_head()     points along -Z, 1.5 m long
##   batch.mesh = BloodCrystal.get_spike(2)          stands along +Y, 1 m high
##   batch.mesh = BloodCrystal.get_splinter()        along Y, 1 m long
##
## What a vertex carries: COLOR.rgb meters to the three edges of its face (1 for an
## edge that does not count), UV meters along and across, UV2.x a number for the
## face. Each shape is built once.

const SPIKE_KINDS: int = 4
const _SPIKE_SIDES: int = 5

static var _head: ArrayMesh
static var _splinter: ArrayMesh
static var _spikes: Array[ArrayMesh] = []


## A long point with four fins that sweep back into barbs, on a thin neck. It looks
## the same from behind, where the camera is.
static func get_spear_head() -> ArrayMesh:
	if _head == null:
		# For each place along it: z of the fins, how far they reach, z of the
		# valleys between them, how deep those are.
		const STATIONS: Array[Vector4] = [
			Vector4(-0.95, 0.0, -0.95, 0.0), Vector4(-0.5, 0.105, -0.5, 0.05), Vector4(-0.08, 0.2, -0.1, 0.075),
			Vector4(0.34, 0.31, 0.06, 0.07), Vector4(0.2, 0.1, 0.16, 0.05), Vector4(0.42, 0.13, 0.26, 0.04), Vector4(0.34, 0.035, 0.36, 0.03), Vector4(0.55, 0.0, 0.55, 0.0)]
		var rings: Array[PackedVector3Array] = []
		for station in STATIONS:
			var ring: PackedVector3Array = PackedVector3Array()
			for corner in 8:
				var out: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, TAU * corner / 8.0)
				var is_fin: bool = corner % 2 == 0
				ring.append(out * (station.y if is_fin else station.w) + Vector3.BACK * (station.x if is_fin else station.z))
			rings.append(ring)
		_head = _build(rings, 5)
	return _head


## One of SPIKE_KINDS crooked spikes, thick at its foot.
static func get_spike(kind: int) -> ArrayMesh:
	if _spikes.is_empty():
		for n in SPIKE_KINDS:
			_spikes.append(_build_spike(n))
	return _spikes[kind % SPIKE_KINDS]


static func get_splinter() -> ArrayMesh:
	if _splinter == null:
		var rings: Array[PackedVector3Array] = []
		for station: Vector2 in [Vector2(-0.5, 0.0), Vector2(0.12, 0.13), Vector2(0.5, 0.0)]:
			var ring: PackedVector3Array = PackedVector3Array()
			for corner in 3:
				ring.append(Vector3.RIGHT.rotated(Vector3.UP, TAU * corner / 3.0) * station.y * (1.0 + 0.5 * corner) + Vector3.UP * station.x)
			rings.append(ring)
		_splinter = _build(rings, 3)
	return _splinter


static func _build_spike(kind: int) -> ArrayMesh:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 40 + kind
	var rings: Array[PackedVector3Array] = []
	var lean: Vector3 = Vector3(dice.randf_range(-0.16, 0.16), 0.0, dice.randf_range(-0.16, 0.16))
	for station: Vector2 in [Vector2(0.0, 0.135), Vector2(0.2, 0.1), Vector2(0.5, 0.085), Vector2(0.78, 0.045), Vector2(1.0, 0.0)]:
		var ring: PackedVector3Array = PackedVector3Array()
		for corner in _SPIKE_SIDES:
			var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * corner / _SPIKE_SIDES + station.x * 0.5)
			var high: float = station.x + (dice.randf_range(-0.06, 0.06) if station.y > 0.0 and station.x > 0.0 else 0.0)
			ring.append(out * station.y * dice.randf_range(0.7, 1.35) + Vector3.UP * high + lean * station.x * station.x)
		rings.append(ring)
	return _build(rings, 3)


## Joins rings of corners into flat faces. An edge along the shape is lit. An edge
## around it only from ring `plain` on, where a shape has its barbs.
static func _build(rings: Array[PackedVector3Array], plain: int) -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = rings[0].size()
	for n in rings.size() - 1:
		for corner in sides:
			var next: int = (corner + 1) % sides
			var facet: float = fposmod(sin((n * 17.0 + corner) * 12.9898) * 43758.5, 1.0)
			var a: Vector3 = rings[n][corner]
			var b: Vector3 = rings[n][next]
			var c: Vector3 = rings[n + 1][next]
			var d: Vector3 = rings[n + 1][corner]
			_add_face(tool, a, b, c, Vector3i(1, 0, int(n >= plain)), facet, corner)
			_add_face(tool, a, c, d, Vector3i(int(n + 1 >= plain), 1, 0), fposmod(facet + 0.13, 1.0), corner)
	return tool.commit()


## `lit` says which edges are sharp: the one across from a, from b and from c.
static func _add_face(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, lit: Vector3i, facet: float, side: int) -> void:
	var doubled: float = (b - a).cross(c - a).length()
	if doubled < 0.000001:
		return
	var heights: Vector3 = Vector3(doubled / b.distance_to(c), doubled / c.distance_to(a), doubled / a.distance_to(b))
	var normal: Vector3 = (c - a).cross(b - a).normalized()
	var corners: Array[Vector3] = [a, b, c]
	for n in 3:
		var away: Vector3 = Vector3.ONE
		for edge in 3:
			if lit[edge] == 1:
				away[edge] = minf(heights[edge], 1.0) if edge == n else 0.0
		tool.set_color(Color(away.x, away.y, away.z))
		tool.set_normal(normal)
		tool.set_uv(Vector2(corners[n].y + corners[n].z, side * 0.1 + corners[n].x))
		tool.set_uv2(Vector2(facet, 0.0))
		tool.add_vertex(corners[n])
