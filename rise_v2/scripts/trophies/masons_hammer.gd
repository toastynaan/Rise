extends TrophyPower
## Mason's Hammer. A broken wall throws its chunks once more for each one,
## away from the player. In the forest a felled tree throws splinters.

const _LOOK_GAP: float = 0.5
const _FORCE: float = 17.0
## Extra chunks from one wall at most.
const _MOST_CHUNKS: int = 60
const _SPLINTERS: int = 3
const _MOST_SPLINTERS: int = 9
const _SPLINTER_DAMAGE: float = 30.0

var _wait: float = 0.0


func _ready() -> void:
	var trees: ForestTrees = ForestTrees.find(self)
	if trees != null:
		trees.felled.connect(_throw_splinters)


func _physics_process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = _LOOK_GAP
	for node in get_tree().get_nodes_in_group(BreakableWall.WALL_GROUP):
		var wall: BreakableWall = node as BreakableWall
		if wall != null and not wall.is_broken() and not wall.broken.is_connected(_throw_more):
			wall.broken.connect(_throw_more.bind(wall))


func _throw_more(wall: BreakableWall) -> void:
	var mesh: BoxMesh = _make_chunk(wall)
	for n in mini(wall.chunks.x * wall.chunks.y * wall.chunks.z * count, _MOST_CHUNKS):
		var chunk: MeshInstance3D = MeshInstance3D.new()
		chunk.mesh = mesh
		wall.add_child(chunk)
		chunk.position = Vector3(randf_range(-0.5, 0.5) * wall.size.x, randf_range(0.1, 1.0) * wall.size.y, 0.0)
		WallChunk.launch(chunk, player.global_position, _FORCE, wall.chunk_damage)


func _throw_splinters(foot: Vector3) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.22, 1.3, 0.22)
	box.material = ForestLook.get_bark()
	for n in mini(_SPLINTERS * count, _MOST_SPLINTERS):
		var chunk: MeshInstance3D = MeshInstance3D.new()
		chunk.mesh = box
		Level.of(self).add_child(chunk)
		chunk.global_position = foot + Vector3(randf_range(-0.6, 0.6), randf_range(0.6, 3.0), randf_range(-0.6, 0.6))
		WallChunk.launch(chunk, player.global_position, _FORCE, _SPLINTER_DAMAGE)


func _make_chunk(wall: BreakableWall) -> BoxMesh:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = wall.color
	material.roughness = 1.0
	var box: BoxMesh = BoxMesh.new()
	box.size = wall.size / Vector3(wall.chunks) * 0.8
	box.material = material
	return box
