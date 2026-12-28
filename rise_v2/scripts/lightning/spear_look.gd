class_name SpearLook
extends RefCounted
## The body of a spear of lightning: a thin bright shaft that stands on its
## origin, with a point at each end and a glow around it. Visual only.

## The dark outline is a bit wider than the shaft.
const _OUTLINE: float = 0.032

static var _core: ShaderMaterial
static var _glow: ShaderMaterial


static func make(length: float) -> Node3D:
	if _core == null:
		_core = ForceLook.glow(1.0, Schools.School.LIGHTNING)
		_core.render_priority = 1
		_glow = ForceLook.glow(0.55, Schools.School.LIGHTNING)
	var root: Node3D = Node3D.new()
	_add_half(root, length, 0.07, _core)
	_add_half(root, length, 0.07 + _OUTLINE, _glow)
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
