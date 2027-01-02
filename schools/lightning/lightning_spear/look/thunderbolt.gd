class_name Thunderbolt
extends Node3D
## The thunderbolt that is thrown: a slender shaft with two sharp bends, the head of a
## spear in front, and hairlines that wind around it. Visual only.
##
##   var bolt: Thunderbolt = Thunderbolt.make(0.13)
##   add_child(bolt)
##   bolt.fly(velocity)     every tick

## Half its length, in times its width.
const _LONG: float = 12.0
## The bends: how far to the side, how far along, and how thick.
const _SHAPE: Array[Vector3] = [
	Vector3(0.0, 1.0, 0.0), Vector3(0.75, 0.24, 0.75), Vector3(-0.5, 0.3, 1.0),
	Vector3(0.5, -0.2, 1.0), Vector3(-0.75, -0.14, 0.75), Vector3(0.0, -0.62, 0.7), Vector3(0.0, -1.1, 0.0)]
## The head: half its width and its length, in times the width of the shaft.
const _HEAD_WIDE: float = 1.55
const _HEAD_LONG: float = 6.2
## Where its neck sits, as a share of half the length.
const _NECK: float = -0.62

static var _mesh: ArrayMesh


static func make(half_width: float) -> Thunderbolt:
	if _mesh == null:
		_mesh = _build()
	var bolt: Thunderbolt = Thunderbolt.new()
	var shaft: MeshInstance3D = MeshInstance3D.new()
	shaft.mesh = _mesh
	shaft.material_override = LiveArcs.get_paint()
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shaft.scale = Vector3(half_width, half_width, half_width * _LONG)
	shaft.set_instance_shader_parameter(&"thickness", half_width * 2.0)
	shaft.set_instance_shader_parameter(&"core", 0.2)
	bolt.add_child(shaft)
	var head: MeshInstance3D = MeshInstance3D.new()
	head.mesh = SpearHead.get_mesh()
	head.material_override = SpearHead.get_paint()
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.scale = Vector3(_HEAD_WIDE, _HEAD_WIDE, _HEAD_LONG) * half_width
	head.position = Vector3.BACK * _NECK * half_width * _LONG
	bolt.add_child(head)
	var arcs: LiveArcs = LiveArcs.make(ArcShapes.Kind.SHAFT, 2, half_width * 0.6, 0.13)
	arcs.scale = Vector3(half_width * 9.0, half_width * 9.0, half_width * _LONG)
	bolt.add_child(arcs)
	return bolt


## It points where it flies.
func fly(velocity: Vector3) -> void:
	if velocity.length_squared() < 0.0001:
		return
	var up: Vector3 = Vector3.UP
	if absf(velocity.normalized().y) > 0.98:
		up = Vector3.FORWARD
	global_basis = Basis.looking_at(velocity, up)


static func _build() -> ArrayMesh:
	var points: PackedVector3Array = PackedVector3Array()
	var widths: PackedFloat32Array = PackedFloat32Array()
	for bend in _SHAPE:
		points.append(Vector3(bend.x, bend.x * 0.45, bend.y))
		widths.append(bend.z)
	return ArcShapes.make_line(points, widths)
