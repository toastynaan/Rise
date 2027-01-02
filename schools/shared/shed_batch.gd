class_name ShedBatch
extends MultiMeshInstance3D
## Draws one kind of thing that comes off attacks, for all of them at once. A
## piece is added once, and its shader then works out where it is from its speed,
## the drag and its weight. See shed_place.gdshaderinc.
##
## Used through FireShed (fire_shed.tscn) and BloodShed (blood_shed.tscn).

## With more than this many, the oldest make room.
@export var most: int = 400
## Seconds a piece lives. Each one is a little above or below.
@export var life_time: float = 0.5
## How fast the air stops it.
@export var drag: float = 2.0
## How fast it falls, in m/s². Below 0 it rises.
@export var fall: float = 6.0
## Seconds of its flight that its rope shows.
@export var rope_time: float = 0.0

var _next: int = 0
var _now: float = 0.0


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	global_transform = Transform3D.IDENTITY
	multimesh.instance_count = 0
	multimesh.instance_count = most
	for n in most:
		multimesh.set_instance_custom_data(n, Color(-100.0, 0.0, 0.01, 0.0))


func _process(delta: float) -> void:
	_now += delta
	(material_override as ShaderMaterial).set_shader_parameter("now", _now)


## `delay` in seconds: above 0 it appears later, below 0 it broke off before
## this frame. It comes to rest on `floor_height`.
func add(place: Vector3, velocity: Vector3, size: float, delay: float = 0.0, floor_height: float = -1000.0) -> void:
	var numbers: Vector3 = Vector3(drag, fall, rope_time * randf_range(0.6, 1.3))
	multimesh.set_instance_transform(_next, Transform3D(Basis(velocity, numbers, Vector3(size, floor_height, 0.0)), place))
	multimesh.set_instance_custom_data(_next, Color(_now + delay, randf(), life_time * randf_range(0.7, 1.2), 0.0))
	_next = (_next + 1) % most
