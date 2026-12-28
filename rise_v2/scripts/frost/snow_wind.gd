class_name SnowWind
extends Node3D
## The wind of a storm: two tubes of brush strokes that turn at different
## speeds, the outer one wide and slow. Visual only.

const _SHADER: Shader = preload("res://shaders/snow_wind.gdshader")
const _HEIGHT: float = 3.4
## The size of each tube as a share of the storm, and how fast it turns.
const _TUBES: Array[Vector2] = [Vector2(1.0, 0.8), Vector2(0.62, 1.5)]
const _RISE_TIME: float = 0.35

var _looks: Array[ShaderMaterial] = []
var _tubes: Array[MeshInstance3D] = []


func _init(school: int = Schools.School.FROST) -> void:
	for size: Vector2 in _TUBES:
		var look: ShaderMaterial = ShaderMaterial.new()
		look.shader = _SHADER
		SchoolPaint.fill(look, school)
		look.set_shader_parameter("speed", size.y)
		look.set_shader_parameter("opacity", 0.0)
		var tube: MeshInstance3D = ForceLook.make_visual(_make_tube(), look)
		tube.position.y = _HEIGHT * 0.5 - 0.3
		add_child(tube)
		_looks.append(look)
		_tubes.append(tube)


func _ready() -> void:
	_fade(1.0, _RISE_TIME)


func set_radius(radius: float) -> void:
	for n in _tubes.size():
		_tubes[n].scale = Vector3(radius * _TUBES[n].x, 1.0, radius * _TUBES[n].x)


func die_down(seconds: float) -> void:
	_fade(0.0, seconds)


func _fade(opacity: float, seconds: float) -> void:
	var tween: Tween = create_tween().set_parallel()
	for look in _looks:
		tween.tween_property(look, "shader_parameter/opacity", opacity, seconds)


## Wider at the top, like a funnel.
func _make_tube() -> CylinderMesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 1.12
	mesh.bottom_radius = 0.92
	mesh.height = _HEIGHT
	mesh.radial_segments = 32
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	return mesh
