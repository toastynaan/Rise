class_name Chest
extends Node3D
## A chest. Walking up to it opens it and shows three trophies, of which the
## player takes one. See LevelUpFlow.offer_chest().
##
## Place one in a level as a Node3D with this script, or make one in code
## with Chest.spawn(). Mini-bosses drop one, and the floor hides some
## behind breakable walls. The box and its glow are built in code.

const GROUP: String = "chests"

@export var open_radius: float = 2.2
@export var color: Color = Color(1.0, 0.72, 0.2)

var _is_open: bool = false
var _player: PlayerController
var _box: MeshInstance3D


static func spawn(level: Node, position: Vector3) -> Chest:
	var chest: Chest = Chest.new()
	level.add_child(chest)
	chest.global_position = position
	return chest


func _ready() -> void:
	add_to_group(GROUP)
	_build()
	_connect.call_deferred()


func _process(delta: float) -> void:
	_box.rotate_y(delta * 0.8)


func _physics_process(_delta: float) -> void:
	if _is_open or _player == null:
		return
	if EnemyAttacks.is_in_circle(_player.global_position, global_position, open_radius, 2.5):
		_open()


## Someone else opened it first. See AdventurerParty.
func take_away() -> void:
	_is_open = true
	BlastRing.spawn(Level.of(self), global_position, 2.5)
	queue_free()


func _open() -> void:
	_is_open = true
	Sfx.play(&"chest")
	BlastRing.spawn(Level.of(self), global_position, 2.5)
	_player.level_up.offer_chest()
	queue_free()


func _connect() -> void:
	_player = PlayerController.find(self)


func _build() -> void:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.6
	var shape: BoxMesh = BoxMesh.new()
	shape.size = Vector3(1.1, 0.8, 0.8)
	shape.material = material
	_box = MeshInstance3D.new()
	_box.mesh = shape
	_box.position.y = 0.9
	add_child(_box)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = 2.0
	light.omni_range = 6.0
	light.position.y = 1.4
	add_child(light)
