class_name HellfireLook
extends RefCounted
## The colours and materials of burning blood: fire that is dark red with a
## hot yellow heart, so it stands out from the orange of plain Fire.
##
## Visual only.

const DEEP: Color = Color(0.4, 0.0, 0.02)
const MID: Color = Color(1.0, 0.09, 0.03)
const CORE: Color = Color(1.0, 0.72, 0.3)


## Recolours a batch of flames.
static func redden(cards: FlameCards) -> void:
	_tint((cards.multimesh.mesh as QuadMesh).material as ShaderMaterial)


## Recolours a batch from FirePatchesView.make_floor().
static func redden_floor(batch: MultiMeshInstance3D) -> void:
	var material: ShaderMaterial = (batch.multimesh.mesh as PlaneMesh).material as ShaderMaterial
	material.set_shader_parameter("ember_color", MID)
	material.set_shader_parameter("core_color", CORE)


## A curtain of burning blood. See FireLook.wall().
static func wall(girth: float, twist: float, fullness: float) -> ShaderMaterial:
	return _tint(FireLook.wall(girth, twist, fullness))


static func ball(grain: float) -> ShaderMaterial:
	return _tint(FireLook.ball(grain))


static func _tint(material: ShaderMaterial) -> ShaderMaterial:
	material.set_shader_parameter("deep_color", DEEP)
	material.set_shader_parameter("mid_color", MID)
	material.set_shader_parameter("core_color", CORE)
	return material
