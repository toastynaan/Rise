class_name CoreAltar
extends Node3D
## The light each floor starts at. Walking up to it gives the player a power and starts
## the raid clock. On floor 1 the power is their first ability. On a
## deeper floor it is a pick from three cards of a high rarity.
##
## Add to the core room as a Node3D named "Core". The glowing mesh and
## light are built in code.
##
## When the floor collapses (the BREACH phase) it turns red.

@export var touch_radius: float = 3.2
@export var color: Color = Color(0.45, 0.8, 1.0)
@export var broken_color: Color = Color(1.0, 0.2, 0.12)

var _is_used: bool = false
var _player: PlayerController
var _material: StandardMaterial3D = StandardMaterial3D.new()
var _light: OmniLight3D
var _orb: MeshInstance3D


func _ready() -> void:
	_build()
	_connect.call_deferred()


func _process(delta: float) -> void:
	_orb.rotate_y(delta * 0.8)
	_orb.position.y = 1.9 + sin(Time.get_ticks_msec() * 0.002) * 0.12


func _physics_process(_delta: float) -> void:
	if _is_used or _player == null:
		return
	if _player.global_position.distance_to(global_position) <= touch_radius:
		_is_used = true
		_give_power()


func _give_power() -> void:
	if Ascent.take_wants_build():
		await ReadyBuild.give(_player, Ascent.depth)
	if Ascent.depth == 1:
		await _player.level_up.offer_first_ability()
	else:
		await _player.level_up.offer_core_gift(Ascent.plan)
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.start_raid()


func _connect() -> void:
	_player = PlayerController.find(self)
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase == RunDirector.Phase.BREACH:
		_set_color(broken_color)


func _set_color(new_color: Color) -> void:
	_material.albedo_color = new_color
	_material.emission = new_color
	_light.light_color = new_color


func _build() -> void:
	var shape: SphereMesh = SphereMesh.new()
	shape.radius = 0.9
	shape.height = 1.8
	shape.radial_segments = 8
	shape.rings = 4
	_material.emission_enabled = true
	_material.emission_energy_multiplier = 2.2
	shape.material = _material
	_orb = MeshInstance3D.new()
	_orb.mesh = shape
	_orb.position = Vector3.UP * 1.9
	add_child(_orb)

	_light = OmniLight3D.new()
	_light.position = Vector3.UP * 2.2
	_light.omni_range = 16.0
	_light.light_energy = 2.5
	add_child(_light)
	_set_color(color)
