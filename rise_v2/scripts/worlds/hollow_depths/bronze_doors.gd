class_name BronzeDoors
extends Node3D
## The way down: two bronze doors, 46 m high, in the wall of the cave, with a
## stone giant on each side and two fires at their foot. They can be seen from
## everywhere, and light comes through their seam. When the guardian falls, they
## open.
##
## The doors of the tomb that is the next floor. Its origin is their foot, and
## they look to +Z.

const _SIZE: Vector2 = Vector2(13.0, 46.0)
const _OPEN: float = 0.62
const _OPEN_SECONDS: float = 6.0
const _FIRE_AT: Vector3 = Vector3(19.0, 0.0, 12.0)

var mood: WorldMood

var _bronze: ShaderMaterial = ShaderMaterial.new()
var _hinges: Array[Node3D] = []
var _light: OmniLight3D


func _ready() -> void:
	_bronze.shader = preload("res://shaders/hollow_depths_doors.gdshader")
	_bronze.set_shader_parameter("size", _SIZE)
	_bronze.set_shader_parameter("mist_color", mood.mist_color)
	for side: float in [-1.0, 1.0]:
		_add_door(side)
		_add_fire(side)
	_add_glare()
	_add_part(_make_frame(), _make_stone()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_connect.call_deferred()


func _connect() -> void:
	var guardian: BigEnemy = get_tree().get_first_node_in_group(RunDirector.GUARDIAN_GROUP) as BigEnemy
	if guardian != null:
		guardian.died.connect(func(_enemy: BigEnemy) -> void: open())


func open() -> void:
	Sfx.play(&"breach")
	GameEvents.camera_shake_requested.emit(0.7)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_method(func(share: float) -> void: _bronze.set_shader_parameter("awake", share), 0.4, 1.0, _OPEN_SECONDS * 0.5)
	tween.tween_property(_light, "light_energy", 6.0, _OPEN_SECONDS)
	for n in 2:
		tween.tween_property(_hinges[n], "rotation:y", _OPEN * (1.0 - 2.0 * n), _OPEN_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	for n in 5:
		get_tree().create_timer(n * 1.1, false).timeout.connect(func() -> void:
			DustClouds.puff(self, global_position + Vector3(randf_range(-9.0, 9.0), 1.0, 3.0), 3.0, Color(0.6, 0.5, 0.36)))


## The mesh keeps the seam at x = 0, so that one picture runs over both doors.
func _add_door(side: float) -> void:
	var hinge: Node3D = Node3D.new()
	hinge.position = Vector3(side * _SIZE.x, 0.0, 0.0)
	add_child(hinge)
	_hinges.append(hinge)
	var blocks: MeshBlocks = MeshBlocks.new()
	blocks.add_box(Vector3(side * _SIZE.x * 0.5, _SIZE.y * 0.5, 0.0), Vector3(_SIZE.x, _SIZE.y, 1.8))
	var door: MeshInstance3D = MeshInstance3D.new()
	door.mesh = blocks.make()
	door.material_override = _bronze
	door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	door.position.x = -side * _SIZE.x
	hinge.add_child(door)


func _add_fire(side: float) -> void:
	var foot: Vector3 = _FIRE_AT * Vector3(side, 1.0, 1.0)
	var bowl: MeshBlocks = MeshBlocks.new()
	bowl.add_drum(foot + Vector3.DOWN, 1.5, 1.0, 4.2, 8)
	bowl.add_drum(foot + Vector3.UP * 3.2, 1.0, 2.9, 1.5, 8)
	_add_part(bowl.make(), ForestLook.get_masonry())
	var flame: MeshBlocks = MeshBlocks.new()
	for n in 5:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * n / 5.0) * 1.2 * signf(n)
		var tall: float = 3.6 - 1.3 * signf(n) + 0.5 * sin(n * 2.0)
		flame.add_drum(foot + out + Vector3.UP * 4.4, 0.75, 0.95, tall * 0.35, 6)
		flame.add_drum(foot + out + Vector3.UP * (4.4 + tall * 0.35), 0.95, 0.02, tall, 6, Vector3(0.3 * sin(n), 0.0, 0.2))
	var fire: MeshInstance3D = _add_part(flame.make(), ForestLook.make_glow(Color(1.0, 0.56, 0.20), 2.4))
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = DepthsLook.AMBER
	light.light_energy = 4.5
	light.omni_range = 34.0
	light.position = foot + Vector3(0.0, 7.0, 3.0)
	add_child(light)


## What stands behind the doors.
func _add_glare() -> void:
	var pane: QuadMesh = QuadMesh.new()
	pane.size = Vector2(_SIZE.x * 2.0, _SIZE.y)
	var glare: StandardMaterial3D = ForestLook.make_glow(Color(1.0, 0.74, 0.36), 1.4)
	glare.disable_fog = true
	var node: MeshInstance3D = _add_part(pane, glare)
	node.position = Vector3(0.0, _SIZE.y * 0.5, -1.6)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.74, 0.40)
	_light.light_energy = 2.2
	_light.omni_range = 30.0
	_light.position = Vector3(0.0, 8.0, 7.0)
	add_child(_light)


## Stone that the haze does not swallow. What faces the fires is warm.
func _make_stone() -> ShaderMaterial:
	var stone: ShaderMaterial = ShaderMaterial.new()
	stone.shader = preload("res://shaders/landmark.gdshader")
	var values: Dictionary = {
		"stone_color": mood.rock_color.lerp(mood.rock_dark, 0.55), "dark_color": mood.rock_dark.darkened(0.2), "moss_color": mood.moss_color,
		"warm_color": Color(0.86, 0.42, 0.18), "mist_color": mood.mist_color, "sun_way": Vector3(0.4, 0.5, 0.7), "light_at": Vector3(0.0, 9.0, 16.0)}
	for parameter: String in values:
		stone.set_shader_parameter(parameter, values[parameter])
	return stone


## Steps of rock around the doors, and two giants that lean on their swords.
func _make_frame() -> ArrayMesh:
	var blocks: MeshBlocks = MeshBlocks.new()
	var x: float = _SIZE.x
	var y: float = _SIZE.y
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * (x + 2.0), y * 0.5, 1.0), Vector3(4.0, y + 4.0, 5.0))
		blocks.add_box(Vector3(side * (x + 6.4), y * 0.5 + 3.0, -0.6), Vector3(5.4, y + 12.0, 5.0))
		var foot: Vector3 = Vector3(side * 24.0, 0.0, 3.4)
		blocks.add_box(foot + Vector3(0.0, 1.5, 0.0), Vector3(12.0, 5.0, 9.0))
		blocks.add_drum(foot + Vector3(0.0, 4.0, 0.0), 4.3, 3.3, 13.0, 8)
		blocks.add_drum(foot + Vector3(0.0, 17.0, 0.0), 3.3, 5.2, 8.0, 8)
		blocks.add_box(foot + Vector3(0.0, 24.6, 0.0), Vector3(12.4, 3.4, 5.4))
		blocks.add_drum(foot + Vector3(0.0, 26.4, 0.6), 1.7, 2.1, 4.6, 7)
		for horn: float in [-1.0, 1.0]:
			blocks.add_limb(foot + Vector3(horn * 1.6, 30.0, 0.4), foot + Vector3(horn * 3.6, 34.5, 0.0), 0.7, 0.05, 5)
			blocks.add_limb(foot + Vector3(horn * 5.4, 24.4, 0.6), foot + Vector3(horn * 1.2, 16.4, 4.4), 1.3, 0.9, 6)
		blocks.add_box(foot + Vector3(0.0, 9.4, 4.8), Vector3(1.6, 14.0, 0.7))
		blocks.add_box(foot + Vector3(0.0, 16.0, 4.8), Vector3(5.2, 0.9, 1.0))
	blocks.add_box(Vector3(0.0, y + 2.6, 1.0), Vector3(x * 2.0 + 10.0, 5.2, 6.4))
	blocks.add_box(Vector3(0.0, y + 7.6, 0.0), Vector3(x * 2.0 + 20.0, 5.6, 7.4))
	blocks.add_box(Vector3(0.0, y + 11.8, -0.6), Vector3(x * 1.3, 4.4, 6.0))
	return blocks.make()


func _add_part(mesh: Mesh, material: Material) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	add_child(part)
	return part
