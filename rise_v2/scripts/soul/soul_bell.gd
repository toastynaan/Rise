class_name SoulBell
extends Node3D
## The bell of Death Knell. It hangs over the dead, swings once and fades.
## Visual only.
##
##   SoulBell.toll(self, place, 10.0)

const _TIME: float = 1.3
const _HEIGHT: float = 3.1
const _MOST: int = 3

static var _bell: ArrayMesh
static var _count: int = 0

var _look: ShaderMaterial
var _swing: Node3D


static func toll(source: Node, place: Vector3, reach: float) -> void:
	SoulFx.ring(source, place, reach)
	Sfx.play(&"judgement", -7.0)
	if _count >= _MOST:
		return
	var bell: SoulBell = SoulBell.new()
	Level.of(source).add_child(bell)
	bell.global_position = place + Vector3.UP * _HEIGHT


func _ready() -> void:
	_count += 1
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if _bell == null:
		_bell = SoulLook.lathe(PackedVector2Array([Vector2(0.0, -0.95), Vector2(0.24, -0.9), Vector2(0.36, -0.62), Vector2(0.42, -0.1), Vector2(0.55, 0.2), Vector2(0.72, 0.36), Vector2(0.66, 0.4), Vector2(0.0, 0.3)]), 18)
	_look = SoulLook.ghost_material(true)
	_look.set_shader_parameter("body", 0.42)
	_look.set_shader_parameter("fray", Vector2(-3.0, -2.0))
	_swing = Node3D.new()
	add_child(_swing)
	var body: MeshInstance3D = SoulLook.show(_bell, _look)
	# The bell is turned round Z. Its mouth hangs down.
	body.rotation.x = PI * 0.5
	body.position.y = -0.9
	_swing.add_child(body)
	var clapper: SphereMesh = SphereMesh.new()
	clapper.radius = 0.17
	clapper.height = 0.34
	var knob: MeshInstance3D = SoulLook.show(clapper, _look)
	knob.position.y = -1.42
	_swing.add_child(knob)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		rotation.y = camera.global_rotation.y
	var tween: Tween = create_tween()
	tween.tween_method(_set_age, 0.0, 1.0, _TIME)
	tween.tween_callback(queue_free)


func _exit_tree() -> void:
	_count -= 1


func _set_age(age: float) -> void:
	_swing.rotation.z = sin(age * TAU * 1.7) * 0.55 * (1.0 - age)
	_look.set_shader_parameter("single_strength", minf(age * 12.0, 1.0) * minf((1.0 - age) * 2.5, 1.0))
