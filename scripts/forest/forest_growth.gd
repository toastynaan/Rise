class_name ForestGrowth
extends Node3D
## Grass and flowers around the player. They move along with the camera, so a
## few thousand plants cover the whole map.
##
## Add to the floor as a Node3D named "Growth".
##
## The grass in the open is a short carpet, so that blood, spells and warnings
## on the ground stay readable. Tall grass and flowers stand in groups. Each
## flower has fields of its own.

## For each plant: how many there are, the square they fill in meters, how
## rare its groups are (0 for everywhere), how large they are (higher is
## smaller) and, for a flower, its colour. No flower is the magenta that means
## danger.
const PLANTS: Dictionary = {
	&"carpet": [26000, 44.0, 0.0, 0.16, Color.BLACK],
	&"far_carpet": [13000, 92.0, 0.0, 0.16, Color.BLACK],
	&"tall": [6500, 60.0, 0.56, 0.15, Color.BLACK],
	&"daisy": [5200, 70.0, 0.62, 0.075, Color("fff8ea")],
	&"lilac": [3600, 70.0, 0.66, 0.085, Color("b583ec")],
	&"rose": [3000, 70.0, 0.68, 0.080, Color("f7a9bd")],
	&"bluebell": [2600, 64.0, 0.64, 0.110, Color("4fb4f5")],
	&"poppy": [2200, 64.0, 0.66, 0.120, Color("f4742c")],
	&"buttercup": [3000, 64.0, 0.63, 0.095, Color("ffd23a")]}
const _GRASSES: Array[StringName] = [&"carpet", &"far_carpet", &"tall"]

@export var paths: Texture2D
@export var ground: GroundHeights

var _player: PlayerController


func _ready() -> void:
	var heights: Texture2D = ground.make_texture()
	for plant: StringName in PLANTS:
		_add(plant, heights)
	_find_player.call_deferred()


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var ahead: Vector3 = -camera.global_basis.z.slide(Vector3.UP).normalized()
	for plant: StringName in PLANTS:
		# Most of the square lies in front of the camera.
		var middle: Vector3 = camera.global_position + ahead * PLANTS[plant][1] * 0.3
		ForestLook.get_plant(plant).set_shader_parameter("center", Vector2(middle.x, middle.z))
	if _player != null:
		ForestLook.set_walker(_player.get_global_transform_interpolated().origin)


func _find_player() -> void:
	_player = PlayerController.find(self)


## Scatters one plant over its square.
func _add(plant: StringName, heights: Texture2D) -> void:
	var facts: Array = PLANTS[plant]
	var is_flower: bool = plant not in _GRASSES
	var number: int = PLANTS.keys().find(plant)
	var material: ShaderMaterial = ForestLook.get_plant(plant)
	var settings: Dictionary = {
		"paths": paths, "ground_heights": heights, "map_size": ForestGround.SIZE, "square": facts[1], "grouping": facts[2],
		"group_size": facts[3], "pattern": 40.0 + number * 17.3, "is_flower": is_flower, "petal_color": facts[4]}
	for setting: String in settings:
		material.set_shader_parameter(setting, settings[setting])
	var batch: MultiMesh = MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = PlantShapes.make(plant, is_flower)
	batch.instance_count = facts[0]
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = number + 7
	for n: int in facts[0]:
		var spot: Vector3 = Vector3(dice.randf(), 0.0, dice.randf()) * facts[1]
		batch.set_instance_transform(n, Transform3D(Basis(Vector3.UP, dice.randf() * TAU), spot))
	var node: MultiMeshInstance3D = MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-150.0, -1.0, -150.0), Vector3(300.0, 24.0, 300.0))
	add_child(node)
