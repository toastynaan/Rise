class_name BlizzardLook
extends Node3D
## How a Blizzard looks: wind with snow in it, a low cloud, and splinters of ice that
## shoot through it. All of it flies sideways. Visual only.
##
##   BlizzardLook
##   ├── SnowWind      banners, streaks and flakes
##   └── SnowCloud     the cloud, and the snow on the ground
##
## The splinters belong to WaterShed.

const _DIES_DOWN: float = 0.5
## Splinters a second in a storm of 3.5 m, and how they fly, in m/s.
const _SPLINTERS: float = 20.0
const _SPLINTER_PACE: float = 15.0
const _SPLINTER_LIFT: float = 2.2

## Red snow. Set it before it is added.
var is_red: bool = false

var _wind: SnowWind
var _cloud: SnowCloud
var _radius: float = 3.5
var _strength: float = 0.0
var _is_closed: bool = false
var _splinters_due: float = 0.0


func _ready() -> void:
	_wind = SnowWind.new(SnowWind.Size.STORM, is_red)
	add_child(_wind)
	_cloud = SnowCloud.new(is_red)
	add_child(_cloud)


## `way` is where the wind blows to. With `is_closed` it runs in a circle.
func blow(radius: float, way: Vector3, strength: float, is_closed: bool) -> void:
	_radius = radius
	_strength = strength
	_is_closed = is_closed
	global_basis = GroundTilt.get_basis(self, global_position) * Basis.looking_at(way, Vector3.UP)
	_show(strength)


func _process(delta: float) -> void:
	if is_red or _strength < 0.4:
		return
	_splinters_due += _SPLINTERS * (_radius / 3.5) * delta
	while _splinters_due >= 1.0:
		_splinters_due -= 1.0
		_throw_splinter()


func leave_behind() -> void:
	reparent(Level.of(self))
	set_process(false)
	var tween: Tween = create_tween()
	tween.tween_method(_show, _strength, 0.0, _DIES_DOWN)
	tween.tween_callback(queue_free)


func _show(strength: float) -> void:
	_wind.blow(_radius, strength, _is_closed)
	_cloud.blow(_radius, strength, _is_closed)


func _throw_splinter() -> void:
	var spot: Vector3 = Vector3(randf_range(-0.9, 0.9), 0.0, randf_range(-0.2, 1.0)) * _radius
	var way: Vector3 = Vector3.FORWARD
	if _is_closed:
		spot = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * _radius * randf_range(0.6, 1.0)
		way = spot.normalized().cross(Vector3.UP)
	spot.y = randf_range(0.3, 1.3)
	var velocity: Vector3 = global_basis * (way * _SPLINTER_PACE * randf_range(0.7, 1.2) + Vector3.UP * randf_range(0.0, _SPLINTER_LIFT))
	WaterShed.of(self).splinters.add(to_global(spot), velocity, randf_range(0.25, 0.62), 0.0, global_position.y + 0.05)
