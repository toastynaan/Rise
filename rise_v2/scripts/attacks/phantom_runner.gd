class_name PhantomRunner
extends Node3D
## A see-through copy of the player that runs a stretch of their path again
## and cuts whatever now stands on it, each enemy once.
##
## Made in code with PhantomRunner.launch(). It frees itself at the end of
## the path. It runs twice as fast as the player did.

const _HALF_WIDTH: float = 1.3
const _POINTS_PER_SECOND: float = 40.0
const _COLOR: Color = Color(0.45, 0.62, 1.0, 0.45)

static var _body_mesh: ArrayMesh

var _path: PackedVector3Array = PackedVector3Array()
var _progress: float = 0.0
var _hit: HitInfo
var _cuts: CutOnce = CutOnce.new()


## `path` is oldest first. `make_cut` makes the finished hit it cuts with.
static func launch(level: Node, path: PackedVector3Array, make_cut: Callable) -> void:
	if path.size() < 2:
		return
	var runner: PhantomRunner = PhantomRunner.new()
	runner._path = path.duplicate()
	runner._hit = make_cut.call()
	level.add_child(runner)
	runner.global_position = path[0]
	runner.reset_physics_interpolation()


func _ready() -> void:
	if _body_mesh == null:
		_body_mesh = MannequinMesh.build(MannequinSpec.ALL_PARTS)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = _COLOR
	var body: MeshInstance3D = MeshInstance3D.new()
	body.mesh = _body_mesh
	body.material_override = material
	body.rotation.x = -0.25
	add_child(body)
	for side: float in [-1.0, 1.0]:
		var sword: MeshInstance3D = SwordMesh.make_phantom()
		sword.position = Vector3(0.55 * side, 1.05, 0.0)
		sword.rotation = Vector3(0.2, -1.2 * side, 0.0)
		add_child(sword)


func _physics_process(delta: float) -> void:
	_progress += _POINTS_PER_SECOND * delta
	var point: int = int(_progress)
	if point >= _path.size() - 1:
		queue_free()
		return
	var from: Vector3 = global_position
	global_position = _path[point].lerp(_path[point + 1], _progress - point)
	var step: Vector3 = global_position - from
	step.y = 0.0
	if step.length_squared() < 0.0004:
		return
	var direction: Vector3 = step.normalized()
	look_at(global_position + direction, Vector3.UP)
	if _cuts.strip(self, from, global_position, _HALF_WIDTH, _hit, direction) > 0:
		SlashFlash.along(Level.of(self), global_position + Vector3.UP, direction.cross(Vector3.UP) + Vector3.UP * randf_range(-0.6, 0.6), _HALF_WIDTH * 2.4)
