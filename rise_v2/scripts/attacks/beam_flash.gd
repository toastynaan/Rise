class_name BeamFlash
extends MeshInstance3D
## A thin bright line between two points that fades at once: a lightning
## arc, a strike from the sky, a soul being drained.
##
## Made in code with BeamFlash.spawn() or BeamFlash.strike(). It frees
## itself when done. Visual only.

const _FADE_TIME: float = 0.16
## How high above the ground a strike from the sky starts, in meters.
const _STRIKE_HEIGHT: float = 14.0


## Shows a line from `from` to `to`. `level` is the node it is added to.
static func spawn(level: Node, from: Vector3, to: Vector3, color: Color, width: float = 0.1) -> void:
	var length: float = from.distance_to(to)
	if length < 0.05:
		return
	var beam: BeamFlash = BeamFlash.new()
	level.add_child(beam)
	beam._play(from, to, length, color, width)


## Shows a bolt from the sky onto `at`.
static func strike(level: Node, at: Vector3, color: Color) -> void:
	spawn(level, at + Vector3.UP * _STRIKE_HEIGHT, at, color, 0.16)


func _play(from: Vector3, to: Vector3, length: float, color: Color, width: float) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(width, width, length)
	mesh = box
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = color
	material_override = material

	global_position = (from + to) * 0.5
	var direction: Vector3 = (to - from) / length
	var up: Vector3 = Vector3.UP
	if absf(direction.y) > 0.99:
		up = Vector3.RIGHT
	look_at(global_position + direction, up)
	var tween: Tween = create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, _FADE_TIME)
	tween.tween_callback(queue_free)
