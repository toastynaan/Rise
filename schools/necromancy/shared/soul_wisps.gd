class_name SoulWisps
extends ShedBatch
## Every pointed spark of soul fire in a level, in one batch. Visual only.
##
##   SoulWisps.of(self).add(place, velocity, 0.05)
##
## See ShedBatch for how they fly. Sparks of the dead rise instead of falling.

const _GROUP: String = "soul_wisps"
const _SHADER: Shader = preload("res://schools/necromancy/shared/soul_wisp.gdshader")


static func of(source: Node) -> SoulWisps:
	var wisps: SoulWisps = source.get_tree().get_first_node_in_group(_GROUP) as SoulWisps
	if wisps == null:
		wisps = SoulWisps.new()
		Level.of(source).add_child(wisps)
	return wisps


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	most = 400
	life_time = 0.42
	drag = 4.0
	fall = -4.0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 16384.0
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = _SHADER
	material_override = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = QuadMesh.new()
	super()
