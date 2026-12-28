class_name BlastRing
extends MeshInstance3D
## A ring on the ground that grows to show how far a blast reached.
##
## Made in code with BlastRing.spawn(). It frees itself when done.
## Visual only. Removing it changes nothing about gameplay.

const _GROW_TIME: float = 0.36
const _RING_COLOR: Color = Color(0.92, 0.78, 0.45)

static var _plane: PlaneMesh


## Shows a ring at `origin` that grows to `radius`. `level` is the node the
## ring is added to.
static func spawn(level: Node, origin: Vector3, radius: float, color: Color = _RING_COLOR) -> void:
	var ring: BlastRing = BlastRing.new()
	level.add_child(ring)
	ring.global_position = origin + Vector3.UP * 0.15
	ring.rotation.y = randf() * TAU
	GroundTilt.lay(ring)
	ring._play(radius, color)


func _play(radius: float, color: Color) -> void:
	if _plane == null:
		_plane = PlaneMesh.new()
		_plane.size = Vector2(2.0, 2.0)
	mesh = _plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	scale = Vector3(radius, 1.0, radius) * 1.07
	var material: ShaderMaterial = SchoolPaint.ring(Schools.School.FORCE)
	SchoolPaint.fill_with(material, color)
	SchoolPaint.start_ring(material, radius)
	material_override = material
	var tween: Tween = create_tween()
	tween.tween_property(material, "shader_parameter/progress", 1.0, _GROW_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_callback(queue_free)
