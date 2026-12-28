class_name AstralGround
extends WorldGround
## The islands of the Astral Sanctum: a smooth outline, a broken rim of marble
## that shows where the land ends, and rock below that tapers into the depth.
##
## WorldFloor makes the node "Ground". AstralSanctum.set_ground() gives it this
## script and the chart. Bridges are solid ground too, but they are not drawn
## here: see SkyBridges.

const _SMOOTHINGS: int = 3
## Rows of rock below the rim: how deep, and how far toward the middle, for an
## island of 20 m.
const _ROWS: Array[Vector2] = [
	Vector2(1.3, -0.03), Vector2(4.5, 0.05), Vector2(8.0, 0.20), Vector2(12.5, 0.33), Vector2(18.0, 0.60), Vector2(25.0, 0.80), Vector2(33.0, 1.0)]
const _RIM_WIDTH: float = 0.75
const _RIM_HEIGHT: float = 0.16

var chart: IslandChart
var rim_material: Material
var floor_material: ShaderMaterial

## 1 for the points of the grid on an island.
var _on_isle: PackedByteArray = PackedByteArray()
## Where the points of the outline are drawn, by their number.
var _outline: Dictionary[int, Vector2] = {}
## The edges of the outline: two points of the grid each.
var _edges: Array[Vector2i] = []


func _ready() -> void:
	_on_isle.resize(shape.pits.size())
	for n in _on_isle.size():
		if shape.pits[n] == 0 and chart.is_isle(shape.get_place(n)):
			_on_isle[n] = 1
	_find_edges()
	_smooth_outline()
	floor_material.set_shader_parameter("paths", shape.make_map())
	super()
	_add_rim()


## Only what lies on an island is drawn as land.
func _is_land(x: int, z: int) -> bool:
	if x < 0 or z < 0 or x >= _POINTS - 1 or z >= _POINTS - 1:
		return false
	var n: int = z * _POINTS + x
	return _on_isle[n] + _on_isle[n + 1] + _on_isle[n + _POINTS] + _on_isle[n + _POINTS + 1] == 4


func _get_point(x: int, z: int) -> Vector3:
	var n: int = z * _POINTS + x
	if not _outline.has(n):
		return super(x, z)
	var place: Vector2 = _outline[n]
	return Vector3(place.x, shape.get_height(place), place.y)


## Drawn with this world's own floor of moss and marble.
func _add_piece(from_x: int, from_z: int, _material: Material) -> void:
	super(from_x, from_z, floor_material)


func _find_edges() -> void:
	for z in range(1, _POINTS - 2):
		for x in range(1, _POINTS - 2):
			if not _is_land(x, z):
				continue
			var n: int = z * _POINTS + x
			if not _is_land(x + 1, z):
				_edges.append(Vector2i(n + 1, n + _POINTS + 1))
			if not _is_land(x - 1, z):
				_edges.append(Vector2i(n + _POINTS, n))
			if not _is_land(x, z + 1):
				_edges.append(Vector2i(n + _POINTS + 1, n + _POINTS))
			if not _is_land(x, z - 1):
				_edges.append(Vector2i(n, n + 1))


## Moves every point of the outline toward its two neighbours, so that the
## stairs of the grid are gone.
func _smooth_outline() -> void:
	for edge in _edges:
		_outline[edge.x] = shape.get_place(edge.x)
	for pass_number in _SMOOTHINGS:
		var sums: Dictionary[int, Vector3] = {}
		for edge in _edges:
			for pair: Vector2i in [edge, Vector2i(edge.y, edge.x)]:
				var other: Vector2 = _outline[pair.y]
				sums[pair.x] = sums.get(pair.x, Vector3.ZERO) + Vector3(other.x, other.y, 1.0)
		for n in sums:
			_outline[n] = _outline[n].lerp(Vector2(sums[n].x, sums[n].y) / sums[n].z, 0.5)


## Rock from the rim down to a point under the middle of each island.
func _add_sides() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for edge in _edges:
		var a: Vector3 = _get_edge_point(edge.x)
		var b: Vector3 = _get_edge_point(edge.y)
		var isle: IslandChart.Isle = chart.find_isle(Vector2(a.x + b.x, a.z + b.z) * 0.5)
		var high_a: Vector3 = a
		var high_b: Vector3 = b
		for row in _ROWS:
			var low_a: Vector3 = _get_rock_point(a, isle, row)
			var low_b: Vector3 = _get_rock_point(b, isle, row)
			for point: Vector3 in [high_a, low_a, high_b, high_b, low_a, low_b]:
				tool.add_vertex(point)
			high_a = low_a
			high_b = low_b
	tool.generate_normals()
	_add_mesh(tool.commit(), side_material)


func _get_edge_point(n: int) -> Vector3:
	@warning_ignore("integer_division")
	return _get_point(n % _POINTS, n / _POINTS)


## Both sides that share a point get the same one, because it only depends on
## the point above it. Points close together share a buttress.
func _get_rock_point(top: Vector3, isle: IslandChart.Isle, row: Vector2) -> Vector3:
	var out: Vector2 = Vector2(top.x, top.z) - isle.at
	var angle: float = out.angle()
	var ragged: float = sin(angle * 7.0 + isle.luck.x + row.x * 0.31) * 0.6 + sin(angle * 13.0 + isle.luck.y - row.x * 0.5) * 0.4
	var inward: float = clampf(row.y - ragged * 0.09 * minf(row.x / 6.0, 1.0), -0.06, 1.0)
	if row.y >= 1.0:
		inward = 1.0
	var place: Vector2 = isle.at + out * (1.0 - inward)
	var deep: float = row.x * isle.radius / 20.0 * (1.0 + 0.22 * ragged * float(row.y < 1.0))
	return Vector3(place.x, lerpf(top.y, isle.height, minf(row.x / 8.0, 1.0)) - deep, place.y)


## A kerb of pale stone along the edge. Parts of it have fallen, and it is open
## where a bridge begins.
func _add_rim() -> void:
	var outs: Dictionary[int, Vector2] = {}
	for edge in _edges:
		var way: Vector2 = _outline[edge.y] - _outline[edge.x]
		for n: int in [edge.x, edge.y]:
			outs[n] = outs.get(n, Vector2.ZERO) + Vector2(way.y, -way.x)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for edge in _edges:
		var middle: Vector2 = (_outline[edge.x] + _outline[edge.y]) * 0.5
		if sin(middle.x * 0.71 + middle.y * 0.37) + sin(middle.y * 1.13 - middle.x * 0.29) > 1.05 or _has_bridge(middle):
			continue
		_add_kerb(tool, _outline[edge.x], _outline[edge.y], outs[edge.x].normalized(), outs[edge.y].normalized())
	tool.generate_normals()
	_add_mesh(tool.commit(), rim_material)


func _has_bridge(place: Vector2) -> bool:
	for bridge in chart.bridges:
		if bridge.is_on(place, 0.4):
			return true
	return false


func _add_kerb(tool: SurfaceTool, a: Vector2, b: Vector2, out_a: Vector2, out_b: Vector2) -> void:
	var rows_a: Array[Vector3] = _get_kerb_rows(a, out_a)
	var rows_b: Array[Vector3] = _get_kerb_rows(b, out_b)
	for n in rows_a.size() - 1:
		for point: Vector3 in [rows_a[n], rows_a[n + 1], rows_b[n], rows_b[n], rows_a[n + 1], rows_b[n + 1]]:
			tool.add_vertex(point)


func _get_kerb_rows(at: Vector2, out: Vector2) -> Array[Vector3]:
	var inner: Vector2 = at - out * _RIM_WIDTH
	var outer: Vector2 = at + out * 0.22
	var low: float = shape.get_height(inner)
	var high: float = shape.get_height(at) + _RIM_HEIGHT
	return [Vector3(inner.x, low - 0.1, inner.y), Vector3(inner.x, low + _RIM_HEIGHT, inner.y), Vector3(outer.x, high, outer.y), Vector3(outer.x, high - 0.75, outer.y)]
