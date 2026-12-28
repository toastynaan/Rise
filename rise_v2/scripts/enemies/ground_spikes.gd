class_name GroundSpikes
extends MultiMeshInstance3D
## A bundle of spikes that shoots out of the ground and sinks back: roots,
## crystals, bones, flames, light. Visual only.
##
##   GroundSpikes.spawn(level, place, radius, &"crystal")
##
## It frees itself. LOOKS holds every kind: colour, how much it glows, how many
## sides a spike has, how tall it is for its circle, and how far it leans out.

const LOOKS: Dictionary = {
	&"stone": [Color("8b8a7e"), 0.0, 4, 0.55, 0.5],
	&"root": [Color("4a3524"), 0.0, 5, 1.25, 0.55],
	&"rubble": [Color("a39a84"), 0.0, 4, 0.8, 0.6],
	&"crystal": [Color("4fc7d9"), 1.1, 5, 1.3, 0.45],
	&"bone": [Color("a3916c"), 0.0, 5, 1.2, 0.3],
	&"soul": [Color("9cf07a"), 1.6, 5, 1.3, 0.15],
	&"fire": [Color("ff7a24"), 2.4, 5, 1.3, 0.2],
	&"star": [Color("9fd8ff"), 2.2, 4, 1.7, 0.1],
}
const _RISE_TIME: float = 0.12
const _SINK_TIME: float = 0.35
## Shapes of a bundle, so that no two next to each other look the same.
const _VARIANTS: int = 3

static var _materials: Dictionary = {}
static var _bundles: Dictionary = {}


static func spawn(level: Node, place: Vector3, radius: float, look: StringName, stay: float = 0.45, height: float = 1.0) -> void:
	var spikes: GroundSpikes = GroundSpikes.new()
	spikes.multimesh = _get_bundle(look, randi() % _VARIANTS)
	spikes.material_override = get_material(look)
	spikes.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	level.add_child(spikes)
	spikes.global_position = place
	spikes.rotation.y = randf() * TAU
	var full: Vector3 = Vector3(radius, radius * height, radius)
	spikes.scale = Vector3(radius, 0.02, radius)
	var tween: Tween = spikes.create_tween()
	tween.tween_property(spikes, "scale", full, _RISE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(stay)
	tween.tween_property(spikes, "scale", Vector3(radius * 0.8, 0.02, radius * 0.8), _SINK_TIME).set_ease(Tween.EASE_IN)
	tween.tween_callback(spikes.queue_free)


static func get_material(look: StringName) -> StandardMaterial3D:
	if not _materials.has(look):
		var color: Color = LOOKS[look][0]
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
		if LOOKS[look][1] > 0.0:
			material.emission_enabled = true
			material.emission = color
			material.emission_energy_multiplier = LOOKS[look][1]
		_materials[look] = material
	return _materials[look]


## Seven spikes for a circle of 1 m: one in the middle and six around it.
static func _get_bundle(look: StringName, variant: int) -> MultiMesh:
	var key: Array = [look, variant]
	if not _bundles.has(key):
		var spike: CylinderMesh = CylinderMesh.new()
		spike.top_radius = 0.0
		spike.bottom_radius = 0.17
		spike.height = 1.0
		spike.radial_segments = LOOKS[look][2]
		spike.rings = 1
		var bundle: MultiMesh = MultiMesh.new()
		bundle.transform_format = MultiMesh.TRANSFORM_3D
		bundle.mesh = spike
		bundle.instance_count = 7
		for n in 7:
			var out: Vector3 = Vector3.ZERO
			if n > 0:
				out = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 6.0 + randf() * 0.6)
			var tall: float = LOOKS[look][3] * randf_range(0.55, 1.0) * (1.0 if n == 0 else 0.75)
			var lean: Basis = Basis.IDENTITY
			if n > 0:
				lean = Basis(Vector3.UP.cross(out).normalized(), float(LOOKS[look][4]) * randf_range(0.6, 1.3))
			var shape: Basis = lean * Basis.from_scale(Vector3(1.0, tall, 1.0))
			bundle.set_instance_transform(n, Transform3D(shape, out * randf_range(0.35, 0.7) + shape.y * 0.5))
		_bundles[key] = bundle
	return _bundles[key]
