class_name StarMirror
extends BreakPiece
## A tall mirror in a frame of gold that shows another sky. It shatters when
## somebody runs through it or hits it, and its shards cut the swarm around it.
##
## Its origin is the middle of its foot, and it looks along z.

const _FORCE: float = 4.0
const _REACH: float = 4.0
const _SHARE: float = 0.45
const _SHARDS: int = 9
const _TOUCH: float = 0.7

static var _frame: ArrayMesh
static var _glass: ShaderMaterial

var _pane: MeshInstance3D
var _player: PlayerController


func _init() -> void:
	size = Vector3(2.7, 4.8, 0.5)
	break_force = _FORCE
	is_solid = false
	dust_color = Color(0.70, 0.86, 1.0)


func _ready() -> void:
	material = AstralLook.get_gold()
	if _frame == null:
		_frame = _make_frame()
	whole_mesh = _frame
	super()
	set_physics_process(true)
	(func() -> void: _player = PlayerController.find(self)).call_deferred()


func _build_chunk_meshes() -> void:
	super()
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(size.x - 0.4, size.y - 0.75)
	_pane = MeshInstance3D.new()
	_pane.mesh = quad
	_pane.material_override = get_glass()
	_pane.position.y = size.y * 0.5 + 0.05
	add_child(_pane)


func _physics_process(delta: float) -> void:
	if _is_broken:
		super(delta)
		return
	if _player != null and _distance_to(_player.global_position + Vector3.UP) < _TOUCH:
		_break_apart(_player.global_position - _player.velocity.normalized(), 6.0 + _player.velocity.length() * 0.5)


static func get_glass() -> ShaderMaterial:
	if _glass == null:
		_glass = ShaderMaterial.new()
		_glass.shader = preload("res://shaders/astral_mirror.gdshader")
	return _glass


## Shards instead of blocks.
func _throw_pieces(origin: Vector3, force: float) -> void:
	set_physics_process(false)
	_visual.hide()
	_pane.hide()
	for n in _SHARDS:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(randf_range(0.3, 0.9), randf_range(0.4, 1.3), 0.06)
		var shard: MeshInstance3D = MeshInstance3D.new()
		shard.mesh = box
		shard.material_override = get_glass()
		add_child(shard)
		shard.position = Vector3(randf_range(-0.4, 0.4) * size.x, randf_range(0.1, 0.9) * size.y, 0.0)
		WallChunk.launch(shard, origin, force + 3.0, 40.0)
	for side: float in [-1.0, 1.0]:
		RockPieces.throw(self, to_global(Vector3(side * size.x * 0.5, 1.6, 0.0)), 0.6, 2, Vector3.ZERO, material)
	Crush.line(self, global_position, global_position, _REACH, _SHARE, &"mirror_shards", {}, 6.0)
	BlastRing.spawn(Level.of(self), global_position, _REACH, dust_color)
	Sfx.play(&"arrow")


static func _make_frame() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var wide: float = 2.7
	var high: float = 4.8
	blocks.add_box(Vector3(0.0, 0.10, 0.0), Vector3(wide * 1.12, 0.5, 0.9))
	blocks.add_box(Vector3(0.0, high - 0.15, 0.0), Vector3(wide * 1.04, 0.3, 0.44))
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * (wide * 0.5 - 0.11), high * 0.5, 0.0), Vector3(0.24, high, 0.36))
		blocks.add_box(Vector3(side * 0.42, high + 0.22, 0.0), Vector3(0.95, 0.22, 0.3), Basis(Vector3.BACK, -side * 0.45))
	return blocks.make()
