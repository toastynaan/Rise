class_name WellSwirl
extends Node3D
## What an open Force well looks like: streaks of air spiral over the floor
## into a ball of bent air. It opens, then tightens as the well runs down.
##
## Made in code by ForceWell, which calls set_life() every frame. Visual
## only.

const _STREAK_SHADER: Shader = preload("res://shaders/force_streaks.gdshader")
const _OPEN_TIME: float = 0.2
## The streaks lie on this many layers, one above the other.
const _LAYERS: int = 2

var radius: float = 5.0

var _streaks: ShaderMaterial = ShaderMaterial.new()
var _ball: MeshInstance3D
var _core: MeshInstance3D
var _discs: Array[MeshInstance3D] = []


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_streaks.shader = _STREAK_SHADER
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	for n in _LAYERS:
		var disc: MeshInstance3D = ForceLook.make_visual(plane, _streaks)
		disc.position.y = 0.16 + n * 1.0
		disc.rotation.y = n * 1.3
		add_child(disc)
		_discs.append(disc)
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	_ball = ForceLook.make_visual(sphere, ForceLook.air(0.11, 0.55))
	_ball.position.y = 1.5
	add_child(_ball)
	var seed_mesh: SphereMesh = SphereMesh.new()
	seed_mesh.radius = 0.16
	seed_mesh.height = 0.32
	_core = ForceLook.make_visual(seed_mesh, ForceLook.glow(0.9))
	_core.position.y = 1.5
	add_child(_core)


## `age` is how long the well has been open, `left` how long it still is.
func set_life(age: float, left: float) -> void:
	var opened: float = smoothstep(0.0, _OPEN_TIME, age)
	var rest: float = clampf(left / maxf(age + left, 0.01), 0.0, 1.0)
	var reach: float = radius * lerpf(0.6, 1.0, rest) * opened
	for n in _LAYERS:
		_discs[n].scale = Vector3(reach, 1.0, reach) * (1.0 - n * 0.35)
	_streaks.set_shader_parameter("opacity", opened)
	_streaks.set_shader_parameter("speed", lerpf(1.8, 0.9, rest))
	var pulse: float = 1.0 + 0.06 * sin(age * 11.0)
	_ball.scale = Vector3.ONE * minf(radius * 0.26, 1.7) * pulse * opened
	_core.scale = Vector3.ONE * lerpf(2.2, 1.0, rest) * pulse
