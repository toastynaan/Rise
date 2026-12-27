class_name KeyDrop
extends Node3D
## A key an adventurer carried. Walk over it to take it. See WorldMap.

const _REACH: float = 2.0
const _COLOR: Color = Color(1.0, 0.85, 0.4)


static func spawn(level: Node, place: Vector3) -> KeyDrop:
	var drop: KeyDrop = KeyDrop.new()
	level.add_child(drop)
	drop.global_position = place
	return drop


func _ready() -> void:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = 0.14
	ring.outer_radius = 0.24
	_add_part(ring, Vector3(0.0, 1.5, 0.0), Vector3(PI * 0.5, 0.0, 0.0))
	var stem: BoxMesh = BoxMesh.new()
	stem.size = Vector3(0.09, 0.62, 0.09)
	_add_part(stem, Vector3(0.0, 1.0, 0.0), Vector3.ZERO)
	var tooth: BoxMesh = BoxMesh.new()
	tooth.size = Vector3(0.26, 0.09, 0.08)
	_add_part(tooth, Vector3(0.13, 0.76, 0.0), Vector3.ZERO)
	add_child(LightBeam.make(_COLOR))


func _process(delta: float) -> void:
	rotate_y(delta * 1.6)


func _physics_process(_delta: float) -> void:
	var player: PlayerController = PlayerController.find(self)
	if player == null or not EnemyAttacks.is_in_circle(player.global_position, global_position, _REACH, 2.5):
		return
	WorldMap.find(self).add_key()
	Sfx.play(&"chest")
	queue_free()


func _add_part(mesh: Mesh, at: Vector3, turn: Vector3) -> void:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = ForestLook.make_glow(_COLOR, 1.8)
	part.position = at
	part.rotation = turn
	add_child(part)
