class_name WolfView
extends Node3D
## Draws every white wolf of the Spirit of Winter Fusion in one batch. The
## shader makes them run. Visual only. Add each one again every frame:
##
##   WolfView.of(self).add(place, yaw, size, pose)
##
## A wolf of size 1 is 1.5 m high at the shoulder.

const _GROUP: String = "wolf_view"
const _MOST: int = 24
## One bound covers this many meters for each meter of its size.
const _STRIDE: float = 3.6
const _SCALE: float = 1.18


## How a wolf holds itself.
class Pose:
	## How far through its stride, in radians. One turn is one bound.
	var stride: float = 0.0
	## 0 stands, 1 gallops.
	var run: float = 0.0
	var head: float = 0.0
	var jaw: float = 0.0
	## Nose up, in radians.
	var pitch: float = 0.0
	## How much of it is there, from 0 to 1.
	var strength: float = 1.0
	## Glows like a ghost.
	var pale: float = 0.0
	var look_seed: float = randf()

	## Lets the legs keep up with the ground. In the air it also leans.
	func move(velocity: Vector3, size: float, is_in_air: bool, delta: float) -> void:
		var speed: float = Vector2(velocity.x, velocity.z).length()
		stride += speed / (_STRIDE * size) * TAU * delta
		run = lerpf(run, clampf(speed / 7.0, 0.0, 1.0), minf(10.0 * delta, 1.0))
		var climb: float = 0.0
		if is_in_air and speed > 0.5:
			climb = clampf(atan2(velocity.y, speed), -0.7, 0.7)
		pitch = lerpf(pitch, climb, minf(14.0 * delta, 1.0))


var _batch: MultiMesh
var _shown: int = 0


static func of(source: Node) -> WolfView:
	var view: WolfView = source.get_tree().get_first_node_in_group(_GROUP) as WolfView
	if view == null:
		view = WolfView.new()
		Level.of(source).add_child(view)
	return view


func _enter_tree() -> void:
	add_to_group(_GROUP)


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# After everybody that adds a wolf.
	process_priority = 90
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://shaders/winter_wolf.gdshader")
	_batch = PooledBatch.add_to(self, WolfShape.get_mesh(), material, _MOST, true)


func add(place: Vector3, yaw: float, size: float, pose: Pose) -> void:
	if _shown >= _MOST or pose.strength <= 0.02:
		return
	size *= _SCALE
	# It leans around its middle, not its feet.
	var middle: Transform3D = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pose.pitch), place + Vector3.UP * size)
	_batch.set_instance_transform(_shown, middle * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.DOWN * size))
	_batch.set_instance_color(_shown, Color(pose.head, pose.jaw, pose.pale, 1.0))
	_batch.set_instance_custom_data(_shown, Color(pose.stride, pose.strength, pose.run, pose.look_seed))
	_shown += 1


func _process(_delta: float) -> void:
	_batch.visible_instance_count = _shown
	_shown = 0
