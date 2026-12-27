class_name WorldGate
extends Node3D
## Base script for something in the way that a school of moves opens: thorns,
## a boulder, a seal, the river.
##
## Stand by it for a moment. With a move of its school it opens. Without one
## it costs a key. A gate overrides _build() for its looks and _open() for
## what happens when it gives way.

## School value for a gate that only a key opens.
const KEY_ONLY: int = -1
const _STAND_SECONDS: float = 1.4
const _WORLD_LAYER: int = 1

@export var title: String = "Thorns"
@export var school: int = Schools.School.FIRE
@export var reach: float = 4.6

var is_open: bool = false
var player: PlayerController
var map: WorldMap

var _stood: float = 0.0
var _body: StaticBody3D


func _ready() -> void:
	_build()
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if is_open or player == null or map == null:
		return
	if not EnemyAttacks.is_in_circle(player.global_position, global_position, reach, 4.0):
		_stood = maxf(_stood - delta, 0.0)
		return
	if not has_school() and map.keys <= 0:
		map.show_hint("%s  ·  %s" % [title.to_upper(), _get_need()])
		return
	_stood += delta
	map.show_hint("%s  ·  %s" % [title.to_upper(), _get_means()], _stood / _STAND_SECONDS)
	if _stood >= _STAND_SECONDS:
		if not has_school():
			map.use_key()
		open()


## True if the player holds a move of the gate's school.
func has_school() -> bool:
	return school != KEY_ONLY and not player.loadout.get_school_abilities(school).is_empty()


func open() -> void:
	is_open = true
	if _body != null:
		var area: AABB = AABB(global_position - Vector3(4.0, 1.0, 4.0), Vector3(8.0, 6.0, 8.0))
		_body.queue_free()
		_body = null
		HordeSim.find(self).nav.queue_resample(area)
	GameEvents.camera_shake_requested.emit(0.3)
	_open()


## Makes the gate solid: a box standing on the ground.
func add_block(size: Vector3) -> void:
	_body = StaticBody3D.new()
	_body.collision_layer = _WORLD_LAYER
	_body.collision_mask = 0
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = box
	collider.position.y = size.y * 0.5
	_body.add_child(collider)
	add_child(_body)


func add_part(mesh: Mesh, at: Vector3, material: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.rotation = turn
	add_child(part)
	return part


func _get_need() -> String:
	if school == KEY_ONLY:
		return "Locked. An adventurer may carry the key."
	return "Needs a %s move or a key" % Schools.name_of(school)


func _get_means() -> String:
	if has_school():
		return "Your %s opens it" % Schools.name_of(school)
	return "Opening with a key"


func _connect() -> void:
	player = PlayerController.find(self)
	map = WorldMap.find(self)
	if map != null:
		map.gates.append(self)


## Override. Builds the look of the gate.
func _build() -> void:
	pass


## Override. What it looks like when it gives way.
func _open() -> void:
	pass
