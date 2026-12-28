class_name SkyBridges
extends Node3D
## What the ways between the islands look like: sheets of dark glass with stars
## in them, or slabs of marble with the sky between.
##
## Only for the eye. The ground under them is part of the land, so the swarm
## walks on it like on any other: see IslandChart. Made by AstralSanctum.

const _STEP: float = 1.25
## How far a bridge reaches onto the islands at its ends.
const _OVERLAP: float = 1.3
const _ABOVE: float = 0.035
const _SLAB: float = 1.75

var chart: IslandChart
var shape: WorldShape
var marble: Material
var gold: Material

var _glass: SurfaceTool = SurfaceTool.new()
var _slabs: Array[Transform3D] = []
var _trims: Array[Transform3D] = []
var _beams: Array[Transform3D] = []


func _ready() -> void:
	_glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	for bridge in chart.bridges:
		for part in bridge.points.size() - 1:
			_add_part(bridge, IslandChart.flat(bridge.points[part]), IslandChart.flat(bridge.points[part + 1]), part > 0)
	var sheet: MeshInstance3D = MeshInstance3D.new()
	sheet.mesh = _glass.commit()
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://shaders/astral_glass.gdshader")
	sheet.material_override = look
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	_add_batch(WorldMason.get_box(Vector3.ONE), marble, _slabs)
	_add_batch(WorldMason.get_box(Vector3.ONE), gold, _trims)
	_add_batch(WorldMason.get_box(Vector3.ONE), marble, _beams)


func _add_part(bridge: IslandChart.Bridge, from: Vector2, to: Vector2, has_bend: bool) -> void:
	var length: float = from.distance_to(to)
	var way: Vector2 = (to - from) / length
	var step: float = _STEP
	if bridge.look == IslandChart.Look.STAIRS:
		step = _SLAB
	var count: int = maxi(ceili(length / step), 1)
	for n in count:
		var near: float = length * n / count
		var far: float = length * (n + 1) / count
		var middle: Vector2 = from + way * (near + far) * 0.5
		if chart.get_depth(middle) > _OVERLAP or bridge.is_gap(middle):
			continue
		if bridge.look == IslandChart.Look.STAIRS:
			_add_slab(middle, way, bridge.half_width, length / count, n)
			continue
		var start: Vector2 = from + way * near
		# The corners of a bend are closed by laying both parts over each other.
		if has_bend and n == 0:
			start -= way * bridge.half_width * 0.4
		_add_sheet(start, from + way * far, way.orthogonal(), bridge.half_width, near, far)
		if n % 5 == 2:
			_add_beam(middle, way, bridge.half_width)


func _add_sheet(a: Vector2, b: Vector2, aside: Vector2, half_width: float, near: float, far: float) -> void:
	var corners: Array[Array] = [[a, -1.0, near], [a, 1.0, near], [b, 1.0, far], [a, -1.0, near], [b, 1.0, far], [b, -1.0, far]]
	for corner in corners:
		var place: Vector2 = corner[0] + aside * corner[1] * half_width
		_glass.set_normal(Vector3.UP)
		_glass.set_uv(Vector2(corner[1], corner[2]))
		_glass.set_uv2(Vector2(half_width, 0.0))
		_glass.add_vertex(Vector3(place.x, shape.get_height(corner[0]) + _ABOVE, place.y))


## A slab that lies as steep as the way. Every one is a little off.
func _add_slab(at: Vector2, way: Vector2, half_width: float, length: float, number: int) -> void:
	var turn: Basis = _get_basis(at, way)
	var own: float = sin(number * 2.4 + at.x) * 0.5 + 0.5
	var lean: Basis = turn * Basis(Vector3.UP, (own - 0.5) * 0.09)
	var place: Vector3 = Vector3(at.x, shape.get_height(at), at.y)
	var width: float = half_width * (1.96 + 0.16 * own)
	_slabs.append(Transform3D(lean * Basis.from_scale(Vector3(width, 0.55, length * 0.86)), place + turn.y * (_ABOVE - 0.275)))
	for side: float in [-1.0, 1.0]:
		_trims.append(Transform3D(lean * Basis.from_scale(Vector3(0.12, 0.2, length * 0.86)), place + turn * Vector3(side * width * 0.5, -0.06, 0.0)))
	if number % 3 == 0:
		_beams.append(Transform3D(lean * Basis(Vector3.BACK, own) * Basis.from_scale(Vector3(0.9, 0.7, 0.8) * (0.6 + own)), place + turn * Vector3((own - 0.5) * width, -1.9 - own * 1.6, 0.0)))


func _add_beam(at: Vector2, way: Vector2, half_width: float) -> void:
	var turn: Basis = _get_basis(at, way)
	var place: Vector3 = Vector3(at.x, shape.get_height(at), at.y)
	_beams.append(Transform3D(turn * Basis.from_scale(Vector3(half_width * 2.0 + 0.7, 0.36, 0.6)), place - turn.y * 0.36))
	for side: float in [-1.0, 1.0]:
		_trims.append(Transform3D(turn * Basis.from_scale(Vector3(0.36, 0.46, 0.62)), place + turn * Vector3(side * (half_width + 0.3), -0.2, 0.0)))


## x across the way, z along it.
func _get_basis(at: Vector2, way: Vector2) -> Basis:
	var ahead: Vector2 = at + way
	var along: Vector3 = Vector3(way.x, shape.get_height(ahead) - shape.get_height(at), way.y).normalized()
	var across: Vector3 = Vector3(way.y, 0.0, -way.x)
	return Basis(across, along.cross(across), along)


func _add_batch(mesh: Mesh, material: Material, places: Array[Transform3D]) -> void:
	if places.is_empty():
		return
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = places.size()
	for n in places.size():
		batch.set_instance_transform(n, places[n])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	add_child(node)
