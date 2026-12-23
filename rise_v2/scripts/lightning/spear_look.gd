class_name SpearLook
extends RefCounted
## The body of a spear of lightning: a thin bright shaft that stands on its
## origin, with a point at each end and a glow around it. Visual only.

static var _core: StandardMaterial3D
static var _glow: StandardMaterial3D


static func make(length: float) -> Node3D:
	if _core == null:
		_core = _make_material(Color(1.0, 0.97, 0.8), false)
		_glow = _make_material(Color(0.85, 0.58, 0.1, 0.3), true)
	var root: Node3D = Node3D.new()
	_add_half(root, length, 0.045, _core)
	_add_half(root, length, 0.13, _glow)
	return root


## Two cones, base to base.
static func _add_half(root: Node3D, length: float, radius: float, material: Material) -> void:
	for part: Vector2 in [Vector2(0.62, 0.0), Vector2(0.38, 0.62)]:
		var cone: CylinderMesh = CylinderMesh.new()
		cone.height = length * part.x
		cone.top_radius = radius if part.y == 0.0 else 0.0
		cone.bottom_radius = 0.0 if part.y == 0.0 else radius
		cone.radial_segments = 6
		cone.rings = 1
		var visual: MeshInstance3D = MeshInstance3D.new()
		visual.mesh = cone
		visual.material_override = material
		visual.position.y = length * (part.y + part.x * 0.5)
		visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(visual)


static func _make_material(color: Color, is_glow: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if is_glow:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return material
