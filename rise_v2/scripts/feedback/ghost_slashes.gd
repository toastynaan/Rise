class_name GhostSlashes
extends Node3D
## Cuts made by the dead: long lines of violet light, all in one draw
## call.
##
##   GhostSlashes.add(self, from, to)
##
## The first call makes one of these in the level. At most CAPACITY show at
## once, and the oldest gives way. Visual only.

const GROUP: StringName = &"ghost_slashes"
const CAPACITY: int = 96
const _DRAW_TIME: float = 0.07
const _FADE_TIME: float = 0.24
## Width of the soft light around a cut, in meters.
const _WIDTH: float = 0.85
## Width of the bright line, as a share of that.
const _CORE: float = 0.13

var _batch: MultiMesh
var _transforms: Array[Transform3D] = []
var _ages: PackedFloat32Array = PackedFloat32Array()


## Shows a cut that runs from one point to the other. `size` widens it.
static func add(source: Node, from: Vector3, to: Vector3, size: float = 1.0) -> void:
	if from.distance_squared_to(to) < 0.01:
		return
	var found: GhostSlashes = source.get_tree().get_first_node_in_group(GROUP) as GhostSlashes
	if found == null:
		found = GhostSlashes.new()
		found.add_to_group(GROUP)
		Level.of(source).add_child(found)
	found._add(from, to, size)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/ghost_slash.gdshader")
	_batch = PooledBatch.add_to(self, _build_ribbons(), material, CAPACITY, false)


func _process(delta: float) -> void:
	var written: int = 0
	for n in range(_ages.size() - 1, -1, -1):
		_ages[n] += delta
		if _ages[n] >= _DRAW_TIME + _FADE_TIME:
			_ages.remove_at(n)
			_transforms.remove_at(n)
	for n in _ages.size():
		var head: float = clampf(_ages[n] / _DRAW_TIME, 0.0, 1.0)
		var left: float = 1.0 - clampf((_ages[n] - _DRAW_TIME) / _FADE_TIME, 0.0, 1.0)
		_batch.set_instance_transform(written, _transforms[n])
		_batch.set_instance_color(written, Color.WHITE)
		_batch.set_instance_custom_data(written, Color(head, left * left, _CORE, 0.0))
		written += 1
	_batch.visible_instance_count = written


func _add(from: Vector3, to: Vector3, size: float) -> void:
	if _ages.size() >= CAPACITY:
		_ages.remove_at(0)
		_transforms.remove_at(0)
	var way: Vector3 = to - from
	var turn: Basis = MeshPieces.basis_along(way)
	var width: float = _WIDTH * size
	_transforms.append(Transform3D(turn * Basis.from_scale(Vector3(width, way.length(), width)), from))
	_ages.append(0.0)


## Two ribbons that cross along the Y axis, 1 m long, so the cut can be
## seen from any side.
func _build_ribbons() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: Vector3 in [Vector3.RIGHT * 0.5, Vector3.BACK * 0.5]:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(corner)
			tool.add_vertex(side * (corner.x * 2.0 - 1.0) + Vector3.UP * corner.y)
	return tool.commit()
