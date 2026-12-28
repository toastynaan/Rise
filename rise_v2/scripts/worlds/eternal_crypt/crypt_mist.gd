class_name CryptMist
extends Node3D
## The green mist that lies over the low ground of the crypt, in two sheets
## that follow the land. It opens around the player, and turns to ember when
## the floor collapses. Only for the eye.
##
## Added by EternalCrypt as the node "Mist".

const _CELL: float = 3.0
const _HEIGHTS: Array[float] = [0.35, 1.05]
## No mist lies higher than this. It is full a few meters below.
const _TOP: float = 9.0
const _SHADER: Shader = preload("res://shaders/eternal_crypt_mist.gdshader")
const _DOOM_SECONDS: float = 3.5

var ground: GroundHeights
var mood: CryptMood
## Gets a place as a Vector2 and says how much mist lies there, 0 to 1.
var share_of: Callable
## The light of the shafts. It goes out when the floor collapses.
var shafts: ShaderMaterial

var _materials: Array[ShaderMaterial] = []
var _player: PlayerController


func _ready() -> void:
	var sheet: ArrayMesh = _make_sheet()
	for n in _HEIGHTS.size():
		var material: ShaderMaterial = ShaderMaterial.new()
		material.shader = _SHADER
		material.set_shader_parameter("mist_color", mood.mist_low)
		material.set_shader_parameter("pale_color", mood.mist_pale)
		material.set_shader_parameter("strength", mood.mist_strength * (1.0 - 0.25 * n))
		material.set_shader_parameter("own", float(n))
		material.render_priority = n
		_materials.append(material)
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = sheet
		node.material_override = material
		node.position.y = _HEIGHTS[n]
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_connect.call_deferred()


func _process(_delta: float) -> void:
	if _player == null:
		return
	for material in _materials:
		material.set_shader_parameter("walker", _player.global_position)


func _connect() -> void:
	_player = PlayerController.find(self)
	var run: RunDirector = RunDirector.find(self)
	if run != null:
		run.phase_changed.connect(_on_phase_changed)


func _on_phase_changed(phase: RunDirector.Phase) -> void:
	if phase != RunDirector.Phase.BREACH:
		return
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(shafts, "shader_parameter/strength", 0.0, _DOOM_SECONDS)
	for material in _materials:
		tween.tween_property(material, "shader_parameter/mist_color", mood.doom_haze, _DOOM_SECONDS)
		tween.tween_property(material, "shader_parameter/pale_color", mood.doom_sun.darkened(0.3), _DOOM_SECONDS)


func _make_sheet() -> ArrayMesh:
	var across: int = roundi(WorldShape.SIZE / _CELL) + 1
	var points: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var corners: PackedInt32Array = PackedInt32Array()
	for z in across:
		for x in across:
			var at: Vector2 = Vector2(x, z) * _CELL - Vector2.ONE * WorldShape.HALF
			var height: float = ground.get_height(Vector3(at.x, 0.0, at.y))
			points.append(Vector3(at.x, height, at.y))
			var share: float = 1.0 - smoothstep(_TOP - 4.0, _TOP, height)
			if share_of.is_valid():
				share *= share_of.call(at)
			colors.append(Color(share, 0.0, 0.0))
			if x < across - 1 and z < across - 1:
				var first: int = z * across + x
				corners.append_array([first, first + 1, first + across, first + 1, first + across + 1, first + across])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = corners
	var sheet: ArrayMesh = ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return sheet
