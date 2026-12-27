class_name WorldPlace
extends Node3D
## Base script for a place that gives something once a run: a shrine, a
## grave, an altar.
##
## A beam of light stands over it until it is used. The player finds it by
## coming near, which puts it on the small map. A place overrides
## _build() for its looks and _on_near() for what happens there, and calls
## spend() when it has given what it had.

signal spent

@export var title: String = "Shrine"
@export var color: Color = Color(1.0, 0.8, 0.4)
## The player finds the place this close, in meters.
@export var find_radius: float = 24.0
## _on_near() runs while the player is this close.
@export var near_radius: float = 3.0

var is_found: bool = false
var is_spent: bool = false

var player: PlayerController
var map: WorldMap
var beam: LightBeam


func _ready() -> void:
	beam = LightBeam.make(color)
	add_child(beam)
	_build()
	_connect.call_deferred()


func _physics_process(delta: float) -> void:
	if player == null or is_spent:
		return
	var gap: Vector3 = (player.global_position - global_position).slide(Vector3.UP)
	if not is_found and gap.length() <= find_radius:
		_find()
	if gap.length() <= near_radius:
		_on_near(delta)
	else:
		_on_away(delta)


## The place has given what it had.
func spend() -> void:
	is_spent = true
	beam.fade_out()
	BlastRing.spawn(Level.of(self), global_position, 4.0, color)
	Sfx.play(&"chest")
	spent.emit()


func _connect() -> void:
	player = PlayerController.find(self)
	map = WorldMap.find(self)
	if map != null:
		map.places.append(self)


func _find() -> void:
	is_found = true
	GameEvents.announced.emit("FOUND  ·  " + title.to_upper())


## Override. Builds the look of the place.
func _build() -> void:
	pass


## Override. Runs every tick while the player stands at the place.
func _on_near(_delta: float) -> void:
	pass


## Override. Runs every tick while the player is elsewhere.
func _on_away(_delta: float) -> void:
	pass


## A block of rock, for the simple shapes the places are made of.
func add_stone(size: Vector3, at: Vector3, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	return add_part(box, at, ForestLook.get_rock(), turn)


func add_part(mesh: Mesh, at: Vector3, material: Material, turn: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = at
	part.rotation = turn
	add_child(part)
	return part


func add_light(height: float, reach: float = 9.0, energy: float = 2.0) -> OmniLight3D:
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position.y = height
	add_child(light)
	return light
