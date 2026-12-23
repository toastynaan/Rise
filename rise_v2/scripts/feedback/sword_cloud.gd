class_name SwordCloud
extends Node3D
## Many swords drawn at once, each with a thin gold streak behind it. For
## Ten Thousand Swords, whose swords are far too many to be nodes.
##
##   cloud.setup(40)
##   cloud.set_sword(n, transform, size, streak)   # every frame
##
## Visual only.

const _STREAK_COLOR: Color = Color(1.0, 0.8, 0.42)
const _STREAK_WIDTH: float = 0.026

var _swords: MultiMesh
var _streaks: MultiMesh


func setup(count: int) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	var sample: MeshInstance3D = SwordMesh.make_steel()
	_swords = _add_layer(sample.mesh, sample.material_override, count)
	sample.free()
	var glow: StandardMaterial3D = ForceLook.glow(0.55)
	glow.albedo_color = Color(_STREAK_COLOR, 0.55)
	_streaks = _add_layer(SlashFlash.get_line_mesh(), glow, count)


## Places sword `n`. `streak` is the length of the light behind it, in
## meters. A size of 0 hides it.
func set_sword(n: int, place: Transform3D, size: float, streak: float = 0.0) -> void:
	_swords.set_instance_transform(n, place.scaled_local(Vector3.ONE * maxf(size, 0.001)))
	var width: float = _STREAK_WIDTH if streak > 0.05 and size > 0.05 else 0.0001
	var behind: Transform3D = place.translated_local(Vector3.BACK * streak * 0.5)
	_streaks.set_instance_transform(n, behind.scaled_local(Vector3(width, width, maxf(streak, 0.001))))


func _add_layer(mesh: Mesh, material: Material, count: int) -> MultiMesh:
	var layer: MultiMesh = MultiMesh.new()
	layer.transform_format = MultiMesh.TRANSFORM_3D
	layer.mesh = mesh
	layer.instance_count = count
	var visual: MultiMeshInstance3D = MultiMeshInstance3D.new()
	visual.multimesh = layer
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The swords fly far from this node, so it must never be culled.
	visual.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(visual)
	return layer
