class_name Telegraph
extends Node3D
## A shape on the ground that warns where an attack will land: the danger
## colour for an enemy's attack, another one for the player's own.
##
## Made in code with Telegraph.circle(), Telegraph.line() or Telegraph.arc(). A darker
## inner shape grows to fill the outline. When it is full the attack
## lands, and the telegraph frees itself.
##
## Visual only. The attacker's own script deals the damage.

const _COLOR: Color = UiKit.DANGER
const _HEIGHT: float = 0.08


## Warns of a round attack.
static func circle(level: Node, center: Vector3, radius: float, seconds: float, color: Color = _COLOR) -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.radial_segments = 40
	_spawn(level, center, disc, 0.0, seconds, Vector3(0.05, 1.0, 0.05), color)


## Warns of an attack along a strip, starting at `from`.
static func line(level: Node, from: Vector3, direction: Vector3, length: float, width: float, seconds: float) -> Telegraph:
	var strip: BoxMesh = BoxMesh.new()
	strip.size = Vector3(width, 0.02, length)
	var yaw: float = atan2(-direction.x, -direction.z)
	return _spawn(level, from + direction * length * 0.5, strip, yaw, seconds, Vector3(0.05, 1.0, 1.0), _COLOR)


static func _spawn(level: Node, center: Vector3, shape: Mesh, yaw: float, seconds: float, fill_start: Vector3, color: Color) -> Telegraph:
	var telegraph: Telegraph = Telegraph.new()
	level.add_child(telegraph)
	telegraph.global_position = center + Vector3.UP * _HEIGHT
	telegraph.rotation.y = yaw
	GroundTilt.lay(telegraph)
	telegraph.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	telegraph._add_layer(shape, Color(color, 0.16))
	var fill: MeshInstance3D = telegraph._add_layer(shape, Color(color, 0.34))
	fill.position.y = 0.02
	fill.scale = fill_start

	var tween: Tween = telegraph.create_tween()
	tween.tween_property(fill, "scale", Vector3.ONE, seconds)
	tween.tween_callback(telegraph.queue_free)
	return telegraph


func _add_layer(shape: Mesh, color: Color) -> MeshInstance3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	var layer: MeshInstance3D = MeshInstance3D.new()
	layer.mesh = shape
	layer.material_override = material
	layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(layer)
	return layer


## Warns of a swing: a slice of a circle, `half_angle` radians to each side.
static func arc(level: Node, center: Vector3, direction: Vector3, radius: float, half_angle: float, seconds: float) -> Telegraph:
	var points: PackedVector3Array = PackedVector3Array()
	var steps: int = maxi(ceili(half_angle * 12.0), 4)
	for n in steps:
		var from: float = lerpf(-half_angle, half_angle, float(n) / steps)
		var to: float = lerpf(-half_angle, half_angle, float(n + 1) / steps)
		points.append_array([Vector3.ZERO, Vector3.FORWARD.rotated(Vector3.UP, from) * radius, Vector3.FORWARD.rotated(Vector3.UP, to) * radius])
	var normals: PackedVector3Array = PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var slice: ArrayMesh = ArrayMesh.new()
	slice.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _spawn(level, center, slice, atan2(-direction.x, -direction.z), seconds, Vector3(0.05, 1.0, 0.05), _COLOR)
