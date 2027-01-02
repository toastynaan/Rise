class_name FrozenGround
extends MeshInstance3D
## Ground that ice broke open. It stays a while and closes by itself. Visual only.
##
##   FrozenGround.split(self, from, to, 0.9, 0.24, 1.2)    half its width, seconds it
##                                                         takes to run there, and stays
##   FrozenGround.crater(self, place, 1.1, 1.2)            a round one
##   ground.stop()                                         it runs no further
##
## Both return null when there are too many already.

const _SHADER: Shader = preload("res://schools/water/shared/frozen_ground.gdshader")
const _ROOM: float = 1.15
## As in the shader.
const _DEEP: float = 1.2
const _COOLS: float = 0.55
const _CLOSES: float = 0.7
const _GROUP: String = "frozen_ground"
## With more than this many at once, new ones are left out.
const _MOST: int = 24

static var _look: ShaderMaterial

var _opening: Tween


static func split(source: Node, from: Vector3, to: Vector3, half_width: float, runs_for: float, stays: float) -> FrozenGround:
	var way: Vector3 = (to - from).slide(Vector3.UP)
	if way.length() < 0.5:
		return crater(source, to, half_width, stays)
	var half_size: Vector2 = Vector2(half_width, way.length() * 0.5 + half_width * 0.5)
	return _open(source, (from + to) * 0.5, Basis.looking_at(way.normalized()), half_size, runs_for, stays)


static func crater(source: Node, place: Vector3, radius: float, stays: float, runs_for: float = 0.0) -> FrozenGround:
	return _open(source, place, Basis(Vector3.UP, randf() * TAU), Vector2(radius, radius), runs_for, stays)


static func _open(source: Node, place: Vector3, turn: Basis, half_size: Vector2, runs_for: float, stays: float) -> FrozenGround:
	if source.get_tree().get_node_count_in_group(_GROUP) >= _MOST:
		return null
	if _look == null:
		_look = ShaderMaterial.new()
		_look.shader = _SHADER
		_look.render_priority = -2
	var ground: FrozenGround = FrozenGround.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(half_size.x * _ROOM, _DEEP, half_size.y * _ROOM) * 2.0
	ground.mesh = box
	ground.material_override = _look
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	ground.add_to_group(_GROUP)
	ground.set_instance_shader_parameter(&"half_size", half_size)
	ground.set_instance_shader_parameter(&"own", randf())
	ground.set_instance_shader_parameter(&"gone", 0.0)
	ground.set_instance_shader_parameter(&"glow", 1.0)
	ground.set_instance_shader_parameter(&"opened", 0.0 if runs_for > 0.0 else 1.0)
	Level.of(source).add_child(ground)
	var horde: HordeSim = HordeSim.find(source)
	if horde != null:
		place.y = horde.nav.height_at(place)
	ground.global_transform = Transform3D(GroundTilt.get_basis(source, place) * turn, place)
	ground._run(runs_for, stays)
	return ground


func stop() -> void:
	if _opening != null:
		_opening.kill()


func _run(runs_for: float, stays: float) -> void:
	if runs_for > 0.0:
		_opening = create_tween()
		_opening.tween_method(_put.bind(&"opened"), 0.0, 1.0, runs_for)
	create_tween().tween_method(_put.bind(&"glow"), 1.0, 0.0, _COOLS).set_delay(runs_for)
	var tween: Tween = create_tween()
	tween.tween_method(_put.bind(&"gone"), 0.0, 1.0, _CLOSES).set_delay(runs_for + stays)
	tween.tween_callback(queue_free)


func _put(share: float, key: StringName) -> void:
	set_instance_shader_parameter(key, share)
