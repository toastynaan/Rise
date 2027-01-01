extends Node3D
## A small stage for working on the Fireball alone. Open
## fireball_preview.tscn and press F6. It throws the real fireball over and
## over, with no enemies and no run around it.
##
## Keys:  1 2 3  size: first pick, a few upgrades, a Great Fireball
##        C      camera: from the side, behind the thrower, riding along
##        B      background: sunny grass, dark cave
##        S      slow motion
##        Space  throw now

enum View { SIDE, BEHIND, RIDING }

const _SIZES: Array[float] = [0.34, 0.5, 0.85]
const _BURSTS: Array[float] = [1.4, 2.0, 3.0]
const _HAND: Vector3 = Vector3(-6.5, 1.3, 0.0)
const _MARK: Vector3 = Vector3(5.0, 0.9, 0.0)
const _SLOW: float = 0.06
const _NUMBERS: AbilityDefinition = preload("res://schools/fire/fireball/fireball.tres")

## Seconds between two throws.
@export var pause: float = 1.5
@export var sunny: Color = Color("a9c825")
@export var dark: Color = Color("1b2436")

var view: View = View.SIDE
var _size: int = 0
var _wait: float = 0.3
var _is_dark: bool = false
var _shot: FireShot

@onready var _camera: Camera3D = $Camera
@onready var _ground: MeshInstance3D = $Floor/Look
@onready var _sky: WorldEnvironment = $Sky


func _ready() -> void:
	set_background(false)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			_size = key.keycode - KEY_1
		KEY_C:
			view = ((view + 1) % View.size()) as View
		KEY_B:
			set_background(not _is_dark)
		KEY_S:
			Engine.time_scale = _SLOW if Engine.time_scale == 1.0 else 1.0
		KEY_SPACE:
			_wait = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = pause
		throw()
	_place_camera()


func throw() -> FireShot:
	var hit: HitInfo = HitInfo.new()
	hit.school = Schools.School.FIRE
	_shot = FireShot.new()
	_shot.speed = _NUMBERS.base_values["speed"]
	_shot.visual_radius = _SIZES[_size]
	_shot.burst_radius = _BURSTS[_size]
	add_child(_shot)
	_shot.launch(_HAND, Vector3.RIGHT, hit)
	_shot.aim_at(_MARK)
	return _shot


func set_background(is_dark: bool) -> void:
	_is_dark = is_dark
	var color: Color = dark if is_dark else sunny
	(_ground.material_override as StandardMaterial3D).albedo_color = color
	_sky.environment.background_color = color.lerp(Color("5fb7e6"), 0.15 if is_dark else 0.6)
	_sky.environment.ambient_light_energy = 0.35 if is_dark else 0.55
	($Sun as DirectionalLight3D).light_energy = 0.15 if is_dark else 0.5


func _place_camera() -> void:
	match view:
		View.SIDE:
			_camera.look_at_from_position(Vector3(0.3, 3.2, 10.5), Vector3(0.3, 1.5, 0.0))
		View.BEHIND:
			_camera.look_at_from_position(_HAND + Vector3(-5.5, 2.6, 0.9), Vector3(1.0, 0.8, 0.0))
		View.RIDING:
			if is_instance_valid(_shot):
				var place: Vector3 = _shot.get_global_transform_interpolated().origin
				_camera.look_at_from_position(place + Vector3(0.6, 0.9, 3.2) * (_shot.visual_radius / 0.34), place + Vector3(-0.8, 0.0, 0.0))
