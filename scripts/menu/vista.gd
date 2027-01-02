class_name Vista
extends Node3D
## The view behind the main menu: a ruined castle across a misty valley, with a
## beam of light rising out of it. Nobody stands in it.
##
## Attach to the root of scenes/menu/vista.tscn. Its "Land" is assets/menu/
## vista.glb, built by art_source/menu_vista. This script gives every part its
## material, grows the leaves (VistaLeaves), and adds the beam and the mist. The
## camera sways a little and follows the mouse, so that near and far move apart.

const _STONE: Shader = preload("res://shaders/menu/vista.gdshader")
const _GRASS: Shader = preload("res://shaders/menu/vista_grass.gdshader")
const _FALLS: Shader = preload("res://shaders/menu/vista_falls.gdshader")
const _BEAM: Shader = preload("res://shaders/menu/vista_beam.gdshader")
const _SPARK: Shader = preload("res://shaders/menu/vista_spark.gdshader")
const _MIST: Shader = preload("res://shaders/menu/vista_mist.gdshader")
## Where the beam rises: GATE and LOW in art_source/menu_vista/castle.py.
const _BEAM_FOOT: Vector3 = Vector3(25.0, 0.0, -113.5)
const _BEAM_EXTENT: Vector2 = Vector2(30.0, 150.0)
## Banks of mist: the middle of each, its width and height, and how thick it is.
const _BANKS: Array[Array] = [
	[Vector3(0.0, -10.0, -185.0), Vector2(420.0, 60.0), 0.80],
	[Vector3(-50.0, -12.0, -150.0), Vector2(190.0, 44.0), 0.75],
	[Vector3(86.0, -14.0, -128.0), Vector2(120.0, 40.0), 0.70],
	[Vector3(10.0, -27.0, -88.0), Vector2(240.0, 40.0), 0.90],
	[Vector3(4.0, -18.0, -56.0), Vector2(150.0, 26.0), 0.75],
	[Vector3(16.0, -10.0, -30.0), Vector2(90.0, 12.0), 0.45],
]
## Parts that differ from the castle. See the uniforms of the shader.
const _PAINTS: Dictionary[String, Dictionary] = {
	"Castle": {},
	"Islands": {"stone_size": Vector2(0.9, 0.6)},
	"Far": {"stone_color": Color("7f9ae0"), "rock_color": Color("7c98de"), "rock_deep": Color("5a78cc"), "moss_color": Color("7fa9d0"), "moss_deep": Color("5f8bc8"), "mist_height": Vector2(-50.0, -8.0)},
	"Ruins": {"stone_color": Color("5d669e"), "stone_deep": Color("23264f"), "stone_size": Vector2(1.2, 0.72), "moss_color": Color("7aa85c"), "moss_deep": Color("28585c"), "mist_height": Vector2(-34.0, -9.0)},
	"Near": {"rock_color": Color("4a5186"), "rock_deep": Color("1b1e42"), "moss_color": Color("5f9058"), "moss_deep": Color("204a50"), "mist_height": Vector2(-40.0, -10.0), "stone_size": Vector2(0.9, 0.6)},
	"Tree": {"dark_color": Color("1a1b3c")},
}

## How far the camera moves to each side, in meters.
@export var sway: Vector2 = Vector2(0.35, 0.16)
## How far it moves with the mouse.
@export var mouse_reach: Vector2 = Vector2(0.5, 0.22)

var _time: float = 0.0
var _lean: Vector2 = Vector2.ZERO

@onready var _camera: Camera3D = $Camera
@onready var _home: Vector3 = _camera.position
@onready var _land: Node3D = $Land


func _ready() -> void:
	for part in _PAINTS:
		var paint: Dictionary = _PAINTS[part]
		_dress(part, _make(_STONE, paint))
	_dress("Grass", _make(_GRASS))
	_dress("Falls", _make(_FALLS))
	(_land.get_node("Falls") as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	VistaLeaves.grow(_land)
	_add_beam()
	_add_sparks()
	for n in _BANKS.size():
		_add_bank(_BANKS[n], n)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var mouse: Vector2 = (get_viewport().get_mouse_position() / screen * 2.0 - Vector2.ONE).clampf(-1.0, 1.0)
	_lean = _lean.lerp(mouse, 1.0 - exp(-delta * 2.0))
	var drift: Vector2 = Vector2(sin(_time * 0.21), sin(_time * 0.33 + 1.0)) * sway + _lean * mouse_reach * Vector2(1.0, -1.0)
	_camera.position = _home + Vector3(drift.x, drift.y, 0.0)


func _dress(part: String, material: ShaderMaterial) -> void:
	(_land.get_node(part) as GeometryInstance3D).material_override = material


func _make(shader: Shader, paint: Dictionary = {}) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = shader
	for parameter: String in paint:
		material.set_shader_parameter(parameter, paint[parameter])
	return material


func _add_beam() -> void:
	var beam: MeshInstance3D = _add_quad(_BEAM_EXTENT, _BEAM_FOOT, _make(_BEAM, {"extent": _BEAM_EXTENT}))
	(beam.mesh as QuadMesh).center_offset = Vector3(0.0, _BEAM_EXTENT.y * 0.5, 0.0)
	# The shader turns it, so its own bounds are not where it is seen.
	beam.extra_cull_margin = 40.0


## Small lights that the beam draws up with it.
func _add_sparks() -> void:
	var way: ParticleProcessMaterial = ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(15.0, 5.0, 3.0)
	way.direction = Vector3.UP
	way.spread = 12.0
	way.initial_velocity_min = 1.5
	way.initial_velocity_max = 4.0
	way.gravity = Vector3(0.0, 0.4, 0.0)
	way.scale_min = 0.4
	way.scale_max = 1.0
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = Vector2(0.32, 0.56)
	mesh.material = _make(_SPARK)
	var sparks: GPUParticles3D = GPUParticles3D.new()
	sparks.process_material = way
	sparks.draw_pass_1 = mesh
	sparks.amount = 90
	sparks.lifetime = 10.0
	sparks.preprocess = 10.0
	sparks.position = _BEAM_FOOT + Vector3(0.0, -2.0, 6.0)
	sparks.visibility_aabb = AABB(Vector3(-40.0, -10.0, -20.0), Vector3(80.0, 90.0, 40.0))
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)


func _add_bank(bank: Array, number: int) -> void:
	var extent: Vector2 = bank[1]
	_add_quad(extent, bank[0], _make(_MIST, {"extent": extent, "luck": number * 7.3, "thickness": bank[2]}))


func _add_quad(extent: Vector2, place: Vector3, material: ShaderMaterial) -> MeshInstance3D:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = extent
	var quad: MeshInstance3D = MeshInstance3D.new()
	quad.mesh = mesh
	quad.material_override = material
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position = place
	add_child(quad)
	return quad
