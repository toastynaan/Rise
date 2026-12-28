class_name TombColumn
extends RuinColumn
## Something tall that falls the way it is hit: a pillar, a needle of skulls,
## a statue of a king. It crushes who stands there and breaks what it lands
## on, like every RuinColumn. This one can have any shape.
##
##   crypt.add_tall(CryptShapes.get_pillar(size), size, at, yaw)

signal has_fallen

## Stands on its origin inside `size`.
var mesh: Mesh
var material: Material
## The mesh is drawn this many times as large as it is.
var mesh_scale: float = 1.0


func _build_chunk_meshes() -> void:
	_visual = MeshInstance3D.new()
	_visual.mesh = mesh
	_visual.scale = Vector3.ONE * mesh_scale
	_visual.material_override = material
	add_child(_visual)
	_visual.set_instance_shader_parameter("chunk_offset", global_position.posmod(16.0))


func _process(delta: float) -> void:
	super(delta)
	# The fall sets the whole basis, and with it the size.
	_visual.global_basis = _visual.global_basis.orthonormalized() * Basis.from_scale(Vector3.ONE * mesh_scale)


func _land() -> void:
	super()
	has_fallen.emit()
