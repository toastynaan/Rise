class_name PaleJaw
extends Node3D
## The Maw of Soul Devour: two rows of pale teeth close on one enemy. Visual
## only. The bite itself is dealt by the ability.
##
##   PaleJaw.close(self, foe, 1.5)

const _TEETH: int = 11
const _GUMS: int = 24
const _CLOSE_TIME: float = 0.13
const _STAY_TIME: float = 0.3
const _FADE_TIME: float = 0.2

static var _row: ArrayMesh

var _foe: Foe
var _size: float = 1.0
var _look: ShaderMaterial
var _rows: Array[MeshInstance3D] = []


static func close(source: Node, foe: Foe, size: float) -> void:
	var jaw: PaleJaw = PaleJaw.new()
	jaw._foe = foe
	jaw._size = size
	Level.of(source).add_child(jaw)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _row == null:
		_row = _make_row()
	_look = SoulLook.ghost_material(true)
	_look.set_shader_parameter("body", 0.34)
	_look.set_shader_parameter("outline", 0.6)
	_look.set_shader_parameter("fray", Vector2(-3.0, -2.0))
	for side: float in [1.0, -1.0]:
		var row: MeshInstance3D = SoulLook.show(_row, _look)
		row.rotation.x = 0.0 if side > 0.0 else PI
		add_child(row)
		_rows.append(row)
	scale = Vector3.ONE * _size
	var camera: Camera3D = get_viewport().get_camera_3d()
	global_position = _foe.get_position()
	if camera != null:
		rotation.y = atan2(camera.global_position.x - global_position.x, camera.global_position.z - global_position.z) + 0.5
	var tween: Tween = create_tween()
	tween.tween_method(_set_gap, 1.1, 0.0, _CLOSE_TIME).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(_snap)
	tween.tween_interval(_STAY_TIME)
	tween.tween_method(_set_strength, 1.0, 0.0, _FADE_TIME)
	tween.tween_callback(queue_free)
	_set_gap(1.1)


func _process(_delta: float) -> void:
	global_position = _foe.get_position() + Vector3.UP * 0.95 * _size * 0.7


func _snap() -> void:
	SoulFx.ring(self, _foe.get_position(), 1.6 * _size)
	GameEvents.camera_shake_requested.emit(0.25)
	Sfx.play(&"impact", -3.0)


func _set_gap(gap: float) -> void:
	_rows[0].position.y = 0.42 + gap
	_rows[1].position.y = -0.42 - gap


func _set_strength(strength: float) -> void:
	_look.set_shader_parameter("single_strength", strength)


## A horseshoe of bone with teeth that point down and lean outward.
static func _make_row() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in _GUMS:
		var gum: SphereMesh = SphereMesh.new()
		gum.radius = 0.13
		gum.height = 0.2
		gum.radial_segments = 8
		gum.rings = 4
		tool.append_from(gum, 0, Transform3D(Basis.IDENTITY, _get_place(float(n) / (_GUMS - 1)) + Vector3.UP * 0.05))
	for n in _TEETH:
		var tooth: CylinderMesh = CylinderMesh.new()
		tooth.top_radius = 0.12
		tooth.bottom_radius = 0.0
		tooth.height = 0.8 if n % 5 == 3 else 0.5
		tooth.radial_segments = 7
		tooth.rings = 1
		var at: Vector3 = _get_place(float(n) / (_TEETH - 1))
		tool.append_from(tooth, 0, Transform3D(Basis(Vector3(at.z, 0.0, -at.x).normalized(), 0.12), at + Vector3.DOWN * tooth.height * 0.45))
	return tool.commit()


static func _get_place(share: float) -> Vector3:
	var angle: float = lerpf(-0.3, PI + 0.3, share)
	return Vector3(cos(angle) * 0.78, 0.0, sin(angle) * 0.85)
