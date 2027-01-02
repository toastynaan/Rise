class_name BoneProps
extends RefCounted
## The black bones that Necromancy throws and raises, built by
## art_source/necromancy/bones.py.
##
##   add_child(BoneProps.make(&"skull", 1.2))                   one of them
##   PooledBatch.add_to(self, BoneProps.get_mesh(&"dead_arrow"), BoneProps.get_batch_paint(), 64, false)
##
## Names: skull, bone_spear, bone_shard, grave_hand, dead_arrow. Whatever flies points
## along -Z. In a batch the alpha of a copy's colour is how far the fire has spread
## over it, from 0 to 1. On a single one that is the instance parameter "heat".

const _FOLDER: String = "res://assets/characters/raised/%s.glb"
const _SHADER: Shader = preload("res://schools/necromancy/shared/black_bone.gdshader")

static var _meshes: Dictionary[StringName, Mesh] = {}
static var _paints: Dictionary[bool, ShaderMaterial] = {}


static func get_mesh(name: StringName) -> Mesh:
	if not _meshes.has(name):
		var scene: Node = (load(_FOLDER % name) as PackedScene).instantiate()
		var found: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
		_meshes[name] = (found[0] as MeshInstance3D).mesh
		scene.free()
	return _meshes[name]


static func get_paint() -> ShaderMaterial:
	return _get_paint(false)


static func get_batch_paint() -> ShaderMaterial:
	return _get_paint(true)


static func make(name: StringName, size: float = 1.0) -> MeshInstance3D:
	var prop: MeshInstance3D = MeshInstance3D.new()
	prop.mesh = get_mesh(name)
	prop.material_override = get_paint()
	prop.scale = Vector3.ONE * size
	return prop


static func _get_paint(is_batch: bool) -> ShaderMaterial:
	if not _paints.has(is_batch):
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = _SHADER
		paint.set_shader_parameter("is_batch", is_batch)
		_paints[is_batch] = paint
	return _paints[is_batch]
