class_name WaterGrid
extends RefCounted
## A flat grid that a water shader bends into its shape: a wave, a splash or a geyser.
## It carries only UVs. Visual only.
##
##   WaterGrid.show(self, _SHADER, 72, 20)    gives a visual that is ready for its numbers

static var _grids: Dictionary = {}
static var _looks: Dictionary = {}


## Sets a visual up. All visuals of one shader share one material, and every number of
## their own is an instance shader parameter.
static func show(visual: MeshInstance3D, shader: Shader, columns: int, rows: int) -> void:
	var size: Vector2i = Vector2i(columns, rows)
	if not _grids.has(size):
		_grids[size] = _build(columns, rows)
	if not _looks.has(shader):
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = shader
		_looks[shader] = look
	visual.mesh = _grids[size]
	visual.material_override = _looks[shader]
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.extra_cull_margin = 24.0


static func _build(columns: int, rows: int) -> ArrayMesh:
	var uvs: PackedVector2Array = PackedVector2Array()
	var places: PackedVector3Array = PackedVector3Array()
	var corners: PackedInt32Array = PackedInt32Array()
	for row in rows + 1:
		for column in columns + 1:
			var uv: Vector2 = Vector2(float(column) / columns, float(row) / rows)
			uvs.append(uv)
			places.append(Vector3(uv.x - 0.5, uv.y, 0.0))
			if row < rows and column < columns:
				var first: int = row * (columns + 1) + column
				corners.append_array([first, first + 1, first + columns + 2, first, first + columns + 2, first + columns + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = places
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = corners
	var grid: ArrayMesh = ArrayMesh.new()
	grid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return grid
