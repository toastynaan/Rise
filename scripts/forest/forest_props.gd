class_name ForestProps
extends Node3D
## The small things that break at a touch: fences, crates, gravestones,
## giant mushrooms and the lanterns along the paths. The player runs right through them, a thrown enemy
## breaks them, and so does any blast. A mushroom also throws back everyone
## around it.
##
## Nobody bumps into them, so they never slow a run down. Each kind is one
## batch. What there is, is written by tools/build_forest.gd: `places` holds
## x, turn and z.

enum Kind { FENCE, CRATE, GRAVESTONE, MUSHROOM, LANTERN }

const _WOOD: Color = Color(0.40, 0.31, 0.23)
const _CRATE_WOOD: Color = Color(0.49, 0.38, 0.27)
const _STEM: Color = Color(0.70, 0.64, 0.53)
const _CAP: Color = Color(0.43, 0.27, 0.19)
const _STONE: Color = Color(0.52, 0.50, 0.46)
const _DUST: Color = Color(0.58, 0.52, 0.42)
const _SPORES: Color = Color(0.72, 0.58, 0.38)
const _GONE: Transform3D = Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
const _LOOKUP: float = 4.0
## How close the player has to come, and how high above it they may be.
const _TOUCH: float = 1.0
const _TALL: float = 1.7
const _BLAST_FORCE: float = 3.0
const _FIND: Array[int] = [1, 3, 2, 1, 2]
const _SPORE_REACH: float = 3.6
const _SPORE_DAMAGE: float = 14.0
const _SPORE_FORCE: float = 9.0

@export var places: PackedVector3Array = PackedVector3Array()
@export var kinds: PackedInt32Array = PackedInt32Array()
@export var ground: GroundHeights

var broken_count: int = 0

## For each prop, whether it still stands.
var _stands: PackedByteArray = PackedByteArray()
var _slots: PackedInt32Array = PackedInt32Array()
var _lookup: Dictionary = {}
## For each kind, its batches. A mushroom and a lantern have two.
var _batches: Array[Array] = []
var _player: PlayerController
var _horde: HordeSim


func _ready() -> void:
	add_to_group(BreakableWall.WALL_GROUP)
	_stands.resize(places.size())
	_stands.fill(1)
	_slots.resize(places.size())
	for index in places.size():
		var square: Vector2i = _get_square(places[index])
		_lookup.get_or_add(square, PackedInt32Array())
		_lookup[square].append(index)
	_batches = [
		[_add_batch(Kind.FENCE, PropShapes.make_fence(), ForestLook.get_flat(_WOOD, ForestLook.WOOD))],
		[_add_batch(Kind.CRATE, PropShapes.make_crate(), ForestLook.get_flat(_CRATE_WOOD, ForestLook.PLANKS))],
		[_add_batch(Kind.GRAVESTONE, PropShapes.make_gravestone(), ForestLook.get_cracked_rock())],
		[_add_batch(Kind.MUSHROOM, PropShapes.make_mushroom_stem(), ForestLook.get_flat(_STEM)), _add_batch(Kind.MUSHROOM, PropShapes.make_mushroom_cap(), ForestLook.get_flat(_CAP))],
		[_add_batch(Kind.LANTERN, PropShapes.make_lantern_post(), ForestLook.get_flat(_WOOD, ForestLook.WOOD)), _add_batch(Kind.LANTERN, PropShapes.make_lantern_light(), ForestLook.make_glow(ForestLook.GOLD, 2.2))]]
	_connect.call_deferred()


func _physics_process(_delta: float) -> void:
	if _horde == null or not _horde.is_running():
		return
	_break_near(_player.global_position, _TOUCH, _player.velocity)
	if Engine.get_physics_frames() % 5 == 0:
		_check_thrown()


## Called by Destruction.blast(). Breaks everything the blast reaches.
func try_break(origin: Vector3, radius: float, force: float) -> bool:
	if force < _BLAST_FORCE:
		return false
	return _break_near(origin, radius + 0.4, Vector3.ZERO) > 0


func _connect() -> void:
	_player = PlayerController.find(self)
	_horde = HordeSim.find(self)


func _check_thrown() -> void:
	var agents: HordeAgents = _horde.agents
	for index in agents.count:
		if agents.body_flags[index] != 0 and _horde.bodies.has(index, HordeBodies.Flag.FLYING):
			_break_near(agents.positions[index], 0.8, Vector3.ZERO)


## `push` is how fast the thing that touches them goes. Zero for a blast.
func _break_near(place: Vector3, reach: float, push: Vector3) -> int:
	var count: int = 0
	var low: Vector2i = _get_square(place - Vector3(reach, 0.0, reach))
	var high: Vector2i = _get_square(place + Vector3(reach, 0.0, reach))
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			for index: int in _lookup.get(Vector2i(x, z), PackedInt32Array()):
				if _stands[index] == 0 or Vector2(places[index].x - place.x, places[index].z - place.z).length() > reach:
					continue
				if absf(ground.get_height(places[index]) + 0.5 - place.y) < _TALL + reach * 0.5:
					_break(index, place, push)
					count += 1
	return count


func _break(index: int, from: Vector3, push: Vector3) -> void:
	_stands[index] = 0
	broken_count += 1
	var kind: Kind = kinds[index] as Kind
	for batch: MultiMesh in _batches[kind]:
		batch.set_instance_transform(_slots[index], _GONE)
	var middle: Vector3 = ground.put(places[index]) + Vector3.UP * 0.6
	_throw(kind, middle, from, push)
	var orbs: XpOrbs = get_tree().get_first_node_in_group(XpOrbs.GROUP) as XpOrbs
	if orbs != null:
		orbs.add(middle, _FIND[kind])
	Sfx.play(&"impact", -12.0)
	if kind == Kind.MUSHROOM:
		_burst_spores(middle)


func _throw(kind: Kind, middle: Vector3, from: Vector3, push: Vector3) -> void:
	var material: Material = ForestLook.get_flat([_WOOD, _CRATE_WOOD, _STONE, _CAP, _WOOD][kind], [ForestLook.WOOD, ForestLook.PLANKS, ForestLook.PLASTER, ForestLook.PLASTER, ForestLook.WOOD][kind])
	if push == Vector3.ZERO:
		push = (middle - from).slide(Vector3.UP).normalized() * 3.0
	RockPieces.throw(self, middle, 0.55, 3, push * 0.7, material)
	DustClouds.puff(self, middle, 0.55, _DUST)


func _burst_spores(middle: Vector3) -> void:
	var hit: HitInfo = HitInfo.new()
	hit.kind = HitInfo.Kind.BLUNT
	hit.damage = _SPORE_DAMAGE
	hit.force = _SPORE_FORCE
	hit.is_secondary = true
	hit.source = &"mushroom"
	Hits.circle(self, middle, _SPORE_REACH, hit)
	DustClouds.puff(self, middle, 1.7, _SPORES)


func _get_square(place: Vector3) -> Vector2i:
	return Vector2i(floori(place.x / _LOOKUP), floori(place.z / _LOOKUP))


func _add_batch(kind: Kind, mesh: ArrayMesh, material: Material) -> MultiMesh:
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = kinds.count(kind)
	var slot: int = 0
	for index in places.size():
		if kinds[index] != kind:
			continue
		_slots[index] = slot
		batch.set_instance_transform(slot, _get_transform(index))
		slot += 1
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(node)
	return batch


## Fences follow the slope. The rest stands upright, each a little larger or
## smaller than the next.
func _get_transform(index: int) -> Transform3D:
	var turn: Basis = Basis(Vector3.UP, places[index].y)
	var size: float = 1.0
	if kinds[index] == Kind.FENCE:
		var along: Vector3 = turn.x
		var rise: float = ground.get_height(places[index] + along) - ground.get_height(places[index] - along)
		turn = turn * Basis(Vector3.BACK, atan(rise * 0.5))
	elif kinds[index] == Kind.MUSHROOM:
		size = 0.8 + 0.8 * absf(sin(index * 2.7))
	return Transform3D(turn.scaled(Vector3.ONE * size), ground.put(places[index]))
