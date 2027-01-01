class_name MarbleColumn
extends RuinColumn
## A fluted column of pale marble with veins of gold. It falls the way it is
## hit, as all old columns do: see RuinColumn. Made with AstralProps.

const _FLUTES: int = 9


func _build_chunk_meshes() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = _make_mesh()
	_visual.material_override = AstralLook.get_marble(0.85)
	add_child(_visual)
	_visual.set_instance_shader_parameter("chunk_offset", global_position.posmod(16.0))


func _make_mesh() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var radius: float = size.x * 0.5
	var high: float = size.y
	blocks.add_box(Vector3.UP * 0.05, Vector3(size.x * 1.35, 0.7, size.x * 1.35))
	blocks.add_drum(Vector3.UP * 0.4, radius * 1.18, radius * 1.02, 0.35, 10)
	# Three drums that have slipped a little on each other.
	var slip: float = 0.05 * sin(global_position.x + global_position.z)
	for n in 3:
		var foot: float = 0.75 + (high - 1.7) * n / 3.0
		var narrow: float = 1.0 - 0.05 * n
		blocks.add_drum(Vector3(slip * n, foot, -slip * n), radius * 0.86 * narrow, radius * 0.82 * narrow, (high - 1.7) / 3.0 - 0.05, 10)
		for flute in _FLUTES:
			var angle: float = TAU * (flute + 0.15 * n) / _FLUTES
			var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * radius * 0.86 * narrow
			blocks.add_box(out + Vector3(slip * n, foot + (high - 1.7) / 6.0, -slip * n), Vector3(0.12, (high - 1.7) / 3.0 - 0.3, 0.2), Basis(Vector3.UP, -angle))
	if sin(global_position.x * 3.1 + global_position.z) > -0.2:
		blocks.add_drum(Vector3.UP * (high - 0.95), radius * 0.84, radius * 1.22, 0.45, 10)
		blocks.add_box(Vector3.UP * (high - 0.25), Vector3(size.x * 1.38, 0.5, size.x * 1.38), Basis(Vector3.UP, slip * 4.0))
	else:
		blocks.add_drum(Vector3.UP * (high - 0.95), radius * 0.78, radius * 0.35, 0.8, 7, Vector3(radius * 0.4, 0.0, 0.1))
	return blocks.make()
