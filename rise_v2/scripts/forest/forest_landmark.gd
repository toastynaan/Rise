class_name ForestLandmark
extends Node3D
## The great broken ring that stands behind the Warden, over the way down.
## The player sees it from every open place, in front of the clearest part of
## the sky, and nothing else in the forest is as large. A gold diamond hangs in it: the seal the Warden
## guards. It never breaks.
##
## Add to the floor as a Node3D at the foot of the ring. It faces south.
## When the Warden dies, the diamond comes down to the way down.

const _RADIUS: float = 22.0
const _MIDDLE: float = 23.0
const _BLOCKS: int = 26
## Blocks that have fallen out, counted from the east, upwards.
const _MISSING: Array[int] = [4, 5, 6]
const _THICK: float = 4.6
const _DEEP: float = 5.0
const _SEAL_SIZE: Vector3 = Vector3(3.4, 7.0, 3.4)
const _SEAL_TURN: float = 0.35
const _FALL_SECONDS: float = 3.5

## Where the diamond sinks to once the way is open.
@export var way_down: Vector3 = Vector3.ZERO

var _seal: MeshInstance3D
var _light: OmniLight3D
var _stone: ShaderMaterial = ShaderMaterial.new()
var _shine: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_build_ring()
	_build_seal()
	_connect.call_deferred()


func _process(delta: float) -> void:
	_seal.rotate_y(_SEAL_TURN * delta)


## Called by ForestWeather with the mood of this run. `sun_way` points to the
## sun.
func set_mood(mood: ForestMood, sun_way: Vector3) -> void:
	_stone.set_shader_parameter("stone_color", mood.rock_color.darkened(0.12))
	_stone.set_shader_parameter("dark_color", mood.rock_dark.darkened(0.42))
	_stone.set_shader_parameter("moss_color", mood.moss_color)
	_stone.set_shader_parameter("mist_color", mood.mist_color.lerp(mood.high_color, 0.3))
	_stone.set_shader_parameter("sun_way", sun_way)


func _connect() -> void:
	var guardian: BigEnemy = get_tree().get_first_node_in_group(RunDirector.GUARDIAN_GROUP) as BigEnemy
	if guardian != null:
		guardian.died.connect(_on_guardian_died)


func _on_guardian_died(_enemy: BigEnemy) -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_seal, "global_position", way_down + Vector3.UP * 4.5, _FALL_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_seal, "scale", Vector3.ONE * 0.32, _FALL_SECONDS)
	tween.tween_property(_light, "light_energy", 4.0, _FALL_SECONDS)


func _build_ring() -> void:
	_stone.shader = preload("res://shaders/landmark.gdshader")
	_stone.set_shader_parameter("light_at", Vector3(0.0, _MIDDLE, 0.0))
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var step: float = TAU / _BLOCKS
	for block in _BLOCKS:
		if block in _MISSING:
			continue
		# Every block sits a little differently.
		var out: float = _RADIUS + 0.7 * sin(block * 2.7)
		var thick: float = _THICK * (0.92 + 0.14 * sin(block * 4.1))
		_add_block(tool, step * (block + 0.03), step * (block + 0.97), out - thick * 0.5, out + thick * 0.5, _DEEP * (0.9 + 0.15 * cos(block * 1.9)))
	# The feet it stands on.
	_add_box(tool, Vector3(-9.5, 2.0, 0.0), Vector3(9.0, 5.0, 8.0))
	_add_box(tool, Vector3(9.5, 1.6, 0.0), Vector3(9.0, 4.2, 8.0))
	# What fell out leans against its foot.
	_add_box(tool, Vector3(19.0, 2.6, 5.0), Vector3(5.5, 6.0, 4.5))
	tool.generate_normals()
	var ring: MeshInstance3D = MeshInstance3D.new()
	ring.mesh = tool.commit()
	ring.material_override = _stone
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)


func _build_seal() -> void:
	_shine.shader = preload("res://shaders/landmark_light.gdshader")
	_shine.set_shader_parameter("warm_color", ForestLook.SUN_GOLD)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for side in 4:
		var a: Vector3 = Vector3(cos(PI * 0.5 * side), 0.0, sin(PI * 0.5 * side)) * _SEAL_SIZE
		var b: Vector3 = Vector3(cos(PI * 0.5 * (side + 1)), 0.0, sin(PI * 0.5 * (side + 1))) * _SEAL_SIZE
		for corner: Vector3 in [Vector3.UP * _SEAL_SIZE.y, b, a, Vector3.DOWN * _SEAL_SIZE.y, a, b]:
			tool.add_vertex(corner)
	tool.generate_normals()
	_seal = MeshInstance3D.new()
	_seal.mesh = tool.commit()
	_seal.material_override = _shine
	_seal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seal.position.y = _MIDDLE
	add_child(_seal)
	_light = OmniLight3D.new()
	_light.light_color = ForestLook.CORAL.lerp(ForestLook.GOLD, 0.5)
	_light.light_energy = 2.6
	_light.omni_range = 58.0
	_light.omni_attenuation = 0.7
	_seal.add_child(_light)


## One block of the ring, between two angles and two distances.
func _add_block(tool: SurfaceTool, from: float, to: float, near: float, far: float, deep: float) -> void:
	var corners: Array[Vector3] = []
	for z: float in [-deep * 0.5, deep * 0.5]:
		for spot: Vector2 in [Vector2(from, near), Vector2(to, near), Vector2(to, far), Vector2(from, far)]:
			corners.append(Vector3(cos(spot.x) * spot.y, _MIDDLE + sin(spot.x) * spot.y, z))
	_add_solid(tool, corners)


func _add_box(tool: SurfaceTool, middle: Vector3, size: Vector3) -> void:
	var half: Vector3 = size * 0.5
	var corners: Array[Vector3] = []
	for z: float in [-half.z, half.z]:
		for spot: Vector2 in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x * 0.8, half.y), Vector2(-half.x * 0.85, half.y)]:
			corners.append(middle + Vector3(spot.x, spot.y, z))
	_add_solid(tool, corners)


## Six faces from eight corners: four at the back, then four in front.
func _add_solid(tool: SurfaceTool, c: Array[Vector3]) -> void:
	for face: Array in [[0, 1, 2, 3], [5, 4, 7, 6], [4, 5, 1, 0], [5, 6, 2, 1], [6, 7, 3, 2], [7, 4, 0, 3]]:
		var middle: Vector3 = (c[0] + c[1] + c[2] + c[3] + c[4] + c[5] + c[6] + c[7]) / 8.0
		var normal: Vector3 = (c[face[1]] - c[face[0]]).cross(c[face[2]] - c[face[0]])
		var order: Array = [0, 1, 2, 0, 2, 3]
		if normal.dot(c[face[0]] - middle) > 0.0:
			order = [0, 2, 1, 0, 3, 2]
		for n: int in order:
			tool.add_vertex(c[face[n]])
