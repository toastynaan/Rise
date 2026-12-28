class_name AstralGateway
extends Node3D
## A standing ring of stone with a sky inside it. The player came through the
## large one, and through small ones the rivals come.
##
## Its origin is on the ground, and it looks along z. Only for the eye.

var radius: float = 6.5
## What shines on the other side.
var glow_color: Color = Color(1.0, 0.48, 0.18)
var deep_color: Color = Color(0.32, 0.05, 0.10)


func _ready() -> void:
	var middle: Vector3 = Vector3.UP * radius * 0.86
	var missing: Array[int] = [5, 6, 12]
	_add(AstralShapes.make_ring(radius, radius * 0.17, radius * 0.22, 24, missing), AstralLook.get_marble(), middle)
	_add(AstralShapes.make_band(radius * 0.885, radius * 0.03, radius * 0.25, 40, []), AstralLook.get_gold(), middle)
	var disc: QuadMesh = QuadMesh.new()
	disc.size = Vector2.ONE * radius * 1.76
	var look: ShaderMaterial = ShaderMaterial.new()
	look.shader = preload("res://shaders/astral_gateway.gdshader")
	look.set_shader_parameter("glow_color", glow_color)
	look.set_shader_parameter("deep_color", deep_color)
	var pane: MeshInstance3D = _add(disc, look, middle)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add(mesh: Mesh, material: Material, at: Vector3) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	add_child(part)
	return part
