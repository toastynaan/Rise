class_name PaleReaper
extends Node3D
## The giant of The Pale Reaper: a hooded shape of pale light that rises
## ahead and to the left, swings a scythe through a half circle and fades.
## Behind the player it would stand before the camera and hide them. Visual only.
##
##   PaleReaper.swing(self, place, way, 14.0)

const _SIZE: float = 2.7
const _SIDE: float = 5.5
const _AHEAD: float = 5.0
const _RISE_TIME: float = 0.14
const _SWING_TIME: float = 0.3
const _STAY_TIME: float = 0.2
const _FADE_TIME: float = 0.3

static var _scythe: ArrayMesh
static var _robe: ArrayMesh

var _look: ShaderMaterial
var _arm: Node3D


static func swing(source: Node, place: Vector3, way: Vector3, reach: float) -> void:
	var reaper: PaleReaper = PaleReaper.new()
	Level.of(source).add_child(reaper)
	reaper._play(place, way, reach)


func _play(place: Vector3, way: Vector3, reach: float) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _scythe == null:
		_scythe = _make_scythe()
		_robe = SoulLook.lathe(PackedVector2Array([Vector2(0.0, -2.3), Vector2(0.12, -2.2), Vector2(0.23, -2.0), Vector2(0.22, -1.85), Vector2(0.16, -1.72), Vector2(0.36, -1.62), Vector2(0.45, -1.48), Vector2(0.36, -1.1), Vector2(0.38, -0.6), Vector2(0.52, -0.2), Vector2(0.4, 0.0)]), 16)
	_look = SoulLook.ghost_material(true)
	_look.set_shader_parameter("body", 0.1)
	_look.set_shader_parameter("outline", 0.8)
	_look.set_shader_parameter("fray", Vector2(-3.0, -2.0))
	_look.set_shader_parameter("near_fade", Vector2(3.0, 7.0))
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	global_transform = Transform3D(Basis.looking_at(way, Vector3.UP), place - side * _SIDE + way * _AHEAD)
	var robe: MeshInstance3D = SoulLook.show(_robe, _look)
	robe.scale = Vector3.ONE * _SIZE
	robe.rotation.x = PI * 0.5
	add_child(robe)
	_arm = Node3D.new()
	_arm.position.y = _SIZE * 1.25
	add_child(_arm)
	var scythe: MeshInstance3D = SoulLook.show(_scythe, _look)
	scythe.scale = Vector3.ONE * _SIZE
	_arm.add_child(scythe)
	# Two sleeves reach for the shaft.
	for hand: float in [-1.0, 1.0]:
		var sleeve: MeshInstance3D = SoulLook.show(SoulLook.wisp(), _look)
		sleeve.scale = Vector3(0.75, 0.75, 1.1) * _SIZE
		sleeve.position = Vector3(hand * 0.3, 0.08, -0.5 - 0.22 * hand) * _SIZE
		sleeve.rotation = Vector3(0.25, hand * 0.55, 0.0)
		_arm.add_child(sleeve)
	_arm.rotation = Vector3(-0.25, -1.6, 0.0)
	position.y -= 2.0
	SoulFx.sweep(self, place, way, reach, PI, _RISE_TIME + _SWING_TIME)
	var tween: Tween = create_tween()
	tween.tween_property(self, "position:y", place.y, _RISE_TIME)
	tween.tween_property(_arm, "rotation:y", 1.5, _SWING_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(_STAY_TIME)
	tween.tween_method(_set_strength, 1.0, 0.0, _FADE_TIME)
	tween.tween_callback(queue_free)


func _set_strength(strength: float) -> void:
	_look.set_shader_parameter("single_strength", strength)


## A shaft forward and a blade that curves to the left.
static func _make_scythe() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var shaft: CylinderMesh = CylinderMesh.new()
	shaft.top_radius = 0.035
	shaft.bottom_radius = 0.035
	shaft.height = 2.1
	shaft.radial_segments = 6
	tool.append_from(shaft, 0, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -0.75)))
	var steps: int = 10
	for n in steps:
		var a: Array[Vector3] = _get_blade_edge(float(n) / steps)
		var b: Array[Vector3] = _get_blade_edge(float(n + 1) / steps)
		for face: float in [1.0, -1.0]:
			tool.set_normal(Vector3.UP * face)
			var corners: Array[Vector3] = [a[0], b[0], a[1], b[0], b[1], a[1]]
			if face < 0.0:
				corners.reverse()
			for corner in corners:
				tool.add_vertex(corner)
	return tool.commit()


static func _get_blade_edge(share: float) -> Array[Vector3]:
	var angle: float = share * 1.35
	var back: Vector3 = Vector3(-sin(angle) * 1.25, 0.0, -1.8 + (1.0 - cos(angle)) * 1.0)
	return [back, back + Vector3(0.05, 0.0, 0.3 * sin((1.0 - share) * PI * 0.5 + 0.02))]
