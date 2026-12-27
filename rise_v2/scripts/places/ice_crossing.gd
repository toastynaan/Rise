class_name IceCrossing
extends RiverCrossing
## A slow stretch of the river. Frost freezes it from bank to bank.

const _WIDTH: float = 9.0


func _open() -> void:
	lay_bridge(_WIDTH, 0.0)
	Sfx.play(&"spell")
	var ice: StandardMaterial3D = StandardMaterial3D.new()
	ice.albedo_color = Color(0.55, 0.78, 0.9)
	ice.roughness = 0.12
	ice.emission_enabled = true
	ice.emission = Color(0.12, 0.3, 0.42)
	for n in 7:
		var floe: CylinderMesh = CylinderMesh.new()
		floe.top_radius = 2.7
		floe.bottom_radius = 2.3
		floe.height = 0.6
		floe.radial_segments = 7
		var at: Vector3 = Vector3(2.0 * sin(n * 2.6), -0.28, lerpf(-RiverLine.HALF_WIDTH, RiverLine.HALF_WIDTH, n / 6.0))
		var part: MeshInstance3D = add_part(floe, at, ice, Vector3(0.0, n * 1.3, 0.0))
		part.scale = Vector3(0.05, 1.0, 0.05)
		var tween: Tween = create_tween()
		tween.tween_property(part, "scale", Vector3(1.6, 1.0, 1.0), 0.5).set_delay(n * 0.06)
		FrostFx.chips(self, part.global_position + Vector3.UP * 0.6)
