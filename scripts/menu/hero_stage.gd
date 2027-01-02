class_name HeroStage
extends SubViewportContainer
## Where the chosen character stands on the character screen: a ring of light on
## the ground, with shards that hang around it in the character's own colour.
##
##   stage.show_hero(hero)
##   stage.move_aside(true)    makes room for a wide list on the right
##
## Dragging with the mouse turns the character.

const _RING: Shader = preload("res://shaders/menu/hero_ring.gdshader")
const _BACK: Shader = preload("res://shaders/menu/hero_back.gdshader")
const _DISTANCE: float = 7.1
const _LOOK_HEIGHT: float = 1.16
## How far left of the middle the character stands, in meters.
const _MIDDLE: float = 0.52
const _ASIDE: float = 1.16
const _TURN: float = 0.30
const _TURN_SPEED: float = 0.008
const _SHARDS: int = 22

var _view: SubViewport = SubViewport.new()
var _camera: Camera3D = Camera3D.new()
var _stand: Node3D = Node3D.new()
var _shards: Node3D = Node3D.new()
var _ring: ShaderMaterial = ShaderMaterial.new()
var _back: ShaderMaterial = ShaderMaterial.new()
var _glow: OmniLight3D = OmniLight3D.new()
var _goal: float = _MIDDLE
var _time: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	_build_camera()
	_build_lights()
	_ring.shader = _RING
	_back.shader = _BACK
	_add_quad(Vector2(5.0, 5.0), Vector3(0.0, 0.01, 0.0), -PI * 0.5, _ring)
	_add_quad(Vector2(26.0, 14.0), Vector3(0.0, 1.0, -5.0), 0.0, _back)
	_view.add_child(_stand)
	_view.add_child(_shards)


func show_hero(hero: Hero) -> void:
	for old in _stand.get_children():
		_stand.remove_child(old)
		old.queue_free()
	_stand.rotation.y = _TURN
	_stand.add_child(HeroFigure.new(hero))
	_ring.set_shader_parameter("light_color", hero.light)
	_back.set_shader_parameter("light_color", hero.light)
	_glow.light_color = hero.light
	_scatter_shards(hero.light)


func move_aside(is_aside: bool) -> void:
	_goal = _ASIDE if is_aside else _MIDDLE


func _process(delta: float) -> void:
	_time += delta
	_camera.h_offset = lerpf(_camera.h_offset, _goal, 1.0 - exp(-delta * 7.0))
	for n in _shards.get_child_count():
		var shard: Node3D = _shards.get_child(n) as Node3D
		shard.position.y = (shard.get_meta("height") as float) + 0.035 * sin(_time * 1.1 + n * 1.7)
		shard.rotate_y(delta * 0.25)


func _gui_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_stand.rotate_y(motion.relative.x * _TURN_SPEED)


func _build_camera() -> void:
	var air: Environment = Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = MenuLook.NIGHT
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.45, 0.50, 0.95)
	air.ambient_light_energy = 0.85
	air.glow_enabled = true
	air.glow_intensity = 0.5
	air.glow_hdr_threshold = 1.0
	_camera.environment = air
	_camera.fov = 26.0
	_camera.h_offset = _MIDDLE
	_view.add_child(_camera)
	_camera.look_at_from_position(Vector3(0.0, 1.55, _DISTANCE), Vector3(0.0, _LOOK_HEIGHT, 0.0))


func _build_lights() -> void:
	_add_sun(Vector3(-38.0, -38.0, 0.0), Color(0.92, 0.94, 1.0), 1.5)
	_add_sun(Vector3(-22.0, 155.0, 0.0), Color(0.50, 0.42, 1.0), 0.9)
	# The ring lights him from below.
	_glow.position = Vector3(0.0, 0.25, 0.75)
	_glow.omni_range = 2.6
	_glow.light_energy = 0.8
	_view.add_child(_glow)


func _add_sun(degrees: Vector3, color: Color, energy: float) -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = degrees
	sun.light_color = color
	sun.light_energy = energy
	_view.add_child(sun)


func _add_quad(extent: Vector2, place: Vector3, pitch: float, material: ShaderMaterial) -> void:
	var mesh: QuadMesh = QuadMesh.new()
	mesh.size = extent
	var quad: MeshInstance3D = MeshInstance3D.new()
	quad.mesh = mesh
	quad.material_override = material
	quad.position = place
	quad.rotation.x = pitch
	_view.add_child(quad)


## Crystal splinters that stand up out of the ring, as if it had just broken
## through the ground.
func _scatter_shards(color: Color) -> void:
	for old in _shards.get_children():
		_shards.remove_child(old)
		old.queue_free()
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = 5
	var mesh: ArrayMesh = ShardShape.make(color)
	for n in _SHARDS:
		var around: float = TAU * (n + luck.randf_range(-0.3, 0.3)) / _SHARDS
		var out: Vector3 = Vector3(cos(around), 0.0, sin(around))
		# The large ones stand at the sides, where they hide nothing.
		var is_large: bool = n % 2 == 0 and absf(out.x) > 0.55
		var size: float = luck.randf_range(0.05, 0.10)
		if is_large:
			size = luck.randf_range(0.13, 0.22)
		var shard: MeshInstance3D = MeshInstance3D.new()
		shard.mesh = mesh
		shard.scale = Vector3.ONE * size
		shard.position = out * luck.randf_range(1.02, 1.36)
		shard.rotation = Vector3(out.z * 0.5, luck.randf() * TAU, -out.x * 0.5)
		var height: float = size * 0.6
		if n % 4 == 1 and absf(out.x) > 0.4:
			# A few have come loose.
			height += luck.randf_range(0.15, 0.7)
		shard.set_meta("height", height)
		_shards.add_child(shard)
