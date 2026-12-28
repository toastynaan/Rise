class_name SmashField
extends Node3D
## Many small things of one kind that break at a touch: urns, crates, skulls,
## crystals, lamps. The player runs right through them, a thrown enemy breaks
## them, and so does any blast. Nobody bumps into them, so they never slow a
## run down.
##
##   var urns: SmashField = SmashField.new()
##   urns.mesh = urn_mesh
##   urns.material = WorldLook.make_stone(...)
##   urns.places = [Transform3D(...), ...]
##   world.add(urns, "Urns")
##   urns.broke.connect(func(place: Vector3) -> void: ...)
##
## All of them are one draw call. A few hundred in one field are fine.

## A thing broke. It may start something of its own there.
signal broke(place: Vector3)

const _GONE: Transform3D = Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
const _LOOKUP: float = 4.0

var mesh: Mesh
var material: Material
## A second mesh in the same place, for a part that shines. May be null.
var glow_mesh: Mesh
var glow_material: Material
var places: Array[Transform3D] = []
## How close the player has to come, and how high above it they may be.
var touch: float = 1.0
var tall: float = 1.8
## A blast weaker than this does nothing.
var force: float = 3.0
var chunks: int = 3
var chunk_size: float = 0.35
var dust_color: Color = Color(0.7, 0.66, 0.6)
var sound: StringName = &"impact"
## Experience it leaves.
var find: int = 1

var broken_count: int = 0

## Where enemies fly right now, and on which tick that was found out.
static var _thrown: PackedVector3Array = PackedVector3Array()
static var _thrown_tick: int = -1

var _stands: PackedByteArray = PackedByteArray()
var _lookup: Dictionary = {}
var _batches: Array[MultiMesh] = []
var _player: PlayerController
var _horde: HordeSim


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	_stands.resize(places.size())
	_stands.fill(1)
	for index in places.size():
		_lookup.get_or_add(_get_square(places[index].origin), []).append(index)
	_add_batch(mesh, material)
	if glow_mesh != null:
		_add_batch(glow_mesh, glow_material)
	_connect.call_deferred()


func _physics_process(_delta: float) -> void:
	if _horde == null or not _horde.is_running():
		return
	_break_near(_player.global_position, touch, tall, _player.velocity)
	if Engine.get_physics_frames() % 6 == 0:
		_check_thrown()


## Called by Destruction.blast().
func try_break(origin: Vector3, radius: float, blast_force: float) -> bool:
	if blast_force < force:
		return false
	return _break_near(origin, radius + 0.4, radius + 2.0, Vector3.ZERO) > 0


func _connect() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)


func _check_thrown() -> void:
	# All fields look on the same tick, so the swarm is searched only once.
	if _thrown_tick != Engine.get_physics_frames():
		_thrown_tick = Engine.get_physics_frames()
		_thrown.clear()
		for index in _horde.query_circle(_player.global_position, 30.0):
			if _horde.bodies.has(index, HordeBodies.Flag.FLYING):
				_thrown.append(_horde.get_agent_position(index))
	for place in _thrown:
		_break_near(place, touch, tall, Vector3.ZERO)


func _break_near(place: Vector3, reach: float, height: float, push: Vector3) -> int:
	var count: int = 0
	var low: Vector2i = _get_square(place - Vector3(reach, 0.0, reach))
	var high: Vector2i = _get_square(place + Vector3(reach, 0.0, reach))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			for index: int in _lookup.get(Vector2i(x, z), []):
				var gap: Vector3 = places[index].origin - place
				if _stands[index] == 1 and absf(gap.y) < height and Vector2(gap.x, gap.z).length() < reach:
					_break(index, push)
					count += 1
	return count


func _break(index: int, push: Vector3) -> void:
	_stands[index] = 0
	broken_count += 1
	for batch in _batches:
		batch.set_instance_transform(index, _GONE)
	var foot: Vector3 = places[index].origin
	for n in chunks:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3.ONE * chunk_size * randf_range(0.6, 1.2)
		var piece: MeshInstance3D = MeshInstance3D.new()
		piece.mesh = box
		piece.material_override = material
		add_child(piece)
		piece.global_position = foot + Vector3(randf_range(-0.3, 0.3), randf_range(0.2, 0.8), randf_range(-0.3, 0.3))
		WallChunk.launch(piece, foot - push.normalized() * 0.6, 4.0 + push.length() * 0.5, 10.0)
	DustClouds.puff(self, foot + Vector3.UP * 0.5, 0.6, dust_color)
	Sfx.play(sound)
	if find > 0:
		var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
		if orbs != null:
			orbs.add_burst(foot, find, 1)
	broke.emit(foot)


func _get_square(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / _LOOKUP), floori(place.z / _LOOKUP))


func _add_batch(shape: Mesh, look: Material) -> void:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = shape
	batch.instance_count = places.size()
	for n in places.size():
		batch.set_instance_transform(n, places[n])
	_batches.append(batch)
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = look
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
