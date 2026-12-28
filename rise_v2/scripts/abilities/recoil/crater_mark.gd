class_name CraterMark
extends Node3D
## The hole a landing leaves: a ring of broken floor slabs around a dark
## middle, which sinks away after a while. The last few are kept and used
## again. Visual only.
##
##   CraterMark.leave(self, place, radius)

const _GROUP: String = "recoil_craters"
const _MOST: int = 4
const _STAY: float = 2.6
const _SLABS: int = 11
const _FLOOR_SIZE: float = 2.0
## Seconds the gold in the cracks takes to go out.
const _EMBER_TIME: float = 1.4
const _FLOOR_SHADER: Shader = preload("res://shaders/crater_floor.gdshader")

static var _slabs: ArrayMesh


static func leave(source: Node, place: Vector3, radius: float) -> void:
	var tree: SceneTree = source.get_tree()
	var marks: Array[Node] = tree.get_nodes_in_group(_GROUP)
	var mark: CraterMark
	if marks.size() < _MOST:
		mark = CraterMark.new()
		Level.of(source).add_child(mark)
	else:
		mark = marks[0] as CraterMark
		for other: CraterMark in marks:
			if other._age > mark._age:
				mark = other
	mark._open(place, radius)


var _age: float = 0.0
var _place: Vector3
## Lies flat on the slope it is on.
var _lean: Basis = Basis.IDENTITY
var _floor: MeshInstance3D
var _paint: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	add_to_group(_GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ForceLook.make_visual(_get_slabs(), ForceLook.stone()))
	_paint.shader = _FLOOR_SHADER
	var square: PlaneMesh = PlaneMesh.new()
	square.size = Vector2.ONE * _FLOOR_SIZE
	_floor = ForceLook.make_visual(square, _paint)
	_floor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor)


func _open(place: Vector3, radius: float) -> void:
	_age = 0.0
	_place = place
	# The slabs lie well inside the reach of the blow.
	var size: Vector3 = Vector3(radius * 0.72, 1.0, radius * 0.72)
	_lean = GroundTilt.get_basis(self, place)
	global_basis = _lean * Basis(Vector3.UP, randf() * TAU).scaled_local(size)
	_paint.set_shader_parameter("seed", randf() * 20.0)
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	var up: float = minf(_age / 0.07, 1.0) - smoothstep(_STAY - 0.8, _STAY, _age) * 1.2
	global_position = _place + _lean.y * (up - 1.0) * 0.5
	_floor.position.y = 0.03 + (1.0 - up) * 0.4 if _age < _STAY - 0.8 else 0.02
	_paint.set_shader_parameter("ember", maxf(1.0 - _age / _EMBER_TIME, 0.0))
	if _age > _STAY:
		hide()


static func _get_slabs() -> ArrayMesh:
	if _slabs == null:
		var random: RandomNumberGenerator = RandomNumberGenerator.new()
		random.seed = 11
		var pieces: MeshPieces = MeshPieces.new()
		for n in _SLABS:
			var angle: float = TAU * n / _SLABS + random.randf_range(-0.1, 0.1)
			var out: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
			var size: Vector3 = Vector3(random.randf_range(0.34, 0.5), 0.16, random.randf_range(0.24, 0.36))
			pieces.box(out * random.randf_range(0.8, 0.92) + Vector3.UP * 0.12, size, Color.WHITE, Vector3(-random.randf_range(0.45, 0.8), angle, 0.0))
		_slabs = pieces.commit()
	return _slabs
