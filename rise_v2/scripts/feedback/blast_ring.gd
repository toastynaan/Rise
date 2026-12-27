class_name BlastRing
extends MeshInstance3D
## A ring on the ground that grows to show how far a blast reached.
##
## Made in code with BlastRing.spawn(). It frees itself when done.
## Visual only. Removing it changes nothing about gameplay.

const _GROW_TIME: float = 0.28
const _RING_COLOR: Color = Color(0.92, 0.78, 0.45)


## Shows a ring at `origin` that grows to `radius`. `level` is the node the
## ring is added to.
static func spawn(level: Node, origin: Vector3, radius: float, color: Color = _RING_COLOR) -> void:
	var ring: BlastRing = BlastRing.new()
	level.add_child(ring)
	ring.global_position = origin + Vector3.UP * 0.15
	GroundTilt.lay(ring)
	ring._play(radius, color)


func _play(radius: float, color: Color) -> void:
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.9
	torus.outer_radius = 1.0
	torus.rings = 48
	torus.ring_segments = 6
	mesh = torus
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = color
	material_override = material

	scale = Vector3(0.3, 0.4, 0.3)
	var tween: Tween = create_tween().set_parallel(true)
	tween.tween_property(self, "scale", Vector3(radius, 0.4, radius), _GROW_TIME).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(material, "albedo_color:a", 0.0, _GROW_TIME).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
