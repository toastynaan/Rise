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
	if from.distance_to(to) < 0.05:
		return
	var beam: BeamFlash = BeamFlash.new()
	level.add_child(beam)
	beam._play(from, to, color, width)


## Shows a bolt from the sky onto `at`.
static func strike(level: Node, at: Vector3, color: Color) -> void:
	spawn(level, at + Vector3.UP * _STRIKE_HEIGHT, at, color, 0.16)


func _play(from: Vector3, to: Vector3, color: Color, width: float) -> void:
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = width
	rod.bottom_radius = width
	rod.height = 1.0
	rod.radial_segments = 8
	rod.cap_top = false
	rod.cap_bottom = false
	mesh = rod
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var material: ShaderMaterial = ForceLook.beam(1.0, 0.0)
	material.set_shader_parameter("tint", color)
	material_override = material
	global_transform = ForceLook.stretch(from, to, 1.0)
	var tween: Tween = create_tween()
	tween.tween_property(material, "shader_parameter/opacity", 0.0, _FADE_TIME)
	tween.tween_callback(queue_free)
