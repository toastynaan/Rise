class_name GravesView
extends Node3D
## Draws the graves: a dug hole with a violet light in it, the earth
## thrown up around it, a crooked stone and old bones.
##
## Made by Graves. The hole is a flat sheet with shaders/pit.gdshader.

const _CAPACITY: int = 40
const _SHEET_HEIGHT: float = 0.06
const _GREAT_SCALE: float = 1.55
const _LIGHT: Color = Color(0.5, 0.18, 0.95)
const _STONE: Color = Color(0.30, 0.30, 0.33)
## Half the width and length of the hole. The shader has the same numbers.
const _HALF: Vector2 = Vector2(0.42, 0.95)

var _graves: Graves
var _holes: MultiMesh
var _mounds: MultiMesh


func _ready() -> void:
	_graves = get_parent() as Graves
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = _HALF * 2.6
	var hole: ShaderMaterial = ShaderMaterial.new()
	hole.shader = preload("res://shaders/pit.gdshader")
	hole.set_shader_parameter("half_size", _HALF)
	_holes = PooledBatch.add_to(self, sheet, hole, _CAPACITY, false)
	var earth: ShaderMaterial = ShaderMaterial.new()
	earth.shader = preload("res://shaders/bone_prop.gdshader")
	_mounds = PooledBatch.add_to(self, _make_mound(), earth, _CAPACITY, true)


func _process(_delta: float) -> void:
	var written: int = mini(_graves.all.size(), _CAPACITY)
	for n in written:
		var grave: Grave = _graves.all[n]
		var openness: float = grave.get_openness()
		var size: float = _GREAT_SCALE if grave.is_great else 1.0
		var turn: Basis = Basis(Vector3.UP, grave.yaw)
		var light: Color = _LIGHT
		if grave.taint != Status.Kind.NONE:
			light = Status.COLORS[grave.taint]
		_holes.set_instance_transform(n, Transform3D(turn.scaled(Vector3.ONE * size), grave.position + Vector3.UP * _SHEET_HEIGHT))
		_holes.set_instance_color(n, light.srgb_to_linear())
		_holes.set_instance_custom_data(n, Color(openness, 0.0, 0.0, 0.0))
		# The heap grows out of the floor as the hole opens.
		_mounds.set_instance_transform(n, Transform3D(turn.scaled(Vector3(size, maxf(size * openness, 0.01), size)), grave.position))
		_mounds.set_instance_color(n, Color(1.0, 1.0, 1.0, 0.12))
	_holes.visible_instance_count = written
	_mounds.visible_instance_count = written


static func _make_mound() -> Mesh:
	var pieces: MeshPieces = MeshPieces.new()
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 7
	# Clods all around the edge, more of them along one side.
	for n in 34:
		var angle: float = TAU * n / 34.0
		var side: Vector2 = Vector2(cos(angle), sin(angle))
		var edge: Vector2 = side / maxf(absf(side.x) / (_HALF.x + 0.1), absf(side.y) / (_HALF.y + 0.1))
		var bulk: float = random.randf_range(0.13, 0.24)
		if side.x > 0.2:
			bulk *= 1.6
			edge.x += 0.1
		pieces.box(Vector3(edge.x, bulk * 0.2, edge.y), Vector3(bulk * 1.3, bulk, bulk * 1.2), BoneShapes.EARTH * random.randf_range(0.8, 1.2), Vector3(random.randf(), random.randf() * 3.0, random.randf()))
	# The stone at the head, leaning.
	pieces.box(Vector3(0.0, 0.38, -1.2), Vector3(0.52, 0.8, 0.13), _STONE, Vector3(0.14, 0.12, 0.1))
	pieces.box(Vector3(-0.08, 0.8, -1.14), Vector3(0.36, 0.14, 0.12), _STONE, Vector3(0.14, 0.12, 0.1))
	pieces.glow = 0.9
	pieces.box(Vector3(-0.03, 0.5, -1.115), Vector3(0.035, 0.3, 0.02), SummonLooks.GLOW, Vector3(0.14, 0.12, 0.1))
	pieces.box(Vector3(-0.04, 0.56, -1.105), Vector3(0.17, 0.035, 0.02), SummonLooks.GLOW, Vector3(0.14, 0.12, 0.1))
	pieces.glow = 0.0
	BoneShapes.add_skull(pieces, Vector3(0.62, 0.2, 0.35), 0.95)
	pieces.bone(Vector3(0.5, 0.17, -0.5), Vector3(0.75, 0.13, -0.1), 0.026, BoneShapes.BONE)
	pieces.bone(Vector3(-0.62, 0.08, 0.3), Vector3(-0.5, 0.1, 0.75), 0.026, BoneShapes.BONE)
	return pieces.commit()
