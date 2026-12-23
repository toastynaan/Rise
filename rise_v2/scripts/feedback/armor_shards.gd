class_name ArmorShards
extends Node3D
## A few plates of armor that fly off a heavy enemy when a side opens.
##
## Made in code with ArmorShards.burst(). It frees itself when done.
## Visual only. Removing it changes nothing about gameplay.

const GROUP: StringName = &"armor_shards"
const _MOST_AT_ONCE: int = 10
const _PLATES: int = 5
const _LIFETIME: float = 1.3
const _GRAVITY: float = 22.0
const _COLOR: Color = Color(0.42, 0.44, 0.5)

static var _mesh: BoxMesh

var _velocities: Array[Vector3] = []
var _spins: Array[Vector3] = []
var _floor: float = 0.0
var _time_left: float = _LIFETIME


## Throws plates from `position` along `direction`. `size` is the body's.
static func burst(level: Node, position: Vector3, direction: Vector3, size: float) -> void:
	if level.get_tree().get_nodes_in_group(GROUP).size() >= _MOST_AT_ONCE:
		return
	var shards: ArmorShards = ArmorShards.new()
	shards.add_to_group(GROUP)
	level.add_child(shards)
	shards.global_position = position
	shards._throw(direction, size)
	Sfx.play(&"impact", -6.0)


func _throw(direction: Vector3, size: float) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_floor = -1.15 * size
	for n in _PLATES:
		var plate: MeshInstance3D = MeshInstance3D.new()
		plate.mesh = _get_mesh()
		plate.scale = Vector3.ONE * size * randf_range(0.5, 1.0)
		plate.position = direction * 0.3 * size + Vector3(randf_range(-0.2, 0.2), randf_range(-0.3, 0.3), randf_range(-0.2, 0.2)) * size
		add_child(plate)
		_velocities.append(direction * randf_range(2.0, 6.0) + Vector3(randf_range(-2.5, 2.5), randf_range(3.0, 7.0), randf_range(-2.5, 2.5)))
		_spins.append(Vector3(randf_range(-9.0, 9.0), randf_range(-9.0, 9.0), randf_range(-9.0, 9.0)))


func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
		return
	for n in get_child_count():
		var plate: MeshInstance3D = get_child(n) as MeshInstance3D
		if plate.position.y <= _floor and _velocities[n].y < 0.0:
			continue
		_velocities[n].y -= _GRAVITY * delta
		plate.position += _velocities[n] * delta
		plate.rotation += _spins[n] * delta


static func _get_mesh() -> BoxMesh:
	if _mesh == null:
		_mesh = BoxMesh.new()
		_mesh.size = Vector3(0.34, 0.26, 0.05)
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.albedo_color = _COLOR
		material.metallic = 0.7
		material.roughness = 0.35
		_mesh.material = material
	return _mesh
