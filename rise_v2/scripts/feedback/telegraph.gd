class_name Telegraph
extends Node3D
## A shape on the ground that warns where an attack will land: the danger
## colour for an enemy's attack, another one for the player's own.
##
## Made in code with Telegraph.circle() or Telegraph.line(). A darker
## inner shape grows to fill the outline. When it is full the attack
## lands, and the telegraph frees itself.
##
## It has to stand out on a dark floor and on a sunny meadow, so its rim is
## nearly solid, and it lies just above the short grass.
##
## Visual only. The attacker's own script deals the damage.

const _COLOR: Color = UiKit.DANGER
const _HEIGHT: float = 0.14
const _RIM_WIDTH: float = 0.14
const _RIM_ALPHA: float = 0.92
const _GROUND_ALPHA: float = 0.30
const _FILL_ALPHA: float = 0.44


## Warns of a round attack.
static func circle(level: Node, center: Vector3, radius: float, seconds: float, color: Color = _COLOR) -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.02
	disc.radial_segments = 40
	var rim: TorusMesh = TorusMesh.new()
	rim.inner_radius = maxf(radius - _RIM_WIDTH, radius * 0.5)
	rim.outer_radius = radius
	rim.rings = 40
	rim.ring_segments = 4
	_spawn(level, center, disc, rim, 0.0, seconds, Vector3(0.05, 1.0, 0.05), color)


## Warns of an attack along a strip, starting at `from`.
static func line(level: Node, from: Vector3, direction: Vector3, length: float, width: float, seconds: float) -> Telegraph:
	var strip: BoxMesh = BoxMesh.new()
	strip.size = Vector3(width, 0.02, length)
	var yaw: float = atan2(-direction.x, -direction.z)
	var rim: MeshBlocks = MeshBlocks.new()
	for side: float in [-0.5, 0.5]:
		rim.add_box(Vector3(side * (width - _RIM_WIDTH), 0.0, 0.0), Vector3(_RIM_WIDTH, 0.03, length))
		rim.add_box(Vector3(0.0, 0.0, side * (length - _RIM_WIDTH)), Vector3(width, 0.03, _RIM_WIDTH))
	return _spawn(level, from + direction * length * 0.5, strip, rim.make(), yaw, seconds, Vector3(0.05, 1.0, 1.0), _COLOR)


static func _spawn(level: Node, center: Vector3, shape: Mesh, rim: Mesh, yaw: float, seconds: float, fill_start: Vector3, color: Color) -> Telegraph:
	var telegraph: Telegraph = Telegraph.new()
	level.add_child(telegraph)
	telegraph.global_position = center + Vector3.UP * _HEIGHT
	telegraph.rotation.y = yaw
	GroundTilt.lay(telegraph)
	telegraph.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	telegraph._add_layer(shape, Color(color, _GROUND_ALPHA))
	telegraph._add_layer(rim, Color(color, _RIM_ALPHA)).scale.y = 0.2
	var fill: MeshInstance3D = telegraph._add_layer(shape, Color(color, _FILL_ALPHA))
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
