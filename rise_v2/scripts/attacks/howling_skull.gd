class_name HowlingSkull
extends Node3D
## The skull of Feast (Soul Devour). It flies at the toughest enemy near and
## bursts on them. The more bodies it is made of, the larger it is.

const MOST_BODIES: int = 20
const _REACH: float = 20.0
const _SPEED: float = 15.0
const _TIME: float = 2.5
const _HEIGHT: float = 1.5

static var _mesh: ArrayMesh
static var _sockets: ArrayMesh
static var _bone: ShaderMaterial
static var _hollow: StandardMaterial3D

var bodies: int = 1
var hit: HitInfo

var _foe: Foe
var _way: Vector3 = Vector3.FORWARD
var _age: float = 0.0
var _size: float = 1.0


func launch(from: Vector3) -> void:
	_size = 0.55 + 0.045 * bodies
	_foe = LightningTargets.toughest(self, from, _REACH)
	if _foe == null:
		queue_free()
		return
	_way = RiftSpots.flat(_foe.get_position() - from).normalized()
	if _way == Vector3.ZERO:
		_way = Vector3.FORWARD
	_build()
	global_position = from + Vector3.UP * _HEIGHT + _way * 0.8
	basis = Basis.looking_at(_way, Vector3.UP) * Basis.from_scale(Vector3.ONE * _size)
	reset_physics_interpolation()
	Sfx.play(&"raise", -5.0)


func _physics_process(delta: float) -> void:
	_age += delta
	var goal: Vector3 = _foe.get_position() + Vector3.UP * _HEIGHT
	var way: Vector3 = goal - global_position
	var is_there: bool = RiftSpots.flat(way).length() < 0.7 + _size * 0.5
	if is_there or _age > _TIME:
		_burst()
		return
	_way = _way.lerp(way.normalized(), minf(9.0 * delta, 1.0)).normalized()
	global_position += _way * _SPEED * delta
	basis = Basis.looking_at(_way, Vector3.UP) * Basis.from_scale(Vector3.ONE * _size)


func _burst() -> void:
	var reach: float = 1.2 + _size * 1.1
	Hits.circle(self, global_position, reach, hit)
	SoulFx.ring(self, global_position + Vector3.DOWN * _HEIGHT, reach * 1.3)
	SoulFx.flash(self, global_position, 6.0 + _size * 3.0)
	GameEvents.camera_shake_requested.emit(0.12 + 0.02 * bodies)
	Sfx.play(&"impact", -3.0)
	queue_free()


func _build() -> void:
	if _mesh == null:
		_make_meshes()
	var skull: MeshInstance3D = SoulLook.show(_mesh, _bone)
	add_child(skull)
	add_child(SoulLook.show(_sockets, _hollow))
	# What is left of the bodies streams behind it.
	for n in 5:
		var tail: MeshInstance3D = SoulLook.show(SoulLook.wisp(), _bone)
		var turn: float = TAU * n / 5.0
		tail.position = Vector3(cos(turn) * 0.38, 0.1 + sin(turn) * 0.36, 0.75)
		tail.rotation = Vector3(-sin(turn) * 0.2, cos(turn) * 0.2, 0.0)
		tail.scale = Vector3(1.2, 1.2, 1.1 + 0.25 * (n % 3))
		add_child(tail)


static func _make_meshes() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_ball(tool, Vector3(0.0, 0.12, 0.05), Vector3(0.62, 0.62, 0.74))
	_add_ball(tool, Vector3(0.0, -0.22, -0.3), Vector3(0.4, 0.3, 0.42))
	_add_ball(tool, Vector3(0.0, -0.62, -0.2), Vector3(0.38, 0.15, 0.46))
	_mesh = tool.commit()
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		_add_ball(tool, Vector3(0.25 * side, 0.08, -0.56), Vector3(0.17, 0.21, 0.14))
	_add_ball(tool, Vector3(0.0, -0.17, -0.68), Vector3(0.07, 0.1, 0.06))
	_add_ball(tool, Vector3(0.0, -0.45, -0.42), Vector3(0.28, 0.1, 0.24))
	_sockets = tool.commit()
	_bone = SoulLook.ghost_material(true)
	_bone.set_shader_parameter("body", 0.3)
	_bone.set_shader_parameter("outline", 0.7)
	_bone.set_shader_parameter("fray", Vector2(-3.0, -2.0))
	_hollow = StandardMaterial3D.new()
	_hollow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hollow.albedo_color = Color(0.01, 0.06, 0.05)


static func _add_ball(tool: SurfaceTool, at: Vector3, size: Vector3) -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 14
	ball.rings = 8
	tool.append_from(ball, 0, Transform3D(Basis.from_scale(size), at))
