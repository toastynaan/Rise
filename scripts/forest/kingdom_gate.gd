class_name KingdomGate
extends Node3D
## Where the forest ends: the gate of an old city, right behind the way down,
## with the city's towers above the trees. The next floor starts on its other
## side.
##
## Its doors are shut. When the Warden dies they burst, and warm light falls
## out of the gate over the way down.
##
## Add to the floor as a Node3D named "KingdomGate" at the foot of the gate.
## Its front looks to +Z. The towers far behind are for the eye only.

const _WIDTH: float = 8.0
const _HEIGHT: float = 9.0
const _WALL: Vector3 = Vector3(9.0, 8.5, 2.4)
const _TOWER: float = 2.7
const _TOWER_HEIGHT: float = 13.0
const _DOOR: Color = Color(0.308, 0.221, 0.166)
const _IRON: Color = Color(0.189, 0.171, 0.171)
const _BANNER: Color = Color(0.516, 0.248, 0.216)
const _DOOR_PIECES: int = 14
const _BURST_WAIT: float = 1.4
## The city behind it: where each tower stands, how wide and how high it is.
const _CITY: Array[Vector4] = [
	Vector4(-52.0, -34.0, 9.0, 30.0), Vector4(-37.0, -52.0, 7.0, 44.0), Vector4(-26.0, -30.0, 12.0, 21.0), Vector4(30.0, -40.0, 8.0, 38.0),
	Vector4(43.0, -28.0, 12.0, 23.0), Vector4(57.0, -50.0, 8.0, 48.0), Vector4(-70.0, -46.0, 13.0, 25.0), Vector4(74.0, -36.0, 10.0, 30.0)]

var _doors: Node3D = Node3D.new()
var _light: OmniLight3D
var _glow: MeshInstance3D
var _far: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_build_wall()
	_build_doors()
	_build_light()
	_build_city()
	_connect.call_deferred()


func _connect() -> void:
	var guardian: BigEnemy = get_tree().get_first_node_in_group(RunDirector.GUARDIAN_GROUP) as BigEnemy
	if guardian != null:
		guardian.died.connect(_on_guardian_died)


func _on_guardian_died(_enemy: BigEnemy) -> void:
	await get_tree().create_timer(_BURST_WAIT, false).timeout
	_doors.hide()
	var middle: Vector3 = global_position + Vector3.UP * _HEIGHT * 0.4
	RockPieces.throw(self, middle, 3.2, _DOOR_PIECES, Vector3.BACK * 9.0, ForestLook.get_flat(_DOOR, ForestLook.PLANKS))
	DustClouds.puff(self, middle, 4.0, Color(0.668, 0.599, 0.486))
	GameEvents.camera_shake_requested.emit(0.7)
	Sfx.play(&"breach")
	_glow.show()
	create_tween().tween_property(_light, "light_energy", 5.0, 1.2)


func _build_wall() -> void:
	var blocks: MeshBlocks = MeshBlocks.new()
	for side: float in [-1.0, 1.0]:
		var tower: float = side * (_WIDTH * 0.5 + _TOWER * 0.7)
		blocks.add_drum(Vector3(tower, -2.0, 0.0), _TOWER, _TOWER * 0.88, _TOWER_HEIGHT + 2.0, 8)
		blocks.add_drum(Vector3(tower, _TOWER_HEIGHT, 0.0), _TOWER * 1.12, _TOWER * 1.12, 0.9, 8)
		for n in 5:
			# One tooth of the crown is missing on each side.
			if n != 2 + roundi(side):
				var out: Vector3 = Vector3(cos(TAU * n / 5.0), 0.0, sin(TAU * n / 5.0)) * _TOWER * 0.9
				blocks.add_box(Vector3(tower, _TOWER_HEIGHT + 1.5, 0.0) + out, Vector3(1.1, 1.4, 1.1))
		var wall: float = side * (_WIDTH * 0.5 + _TOWER * 1.4 + _WALL.x * 0.5)
		blocks.add_box(Vector3(wall, _WALL.y * 0.5 - 1.0, 0.0), Vector3(_WALL.x, _WALL.y + 2.0, _WALL.z))
		for n in 4:
			blocks.add_box(Vector3(wall + (n - 1.5) * 2.3, _WALL.y + 0.6, 0.0), Vector3(1.3, 1.3 + 0.5 * sin(n * 2.4 + side), _WALL.z))
	_add_arch(blocks)
	_add(blocks.make(), Vector3.ZERO, ForestLook.get_ruin())
	for side: float in [-1.0, 1.0]:
		var cloth: BoxMesh = BoxMesh.new()
		cloth.size = Vector3(1.5, 5.4, 0.12)
		_add(cloth, Vector3(side * (_WIDTH * 0.5 + _TOWER * 0.7), 8.2, _TOWER * 0.98), ForestLook.get_flat(_BANNER, ForestLook.CLOTH)).rotation.z = 0.05 * side


func _add_arch(blocks: MeshBlocks) -> void:
	var stones: int = 11
	for n in stones:
		var angle: float = PI * (n + 0.5) / stones
		var out: Vector3 = Vector3(cos(angle) * _WIDTH * 0.53, _HEIGHT - 4.0 + sin(angle) * 4.3, 0.0)
		blocks.add_box(out, Vector3(1.5, 1.5, 2.9), Basis(Vector3.BACK, angle))
	blocks.add_box(Vector3(0.0, _HEIGHT + 2.2, 0.0), Vector3(_WIDTH + 1.0, 2.6, 2.2))


func _build_doors() -> void:
	add_child(_doors)
	for side: float in [-1.0, 1.0]:
		var wood: BoxMesh = BoxMesh.new()
		wood.size = Vector3(_WIDTH * 0.5, _HEIGHT, 0.5)
		_add(wood, Vector3(side * _WIDTH * 0.25, _HEIGHT * 0.5 - 0.4, 0.0), ForestLook.get_flat(_DOOR, ForestLook.PLANKS), _doors)
		for row in 3:
			var iron: BoxMesh = BoxMesh.new()
			iron.size = Vector3(_WIDTH * 0.42, 0.42, 0.7)
			_add(iron, Vector3(side * _WIDTH * 0.24, 1.6 + row * 2.4, 0.0), ForestLook.get_flat(_IRON, ForestLook.METAL), _doors)


func _build_light() -> void:
	var sheet: QuadMesh = QuadMesh.new()
	sheet.size = Vector2(_WIDTH, _HEIGHT)
	_glow = _add(sheet, Vector3(0.0, _HEIGHT * 0.5 - 0.4, -0.6), ForestLook.make_glow(Color(0.976, 0.865, 0.631), 1.5))
	_glow.hide()
	_light = OmniLight3D.new()
	_light.light_color = ForestLook.GOLD
	_light.light_energy = 0.0
	_light.omni_range = 20.0
	_light.position = Vector3(0.0, 4.0, 4.0)
	add_child(_light)


## Pale shapes that stand out from the haze, like the great ring.
func _build_city() -> void:
	var mood: ForestMood = (get_parent().get_node("Weather") as ForestWeather).mood
	_far.shader = preload("res://shaders/landmark.gdshader")
	_far.set_shader_parameter("stone_color", mood.rock_color.lerp(mood.mist_color, 0.25))
	_far.set_shader_parameter("dark_color", mood.rock_dark.lerp(mood.mist_color, 0.35))
	_far.set_shader_parameter("moss_color", mood.moss_color.lerp(mood.mist_color, 0.3))
	_far.set_shader_parameter("mist_color", mood.mist_color.lerp(mood.high_color, 0.3))
	_far.set_shader_parameter("sun_way", (get_parent().get_node("Moon") as Node3D).basis.z)
	# Nothing glows in the city itself.
	_far.set_shader_parameter("light_at", Vector3(0.0, 9000.0, 0.0))
	var blocks: MeshBlocks = MeshBlocks.new()
	for n in _CITY.size():
		var tower: Vector4 = _CITY[n]
		var foot: Vector3 = Vector3(tower.x, -6.0, tower.y)
		blocks.add_drum(foot, tower.z * 0.62, tower.z * 0.52, tower.w, 6 + n % 3)
		blocks.add_drum(foot + Vector3.UP * tower.w, tower.z * 0.66, tower.z * 0.66, 1.6, 6 + n % 3)
		if n % 3 == 1:
			blocks.add_drum(foot + Vector3.UP * (tower.w + 1.6), tower.z * 0.5, 0.2, tower.z * 1.3, 6 + n % 3)
		elif n % 3 == 2:
			# Broken off.
			blocks.add_box(foot + Vector3(tower.z * 0.2, tower.w + 2.6, 0.0), Vector3(tower.z * 0.5, 4.0, tower.z * 0.6), Basis(Vector3.BACK, 0.16))
	for side: float in [-1.0, 1.0]:
		blocks.add_box(Vector3(side * 52.0, 4.0, -24.0), Vector3(72.0, 16.0, 3.0))
	var city: MeshInstance3D = _add(blocks.make(), Vector3.ZERO, _far)
	city.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _add(mesh: Mesh, place: Vector3, material: Material, parent: Node3D = self) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = place
	parent.add_child(node)
	return node
