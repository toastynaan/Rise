class_name KingdomGrowth
extends Node3D
## The grass and flowers of the Forgotten Kingdom. They move along with the
## camera, so a few thousand plants cover the whole city. The same idea as
## ForestGrowth, with fewer plants and with grass between the slabs.
##
## Made by ForgottenKingdom as the node "Growth".

const _GRASS: Shader = preload("res://shaders/forgotten_kingdom_grass.gdshader")
## For each plant: how many there are, the square they fill in meters, how
## rare its groups are, how large they are (higher is smaller), and the colour
## of a flower. No flower is the magenta that means danger.
const _PLANTS: Dictionary = {
	&"carpet": [19000, 42.0, 0.0, 0.16, Color.BLACK],
	&"far_carpet": [10000, 90.0, 0.0, 0.16, Color.BLACK],
	&"tall": [9000, 64.0, 0.44, 0.13, Color.BLACK],
	&"daisy": [4200, 70.0, 0.60, 0.080, Color("fff8ea")],
	&"buttercup": [3200, 64.0, 0.62, 0.095, Color("ffce3a")],
	&"poppy": [2400, 64.0, 0.65, 0.110, Color("ee6a2c")],
	&"bluebell": [2600, 64.0, 0.64, 0.100, Color("5fb0ea")]}
const _GRASSES: Array[StringName] = [&"carpet", &"far_carpet", &"tall"]

var world: WorldFloor

var _materials: Dictionary = {}
var _player: PlayerController


func _ready() -> void:
	var heights: Texture2D = world.ground.make_texture()
	var paths: Texture2D = world.shape.make_map()
	for plant: StringName in _PLANTS:
		_add(plant, heights, paths)
	_find_player.call_deferred()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var ahead: Vector3 = -camera.global_basis.z.slide(Vector3.UP).normalized()
	var feet: Vector3 = Vector3(0.0, -100.0, 0.0)
	if _player != null:
		feet = _player.get_global_transform_interpolated().origin
	ForestLook.get_leaves(true).set_shader_parameter("walker", feet)
	for plant: StringName in _PLANTS:
		# Most of the square lies in front of the camera.
		var middle: Vector3 = camera.global_position + ahead * _PLANTS[plant][1] * 0.3
		_materials[plant].set_shader_parameter("center", Vector2(middle.x, middle.z))
		_materials[plant].set_shader_parameter("walker", feet)


func _find_player() -> void:
	_player = PlayerController.find(self)


## Scatters one plant over its square.
func _add(plant: StringName, heights: Texture2D, paths: Texture2D) -> void:
	var facts: Array = _PLANTS[plant]
	var is_flower: bool = plant not in _GRASSES
	var number: int = _PLANTS.keys().find(plant)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = _GRASS
	_materials[plant] = material
	KingdomLook.paint_meadow(material, world.mood)
	var settings: Dictionary = {
		"paths": paths, "ground_heights": heights, "square": facts[1], "grouping": facts[2],
		"group_size": facts[3], "pattern": 40.0 + number * 17.3, "is_flower": is_flower, "petal_color": facts[4]}
	for setting: String in settings:
		material.set_shader_parameter(setting, settings[setting])
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = _make_batch(PlantShapes.make(plant, is_flower), facts[0], facts[1], number)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-150.0, -1.0, -150.0), Vector3(300.0, 34.0, 300.0))
	add_child(node)


## Written into one long row of numbers, which is much quicker than one
## transform after the other.
func _make_batch(mesh: Mesh, count: int, square: float, luck: int) -> MultiMesh:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = luck + 7
	var numbers: PackedFloat32Array = PackedFloat32Array()
	numbers.resize(count * 12)
	for n in count:
		var turn: float = dice.randf() * TAU
		var at: int = n * 12
		numbers[at] = cos(turn)
		numbers[at + 2] = sin(turn)
		numbers[at + 3] = dice.randf() * square
		numbers[at + 5] = 1.0
		numbers[at + 8] = -sin(turn)
		numbers[at + 10] = cos(turn)
		numbers[at + 11] = dice.randf() * square
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = count
	batch.buffer = numbers
	return batch
