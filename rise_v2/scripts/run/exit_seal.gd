class_name ExitSeal
extends Node3D
## The way up to the next floor. Sealed until the floor guardian dies.
## Stepping onto it once it is open ends the run with an escape.
##
## Add to the guardian chamber as a Node3D named "ExitSeal". The disc and
## light are built in code.

@export var radius: float = 2.6
@export var sealed_color: Color = Color(0.5, 0.12, 0.12)
@export var open_color: Color = Color(1.0, 0.85, 0.45)

var _run: RunDirector
var _player: PlayerController
var _is_open: bool = false
var _material: StandardMaterial3D = StandardMaterial3D.new()
var _light: OmniLight3D


func _ready() -> void:
	_build()
	_connect.call_deferred()


func _physics_process(_delta: float) -> void:
	if _run == null or _player == null:
		return
	if not _is_open and _run.is_exit_open():
		_is_open = true
		_set_color(open_color, 3.0)
	if _is_open and _player.global_position.distance_to(global_position) <= radius:
		_run.escape()


func _connect() -> void:
	_run = RunDirector.find(self)
	_player = get_tree().get_first_node_in_group("player") as PlayerController


func _set_color(new_color: Color, energy: float) -> void:
	_material.albedo_color = new_color
	_material.emission = new_color
	_material.emission_energy_multiplier = energy
	_light.light_color = new_color
	_light.light_energy = energy


func _build() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.12
	_material.emission_enabled = true
	disc.material = _material
	var mesh: MeshInstance3D = MeshInstance3D.new()
	mesh.mesh = disc
	mesh.position = Vector3.UP * 0.06
	add_child(mesh)
	_light = OmniLight3D.new()
	_light.position = Vector3.UP * 2.5
	_light.omni_range = 14.0
	add_child(_light)
	_set_color(sealed_color, 0.8)
